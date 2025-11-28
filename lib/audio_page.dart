import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:id3/id3.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:typed_data';
import 'dart:io';
import 'dart:math';
import 'models/song.dart';
import 'services/favorites_service.dart';
import 'services/music_service.dart';
import 'library_page.dart';

enum RepeatMode { off, all, one }

class AudioPage extends StatefulWidget {
  final Song? initialSong;
  final List<Song>? playlist;

  const AudioPage({super.key, this.initialSong, this.playlist});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  final FavoritesService _favoritesService = FavoritesService();
  final MusicService _musicService = MusicService();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  Color _dominantColor = Colors.deepPurple;
  bool _isLoading = true;
  late AnimationController _scaleController;

  // Playlist management
  List<Song> _playlist = [];
  int _currentIndex = 0;
  Song? _currentSong;
  bool _isShuffled = false;
  List<int> _shuffledIndices = [];
  RepeatMode _repeatMode = RepeatMode.off;
  bool _isFavorite = false;
  bool _hasHandledTrackEnd = false;

  // Song metadata
  String _songTitle = "Unknown Title";
  String _artistName = "Unknown Artist";
  String _albumName = "Unknown Album";
  Uint8List? _albumArtBytes;
  bool _hasAlbumArt = false;
  String? _albumArtFilePath;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      lowerBound: 0.95,
      upperBound: 1.0,
    )..value = 1.0;

    _initializePlaylist();
    _initializeFavorites();
    _configureAudioSession();

    // Listen to player state changes
    _player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
        });
      }
    });

    // Listen to duration changes
    _player.durationStream.listen((duration) {
      if (mounted && duration != null) {
        setState(() {
          _duration = duration;
        });
      }
    });

    // Listen to position changes
    _player.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _position = position;
        });
        // Check if track ended
        if (_duration.inSeconds > 0 &&
            position.inSeconds >= _duration.inSeconds - 1 &&
            !_hasHandledTrackEnd) {
          _hasHandledTrackEnd = true;
          _handleTrackEnd();
        } else if (position.inSeconds < _duration.inSeconds - 2) {
          _hasHandledTrackEnd = false;
        }
      }
    });
  }

  Future<void> _initializeFavorites() async {
    await _favoritesService.initialize();
  }

  Future<void> _configureAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    await session.setActive(true);
  }

  void _initializePlaylist() {
    if (widget.playlist != null && widget.playlist!.isNotEmpty) {
      _playlist = List.from(widget.playlist!);
      if (widget.initialSong != null) {
        final index = _playlist.indexWhere(
          (s) => s.id == widget.initialSong!.id,
        );
        _currentIndex = index >= 0 ? index : 0;
      } else {
        _currentIndex = 0;
      }
      _currentSong = _playlist[_currentIndex];
      _loadCurrentSong();
    } else if (widget.initialSong != null) {
      _playlist = [widget.initialSong!];
      _currentIndex = 0;
      _currentSong = widget.initialSong;
      _loadCurrentSong();
    } else {
      // Fallback to old behavior
      _initializeAudio();
    }
  }

  void _handleTrackEnd() {
    if (_repeatMode == RepeatMode.one) {
      _player.seek(Duration.zero);
      _player.play();
    } else if (_repeatMode == RepeatMode.all ||
        (_currentIndex < _playlist.length - 1)) {
      _playNext();
    } else {
      // End of playlist
      _player.pause();
      setState(() {
        _isPlaying = false;
      });
    }
  }

  Future<void> _loadCurrentSong() async {
    if (_currentSong == null) return;

    setState(() {
      _isLoading = true;
      _isFavorite = _favoritesService.isFavorite(_currentSong!.id);
      _hasHandledTrackEnd = false;
      // Reset album art to clear previous song's cover image
      _hasAlbumArt = false;
      _albumArtBytes = null;
      _albumArtFilePath = null;
    });

    try {
      await _player.setAudioSource(
        AudioSource.asset(
          _currentSong!.assetPath,
          tag: _buildMediaItem(_currentSong!),
        ),
      );
      await _extractMetadata();

      // Save album art to file for notification display
      Uint8List? artBytesToSave;
      if (_hasAlbumArt && _albumArtBytes != null) {
        artBytesToSave = _albumArtBytes;
        await _extractColorsFromBytes(_albumArtBytes!);
      } else if (_currentSong!.albumArtBytes != null) {
        artBytesToSave = _currentSong!.albumArtBytes;
        await _extractColorsFromBytes(_currentSong!.albumArtBytes!);
        setState(() {
          _albumArtBytes = _currentSong!.albumArtBytes;
          _hasAlbumArt = true;
        });
      }

      // Save album art to file and update MediaItem
      if (artBytesToSave != null) {
        final filePath = await _saveAlbumArtToFile(artBytesToSave);
        if (filePath != null && mounted) {
          final wasPlaying = _isPlaying;
          final currentPosition = _position;

          setState(() {
            _albumArtFilePath = filePath;
          });

          // Update the MediaItem with the file URI
          // Only update if not playing to avoid interrupting playback
          if (!wasPlaying) {
            await _player.setAudioSource(
              AudioSource.asset(
                _currentSong!.assetPath,
                tag: _buildMediaItem(_currentSong!),
              ),
            );
            // Restore position if we had one
            if (currentPosition > Duration.zero) {
              await _player.seek(currentPosition);
            }
          } else {
            // If playing, update MediaItem without interrupting
            // The notification will update on the next metadata refresh
            // For now, we'll update it on the next song load
          }
        }
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading audio: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeAudio() async {
    try {
      await _player.setAudioSource(
        AudioSource.asset(
          'sounds/music.mp3',
          tag: _buildMediaItem(
            Song(
              id: 'default',
              title: 'Music',
              artist: 'Unknown Artist',
              album: 'Unknown Album',
              assetPath: 'sounds/music.mp3',
              albumArtPath: 'images/ball.png',
            ),
          ),
        ),
      );
      await _extractMetadata();
      if (_hasAlbumArt && _albumArtBytes != null) {
        await _extractColorsFromBytes(_albumArtBytes!);
      }
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading audio: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _extractMetadata() async {
    if (_currentSong == null) {
      // Fallback to old behavior - full album art extraction
      try {
        final byteData = await rootBundle.load('sounds/music.mp3');
        final bytes = byteData.buffer.asUint8List();
        final mp3Instance = MP3Instance(bytes);
        mp3Instance.parseTagsSync();
        final tags = mp3Instance.getMetaTags();

        if (mounted && tags != null) {
          setState(() {
            _songTitle = tags['Title'] ?? tags['TIT2'] ?? "Unknown Title";
            _artistName = tags['Artist'] ?? tags['TPE1'] ?? "Unknown Artist";
            _albumName = tags['Album'] ?? tags['TALB'] ?? "Unknown Album";

            // Extract album art - comprehensive extraction
            final apicKeys = ['APIC', 'apic', 'PIC', 'pic', 'APIC:', 'PIC:'];
            for (var key in apicKeys) {
              if (tags.containsKey(key)) {
                final apicData = tags[key];
                if (apicData is Uint8List && apicData.length > 100) {
                  _albumArtBytes = apicData;
                  _hasAlbumArt = true;
                  break;
                } else if (apicData is Map) {
                  final mapKeys = [
                    'Image',
                    'image',
                    'data',
                    'Data',
                    'picture',
                    'Picture',
                    'artwork',
                    'Artwork',
                  ];
                  for (var mapKey in mapKeys) {
                    if (apicData.containsKey(mapKey)) {
                      final imageData = apicData[mapKey];
                      if (imageData is Uint8List && imageData.length > 100) {
                        _albumArtBytes = imageData;
                        _hasAlbumArt = true;
                        break;
                      }
                    }
                  }
                  if (_hasAlbumArt) break;

                  // Try to find any Uint8List in the map
                  apicData.forEach((k, v) {
                    if (v is Uint8List && v.length > 100 && !_hasAlbumArt) {
                      _albumArtBytes = v;
                      _hasAlbumArt = true;
                    }
                  });
                  if (_hasAlbumArt) break;
                }
              }
            }

            // Method 2: Search all tags for image data
            if (!_hasAlbumArt) {
              tags.forEach((key, value) {
                final keyStr = key.toString().toUpperCase();
                if (keyStr.contains('PIC') ||
                    keyStr.contains('APIC') ||
                    keyStr.contains('COVER') ||
                    keyStr.contains('ART')) {
                  if (value is Uint8List && value.length > 100) {
                    _albumArtBytes = value;
                    _hasAlbumArt = true;
                  } else if (value is Map) {
                    value.forEach((subKey, subValue) {
                      if (subValue is Uint8List &&
                          subValue.length > 100 &&
                          !_hasAlbumArt) {
                        _albumArtBytes = subValue;
                        _hasAlbumArt = true;
                      }
                    });
                  }
                }
              });
            }

            // Method 3: Try to extract from raw bytes if still not found
            if (!_hasAlbumArt) {
              _tryExtractAlbumArtFromRawBytes(bytes);
            }
          });
        }
      } catch (e, stackTrace) {
        debugPrint('Error extracting metadata: $e');
        debugPrint('Stack trace: $stackTrace');
        if (mounted) {
          setState(() {
            _songTitle = "Music";
            _artistName = "Unknown Artist";
            _albumName = "Unknown Album";
          });
        }
      }
      return;
    }

    // Use song metadata directly
    setState(() {
      _songTitle = _currentSong!.title;
      _artistName = _currentSong!.artist;
      _albumName = _currentSong!.album;
      if (_currentSong!.albumArtBytes != null) {
        _albumArtBytes = _currentSong!.albumArtBytes;
        _hasAlbumArt = true;
      }
    });

    // Try to extract metadata from file if available
    try {
      final byteData = await rootBundle.load(_currentSong!.assetPath);
      final bytes = byteData.buffer.asUint8List();
      final mp3Instance = MP3Instance(bytes);
      mp3Instance.parseTagsSync();
      final tags = mp3Instance.getMetaTags();

      if (mounted && tags != null) {
        setState(() {
          _songTitle = tags['Title'] ?? tags['TIT2'] ?? _currentSong!.title;
          _artistName = tags['Artist'] ?? tags['TPE1'] ?? _currentSong!.artist;
          _albumName = tags['Album'] ?? tags['TALB'] ?? _currentSong!.album;

          // Comprehensive album art extraction
          final apicKeys = ['APIC', 'apic', 'PIC', 'pic', 'APIC:', 'PIC:'];
          for (var key in apicKeys) {
            if (tags.containsKey(key)) {
              final apicData = tags[key];
              if (apicData is Uint8List && apicData.length > 100) {
                _albumArtBytes = apicData;
                _hasAlbumArt = true;
                break;
              } else if (apicData is Map) {
                final mapKeys = [
                  'Image',
                  'image',
                  'data',
                  'Data',
                  'picture',
                  'Picture',
                  'artwork',
                  'Artwork',
                ];
                for (var mapKey in mapKeys) {
                  if (apicData.containsKey(mapKey)) {
                    final imageData = apicData[mapKey];
                    if (imageData is Uint8List && imageData.length > 100) {
                      _albumArtBytes = imageData;
                      _hasAlbumArt = true;
                      break;
                    }
                  }
                }
                if (_hasAlbumArt) break;

                // Try to find any Uint8List in the map
                apicData.forEach((k, v) {
                  if (v is Uint8List && v.length > 100 && !_hasAlbumArt) {
                    _albumArtBytes = v;
                    _hasAlbumArt = true;
                  }
                });
                if (_hasAlbumArt) break;
              }
            }
          }

          // Method 2: Search all tags for image data
          if (!_hasAlbumArt) {
            tags.forEach((key, value) {
              final keyStr = key.toString().toUpperCase();
              if (keyStr.contains('PIC') ||
                  keyStr.contains('APIC') ||
                  keyStr.contains('COVER') ||
                  keyStr.contains('ART')) {
                if (value is Uint8List && value.length > 100) {
                  _albumArtBytes = value;
                  _hasAlbumArt = true;
                } else if (value is Map) {
                  value.forEach((subKey, subValue) {
                    if (subValue is Uint8List &&
                        subValue.length > 100 &&
                        !_hasAlbumArt) {
                      _albumArtBytes = subValue;
                      _hasAlbumArt = true;
                    }
                  });
                }
              }
            });
          }

          // Method 3: Try to extract from raw bytes if still not found
          if (!_hasAlbumArt) {
            _tryExtractAlbumArtFromRawBytes(bytes);
          }
        });
      }
    } catch (e) {
      debugPrint('Error extracting metadata from file: $e');
    }
  }

  Future<void> _extractColorsFromBytes(Uint8List imageBytes) async {
    try {
      final imageProvider = MemoryImage(imageBytes);
      final PaletteGenerator paletteGenerator =
          await PaletteGenerator.fromImageProvider(imageProvider);

      if (mounted) {
        setState(() {
          _dominantColor =
              paletteGenerator.dominantColor?.color ??
              paletteGenerator.vibrantColor?.color ??
              paletteGenerator.mutedColor?.color ??
              Colors.deepPurple;
        });
      }
    } catch (e) {
      debugPrint('Error extracting colors: $e');
    }
  }

  // Fallback method: Try to extract album art from raw MP3 bytes
  void _tryExtractAlbumArtFromRawBytes(Uint8List bytes) {
    try {
      // ID3 tags are usually at the beginning of the file
      // Search only the first 500KB to avoid scanning the entire audio data
      final searchLimit = bytes.length > 500000 ? 500000 : bytes.length;

      // Look for JPEG/PNG magic bytes in the ID3 tag area
      // JPEG starts with FF D8 FF
      // PNG starts with 89 50 4E 47
      for (int i = 0; i < searchLimit - 4; i++) {
        // Check for JPEG
        if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
          // Found JPEG start, find the end
          int jpegEnd = _findJpegEnd(bytes, i);
          if (jpegEnd > i + 1000) {
            // At least 1KB image
            final imageBytes = bytes.sublist(i, jpegEnd);
            debugPrint('Found JPEG in raw bytes: ${imageBytes.length} bytes');
            setState(() {
              _albumArtBytes = imageBytes;
              _hasAlbumArt = true;
            });
            return;
          }
        }
        // Check for PNG
        if (bytes[i] == 0x89 &&
            bytes[i + 1] == 0x50 &&
            bytes[i + 2] == 0x4E &&
            bytes[i + 3] == 0x47) {
          // Found PNG start, find the end
          int pngEnd = _findPngEnd(bytes, i);
          if (pngEnd > i + 1000) {
            // At least 1KB image
            final imageBytes = bytes.sublist(i, pngEnd);
            debugPrint('Found PNG in raw bytes: ${imageBytes.length} bytes');
            setState(() {
              _albumArtBytes = imageBytes;
              _hasAlbumArt = true;
            });
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Error in raw bytes extraction: $e');
    }
  }

  int _findJpegEnd(Uint8List bytes, int start) {
    // JPEG ends with FF D9
    for (int i = start + 2; i < bytes.length - 1; i++) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) {
        return i + 2;
      }
    }
    return bytes.length; // Return end of file if not found
  }

  int _findPngEnd(Uint8List bytes, int start) {
    // PNG ends with IEND chunk: 49 45 4E 44 AE 42 60 82
    for (int i = start + 8; i < bytes.length - 8; i++) {
      if (bytes[i] == 0x49 &&
          bytes[i + 1] == 0x45 &&
          bytes[i + 2] == 0x4E &&
          bytes[i + 3] == 0x44 &&
          bytes[i + 4] == 0xAE &&
          bytes[i + 5] == 0x42 &&
          bytes[i + 6] == 0x60 &&
          bytes[i + 7] == 0x82) {
        return i + 8;
      }
    }
    return bytes.length; // Return end of file if not found
  }

  @override
  void dispose() {
    _player.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
      _scaleController.reverse();
    } else {
      await _player.play();
      _scaleController.forward();
    }
  }

  Future<void> _playNext() async {
    if (_playlist.isEmpty) return;

    if (_isShuffled) {
      final currentShuffledIndex = _shuffledIndices.indexOf(_currentIndex);
      if (currentShuffledIndex < _shuffledIndices.length - 1) {
        _currentIndex = _shuffledIndices[currentShuffledIndex + 1];
      } else if (_repeatMode == RepeatMode.all) {
        _shufflePlaylist();
        _currentIndex = _shuffledIndices[0];
      } else {
        return; // End of playlist
      }
    } else {
      if (_currentIndex < _playlist.length - 1) {
        _currentIndex++;
      } else if (_repeatMode == RepeatMode.all) {
        _currentIndex = 0;
      } else {
        return; // End of playlist
      }
    }

    _currentSong = _playlist[_currentIndex];
    await _loadCurrentSong();
    if (_isPlaying) {
      await _player.play();
    }
  }

  Future<void> _playPrevious() async {
    if (_playlist.isEmpty) return;

    if (_position.inSeconds > 3) {
      // If more than 3 seconds into song, restart it
      await _player.seek(Duration.zero);
      return;
    }

    if (_isShuffled) {
      final currentShuffledIndex = _shuffledIndices.indexOf(_currentIndex);
      if (currentShuffledIndex > 0) {
        _currentIndex = _shuffledIndices[currentShuffledIndex - 1];
      } else if (_repeatMode == RepeatMode.all) {
        _shufflePlaylist();
        _currentIndex = _shuffledIndices[_shuffledIndices.length - 1];
      } else {
        _currentIndex = 0;
      }
    } else {
      if (_currentIndex > 0) {
        _currentIndex--;
      } else if (_repeatMode == RepeatMode.all) {
        _currentIndex = _playlist.length - 1;
      } else {
        _currentIndex = 0;
      }
    }

    _currentSong = _playlist[_currentIndex];
    await _loadCurrentSong();
    if (_isPlaying) {
      await _player.play();
    }
  }

  void _toggleShuffle() {
    setState(() {
      _isShuffled = !_isShuffled;
      if (_isShuffled) {
        _shufflePlaylist();
      }
    });
  }

  void _shufflePlaylist() {
    _shuffledIndices = List.generate(_playlist.length, (i) => i);
    _shuffledIndices.shuffle(Random());
    // Ensure current song stays in position initially
    final currentPos = _shuffledIndices.indexOf(_currentIndex);
    if (currentPos > 0) {
      _shuffledIndices.removeAt(currentPos);
      _shuffledIndices.insert(0, _currentIndex);
    }
  }

  void _toggleRepeat() {
    setState(() {
      switch (_repeatMode) {
        case RepeatMode.off:
          _repeatMode = RepeatMode.all;
          break;
        case RepeatMode.all:
          _repeatMode = RepeatMode.one;
          break;
        case RepeatMode.one:
          _repeatMode = RepeatMode.off;
          break;
      }
    });
  }

  Future<void> _toggleFavorite() async {
    if (_currentSong == null) return;
    final isFavorite = await _favoritesService.toggleFavorite(_currentSong!.id);
    setState(() {
      _isFavorite = isFavorite;
    });
  }

  void _shareTrack() {
    Share.share(
      'Check out this song: $_songTitle by $_artistName',
      subject: 'Music Recommendation',
    );
  }

  Future<String?> _saveAlbumArtToFile(Uint8List imageBytes) async {
    try {
      final tempDir = await getTemporaryDirectory();
      // Clean up old album art files
      if (_albumArtFilePath != null) {
        try {
          final oldFile = File(_albumArtFilePath!);
          if (await oldFile.exists()) {
            await oldFile.delete();
          }
        } catch (e) {
          // Ignore cleanup errors
        }
      }
      final file = File(
        '${tempDir.path}/album_art_${_currentSong?.id ?? 'current'}.jpg',
      );
      await file.writeAsBytes(imageBytes);
      return file.path;
    } catch (e) {
      debugPrint('Error saving album art to file: $e');
      return null;
    }
  }

  Uri? _artUriForSong(Song song) {
    // Prefer file path if available (for notifications)
    if (_albumArtFilePath != null) {
      return Uri.file(_albumArtFilePath!);
    }
    // Fallback to asset path
    final path = song.albumArtPath;
    if (path == null || path.isEmpty) return null;
    final normalized = path
        .split('/')
        .map((segment) => Uri.encodeComponent(segment))
        .join('/');
    return Uri.parse('asset:///$normalized');
  }

  MediaItem _buildMediaItem(Song song) {
    return MediaItem(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.duration,
      artUri: _artUriForSong(song) ?? Uri.parse('asset:///images/ball.png'),
    );
  }

  void _navigateToAlbum() {
    if (_currentSong == null) return;

    // Initialize albums if not already done
    _musicService.initializeAlbums();

    if (_musicService.albums.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No albums available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Find the album that contains this song
    try {
      final album = _musicService.albums.firstWhere(
        (album) => album.name == _currentSong!.album,
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => AlbumDetailPage(album: album)),
      );
    } catch (e) {
      // If album not found, show a message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Album "${_currentSong!.album}" not found'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _dominantColor,
              _dominantColor.withValues(alpha: 0.8),
              Colors.black,
            ],
            stops: const [0.0, 0.3, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(context),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _buildPlayerContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
              size: 32,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          Column(
            children: [
              Text(
                'PLAYING FROM ALBUM',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _albumName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Theme(
            data: Theme.of(context).copyWith(
              popupMenuTheme: PopupMenuThemeData(
                color: Colors.grey[900],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                switch (value) {
                  case 'share':
                    _shareTrack();
                    break;
                  case 'favorite':
                    _toggleFavorite();
                    break;
                  case 'view_album':
                    _navigateToAlbum();
                    break;
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem<String>(
                  value: 'favorite',
                  child: Row(
                    children: [
                      Icon(
                        _isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: _isFavorite ? Colors.red : Colors.white70,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _isFavorite
                            ? 'Remove from Favorites'
                            : 'Add to Favorites',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'share',
                  child: const Row(
                    children: [
                      Icon(Icons.share, color: Colors.white70),
                      SizedBox(width: 12),
                      Text('Share', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                if (_currentSong != null)
                  const PopupMenuItem<String>(
                    value: 'view_album',
                    child: Row(
                      children: [
                        Icon(Icons.album, color: Colors.white70),
                        SizedBox(width: 12),
                        Text(
                          'View Album',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          const Spacer(flex: 2),
          _buildAlbumCover(),
          const Spacer(flex: 2),
          _buildSongInfo(),
          const SizedBox(height: 32),
          _buildProgressBar(),
          const SizedBox(height: 16),
          _buildControlButtons(),
          const SizedBox(height: 24),
          _buildShareButton(),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildAlbumCover() {
    return Hero(
      tag: 'album_cover_${_currentSong?.id ?? 'default'}',
      child: Container(
        width: MediaQuery.of(context).size.width * 0.85,
        height: MediaQuery.of(context).size.width * 0.85,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 40,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _hasAlbumArt && _albumArtBytes != null
              ? Image.memory(
                  _albumArtBytes!,
                  fit: BoxFit.cover,
                  key: ValueKey('album_art_${_currentSong?.id ?? 'default'}'),
                )
              : Container(
                  color: _dominantColor.withValues(alpha: 0.3),
                  child: const Icon(
                    Icons.music_note,
                    size: 100,
                    color: Colors.white54,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSongInfo() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _songTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _artistName,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite
                    ? Colors.red
                    : Colors.white.withValues(alpha: 0.7),
                size: 28,
              ),
              onPressed: _toggleFavorite,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
            thumbColor: Colors.white,
            overlayColor: Colors.white.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: _position.inSeconds.toDouble(),
            max: _duration.inSeconds.toDouble() > 0
                ? _duration.inSeconds.toDouble()
                : 1.0,
            onChanged: (value) async {
              await _player.seek(Duration(seconds: value.toInt()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(_position),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
              Text(
                _formatDuration(_duration),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: Icon(
            Icons.shuffle,
            color: _isShuffled
                ? Colors.green
                : Colors.white.withValues(alpha: 0.7),
            size: 24,
          ),
          onPressed: _toggleShuffle,
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          child: IconButton(
            icon: const Icon(
              Icons.skip_previous,
              color: Colors.white,
              size: 36,
            ),
            onPressed: _playPrevious,
          ),
        ),
        const SizedBox(width: 20),
        ScaleTransition(
          scale: _scaleController,
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: IconButton(
              icon: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.black,
                size: 40,
              ),
              onPressed: _togglePlayPause,
            ),
          ),
        ),
        const SizedBox(width: 20),
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          child: IconButton(
            icon: const Icon(Icons.skip_next, color: Colors.white, size: 36),
            onPressed: _playNext,
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          icon: Icon(
            _repeatMode == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
            color: _repeatMode != RepeatMode.off
                ? Colors.green
                : Colors.white.withValues(alpha: 0.7),
            size: 24,
          ),
          onPressed: _toggleRepeat,
        ),
      ],
    );
  }

  Widget _buildShareButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: _shareTrack,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.share,
              color: Colors.white.withValues(alpha: 0.9),
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'Share',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
