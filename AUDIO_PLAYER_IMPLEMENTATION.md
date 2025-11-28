# Audio Player Implementation Documentation

This document provides a comprehensive explanation of how the Spotify-like audio player is implemented in this Flutter application. It covers all features including albums, favorites, playback controls, and UI components.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Dependencies and Libraries](#dependencies-and-libraries)
3. [Data Models](#data-models)
4. [Services](#services)
5. [Main Application Entry](#main-application-entry)
6. [Library Page (Albums View)](#library-page-albums-view)
7. [Favorites Page](#favorites-page)
8. [Audio Player Page](#audio-player-page)
9. [Key Features Implementation](#key-features-implementation)

---

## Architecture Overview

The audio player follows a modular architecture with clear separation of concerns:

-   **Models**: Data structures for `Song` and `Album`
-   **Services**: Business logic for music management (`MusicService`) and favorites (`FavoritesService`)
-   **Pages**: UI components for Library, Favorites, and Audio Player
-   **State Management**: Uses Flutter's built-in `StatefulWidget` for local state management

---

## Dependencies and Libraries

### Audio Playback

**Library**: `just_audio: ^0.9.40`

Used for audio playback functionality. Provides `AudioPlayer` class for playing, pausing, seeking, and managing audio streams.

```4:4:lib/main.dart
import 'package:just_audio/just_audio.dart';
```

### ID3 Metadata Extraction

**Library**: `id3: ^1.0.2`

Used to extract metadata (title, artist, album, album art) from MP3 files.

```6:6:lib/audio_page.dart
import 'package:id3/id3.dart';
```

### Color Palette Generation

**Library**: `palette_generator: ^0.3.3+4`

Extracts dominant colors from album art images to create dynamic gradient backgrounds.

```3:3:lib/audio_page.dart
import 'package:palette_generator/palette_generator.dart';
```

### Share Functionality

**Library**: `share_plus: ^10.1.4`

Enables sharing songs with other apps.

```4:4:lib/audio_page.dart
import 'package:share_plus/share_plus.dart';
```

### Persistent Storage

**Library**: `shared_preferences: ^2.3.3`

Stores favorite songs list persistently across app sessions.

```1:1:lib/services/favorites_service.dart
import 'package:shared_preferences/shared_preferences.dart';
```

---

## Data Models

### Song Model

**Location**: `lib/models/song.dart`

The `Song` model represents a single audio track with all its metadata.

```3:22:lib/models/song.dart
class Song {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String assetPath;
  final Duration? duration;
  final Uint8List? albumArtBytes;
  final String? albumArtPath;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.assetPath,
    this.duration,
    this.albumArtBytes,
    this.albumArtPath,
  });
```

**Key Properties**:

-   `id`: Unique identifier for the song
-   `title`, `artist`, `album`: Metadata information
-   `assetPath`: Path to the audio file in assets
-   `albumArtBytes`: Album cover image as bytes (extracted from MP3)
-   `duration`: Song length (optional)

The model includes JSON serialization methods (`toJson`, `fromJson`) and a `copyWith` method for immutable updates.

### Album Model

**Location**: `lib/models/album.dart`

The `Album` model groups songs together and includes album-level metadata.

```4:21:lib/models/album.dart
class Album {
  final String id;
  final String name;
  final String artist;
  final String? coverArtPath;
  final Uint8List? coverArtBytes;
  final List<Song> songs;
  final int year;

  Album({
    required this.id,
    required this.name,
    required this.artist,
    this.coverArtPath,
    this.coverArtBytes,
    required this.songs,
    this.year = 2024,
  });
```

**Computed Properties**:

-   `songCount`: Returns the number of songs in the album
-   `totalDuration`: Calculates the sum of all song durations

---

## Services

### MusicService

**Location**: `lib/services/music_service.dart`

Singleton service that manages albums and songs data. Currently uses hardcoded data, but structured to easily switch to database or API.

```4:12:lib/services/music_service.dart
class MusicService {
  static final MusicService _instance = MusicService._internal();
  factory MusicService() => _instance;
  MusicService._internal();

  // Sample albums data - in a real app, this would come from a database or API
  List<Album> _albums = [];

  List<Album> get albums => List.unmodifiable(_albums);
```

**Key Methods**:

-   `initializeAlbums()`: Populates the albums list with sample data
-   `getAlbumById(String id)`: Retrieves an album by its ID
-   `getSongById(String id)`: Finds a song across all albums
-   `getAllSongs()`: Returns a flat list of all songs from all albums
-   `getSongsByAlbum(String albumId)`: Gets all songs for a specific album

**Album Initialization**:

```14:46:lib/services/music_service.dart
  void initializeAlbums() {
    // Single album with all 3 songs
    _albums = [
      Album(
        id: 'album1',
        name: 'Game Soundtracks',
        artist: 'Various Artists',
        year: 2024,
        songs: [
          Song(
            id: 'song1',
            title: 'Battlefield',
            artist: 'Various Artists',
            album: 'Game Soundtracks',
            assetPath: 'sounds/15. Battlefield.mp3',
          ),
          Song(
            id: 'song2',
            title: 'God of War',
            artist: 'Various Artists',
            album: 'Game Soundtracks',
            assetPath: 'sounds/God of War.mp3',
          ),
          Song(
            id: 'song3',
            title: 'The Witcher 3',
            artist: 'Various Artists',
            album: 'Game Soundtracks',
            assetPath: 'sounds/The Witcher 3.mp3',
          ),
        ],
      ),
    ];
  }
```

### FavoritesService

**Location**: `lib/services/favorites_service.dart`

Singleton service that manages favorite songs using `SharedPreferences` for persistence.

```4:10:lib/services/favorites_service.dart
class FavoritesService {
  static final FavoritesService _instance = FavoritesService._internal();
  factory FavoritesService() => _instance;
  FavoritesService._internal();

  static const String _favoritesKey = 'favorite_songs';
  List<String> _favoriteIds = [];
```

**Key Methods**:

-   `initialize()`: Loads favorites from storage
-   `isFavorite(String songId)`: Checks if a song is favorited
-   `toggleFavorite(String songId)`: Adds or removes a song from favorites
-   `getFavoriteSongs(List<Song> allSongs)`: Filters a song list to only favorites

**Persistence Implementation**:

```16:33:lib/services/favorites_service.dart
  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favoritesJson = prefs.getStringList(_favoritesKey);
      _favoriteIds = favoritesJson ?? [];
    } catch (e) {
      _favoriteIds = [];
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favoritesKey, _favoriteIds);
    } catch (e) {
      // Handle error silently
    }
  }
```

---

## Main Application Entry

**Location**: `lib/music_player_app.dart`

The main entry point for the music player. Uses a bottom navigation bar to switch between Library and Favorites pages.

```6:19:lib/music_player_app.dart
class MusicPlayerApp extends StatefulWidget {
  const MusicPlayerApp({super.key});

  @override
  State<MusicPlayerApp> createState() => _MusicPlayerAppState();
}

class _MusicPlayerAppState extends State<MusicPlayerApp> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const LibraryPage(),
    const FavoritesPage(),
  ];
```

**Navigation Implementation**:

```21:64:lib/music_player_app.dart
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: Colors.black,
          selectedItemColor: Colors.green,
          unselectedItemColor: Colors.white54,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.library_music),
              label: 'Library',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite),
              label: 'Favorites',
            ),
          ],
        ),
      ),
    );
  }
```

**Key Features**:

-   Uses `IndexedStack` to maintain page state when switching tabs
-   Black background with green accent color (Spotify-like theme)
-   Two tabs: Library and Favorites

---

## Library Page (Albums View)

**Location**: `lib/library_page.dart`

Displays all available albums in a scrollable list. Each album card shows cover art, name, artist, song count, and year.

### Album List Display

```52:88:lib/library_page.dart
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Your Library',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _albums.isEmpty
          ? const Center(
              child: Text(
                'No albums available',
                style: TextStyle(color: Colors.white54),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _albums.length,
              itemBuilder: (context, index) {
                final album = _albums[index];
                return _buildAlbumCard(album);
              },
            ),
    );
  }
```

### Album Card Widget

Each album is displayed as a card with cover art, metadata, and a play button.

```90:173:lib/library_page.dart
  Widget _buildAlbumCard(Album album) {
    return Card(
      color: Colors.grey[900],
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _navigateToAlbum(album),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Album cover placeholder
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: album.coverArtBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          album.coverArtBytes!,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(
                        Icons.album,
                        color: Colors.white54,
                        size: 40,
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      album.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      album.artist,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${album.songCount} songs • ${album.year}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.play_circle_filled, color: Colors.green),
                iconSize: 40,
                onPressed: () {
                  if (album.songs.isNotEmpty) {
                    _navigateToPlayer(album.songs.first, album.songs);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
```

### Album Detail Page

When an album card is tapped, it navigates to `AlbumDetailPage` showing the full album information and song list.

```176:368:lib/library_page.dart
class AlbumDetailPage extends StatelessWidget {
  final Album album;

  const AlbumDetailPage({super.key, required this.album});

  void _navigateToPlayer(BuildContext context, Song song) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AudioPage(
          initialSong: song,
          playlist: album.songs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Album',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Album header
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[800],
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: album.coverArtBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              album.coverArtBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(
                            Icons.album,
                            color: Colors.white54,
                            size: 60,
                          ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          album.artist,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${album.songCount} songs • ${album.year}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Play button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (album.songs.isNotEmpty) {
                    _navigateToPlayer(context, album.songs.first);
                  }
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Songs list
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Songs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: album.songs.length,
                    itemBuilder: (context, index) {
                      final song = album.songs[index];
                      return ListTile(
                        leading: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 16,
                          ),
                        ),
                        title: Text(
                          song.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          song.artist,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.play_circle_outline),
                          color: Colors.white54,
                          onPressed: () => _navigateToPlayer(context, song),
                        ),
                        onTap: () => _navigateToPlayer(context, song),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## Favorites Page

**Location**: `lib/favorites_page.dart`

Displays all favorited songs in a scrollable list. Users can remove favorites or play songs directly.

### Loading Favorites

```19:32:lib/favorites_page.dart
  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    await _favoritesService.initialize();
    _musicService.initializeAlbums();
    final allSongs = _musicService.getAllSongs();
    setState(() {
      _favoriteSongs = _favoritesService.getFavoriteSongs(allSongs);
    });
  }
```

### Favorites List Display

```46:105:lib/favorites_page.dart
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Your Favorites',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _favoriteSongs.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 80,
                    color: Colors.white.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No favorite songs yet',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the heart icon on any song to add it here',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _favoriteSongs.length,
              itemBuilder: (context, index) {
                final song = _favoriteSongs[index];
                return _buildSongCard(song);
              },
            ),
    );
  }
```

### Song Card in Favorites

```107:171:lib/favorites_page.dart
  Widget _buildSongCard(Song song) {
    return Card(
      color: Colors.grey[900],
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(8),
          ),
          child: song.albumArtBytes != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    song.albumArtBytes!,
                    fit: BoxFit.cover,
                  ),
                )
              : const Icon(
                  Icons.music_note,
                  color: Colors.white54,
                ),
        ),
        title: Text(
          song.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${song.artist} • ${song.album}',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.favorite, color: Colors.red),
              onPressed: () async {
                await _favoritesService.removeFavorite(song.id);
                _loadFavorites();
              },
            ),
            IconButton(
              icon: const Icon(Icons.play_circle_outline, color: Colors.green),
              onPressed: () => _navigateToPlayer(song),
            ),
          ],
        ),
        onTap: () => _navigateToPlayer(song),
      ),
    );
  }
```

---

## Audio Player Page

**Location**: `lib/audio_page.dart`

The main audio player interface with full playback controls, album art display, and dynamic color theming.

### State Management

The player maintains extensive state for playback, UI, and playlist management.

```26:53:lib/audio_page.dart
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
```

### Audio Player Initialization

The player listens to multiple streams for state updates.

```55:103:lib/audio_page.dart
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
```

### Playlist Initialization

```109:131:lib/audio_page.dart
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
```

### Loading and Playing Songs

```149:183:lib/audio_page.dart
  Future<void> _loadCurrentSong() async {
    if (_currentSong == null) return;

    setState(() {
      _isLoading = true;
      _isFavorite = _favoritesService.isFavorite(_currentSong!.id);
      _hasHandledTrackEnd = false;
      // Reset album art to clear previous song's cover image
      _hasAlbumArt = false;
      _albumArtBytes = null;
    });

    try {
      await _player.setAudioSource(AudioSource.asset(_currentSong!.assetPath));
      await _extractMetadata();
      if (_hasAlbumArt && _albumArtBytes != null) {
        await _extractColorsFromBytes(_albumArtBytes!);
      } else if (_currentSong!.albumArtBytes != null) {
        await _extractColorsFromBytes(_currentSong!.albumArtBytes!);
        setState(() {
          _albumArtBytes = _currentSong!.albumArtBytes;
          _hasAlbumArt = true;
        });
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
```

### Metadata Extraction

The player extracts metadata from MP3 files using the `id3` library, with comprehensive fallback methods for album art extraction.

```203:411:lib/audio_page.dart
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
```

### Color Extraction from Album Art

Uses `palette_generator` to extract dominant colors for dynamic background gradients.

```413:431:lib/audio_page.dart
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
```

### Playback Controls

#### Play/Pause

```517:525:lib/audio_page.dart
  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
      _scaleController.reverse();
    } else {
      await _player.play();
      _scaleController.forward();
    }
  }
```

#### Next/Previous

```527:591:lib/audio_page.dart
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
```

#### Shuffle

```593:611:lib/audio_page.dart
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
```

#### Repeat

```613:627:lib/audio_page.dart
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
```

### UI Components

#### Background Gradient

The background uses a gradient based on the dominant color extracted from album art.

```692:722:lib/audio_page.dart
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
              _dominantColor.withOpacity(0.8),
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
```

#### Album Cover Display

```854:889:lib/audio_page.dart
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
              color: Colors.black.withOpacity(0.5),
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
                  color: _dominantColor.withOpacity(0.3),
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
```

#### Progress Bar

```936:983:lib/audio_page.dart
  Widget _buildProgressBar() {
    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white.withOpacity(0.3),
            thumbColor: Colors.white,
            overlayColor: Colors.white.withOpacity(0.2),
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
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              Text(
                _formatDuration(_duration),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
```

#### Control Buttons

```985:1056:lib/audio_page.dart
  Widget _buildControlButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: Icon(
            Icons.shuffle,
            color: _isShuffled ? Colors.green : Colors.white.withOpacity(0.7),
            size: 24,
          ),
          onPressed: _toggleShuffle,
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.1),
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
            color: Colors.white.withOpacity(0.1),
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
                : Colors.white.withOpacity(0.7),
            size: 24,
          ),
          onPressed: _toggleRepeat,
        ),
      ],
    );
  }
```

### Favorites Management

```629:635:lib/audio_page.dart
  Future<void> _toggleFavorite() async {
    if (_currentSong == null) return;
    final isFavorite = await _favoritesService.toggleFavorite(_currentSong!.id);
    setState(() {
      _isFavorite = isFavorite;
    });
  }
```

### Share Functionality

```637:642:lib/audio_page.dart
  void _shareTrack() {
    Share.share(
      'Check out this song: $_songTitle by $_artistName',
      subject: 'Music Recommendation',
    );
  }
```

### Track End Handling

Automatically handles track completion and moves to next song based on repeat mode.

```133:147:lib/audio_page.dart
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
```

---

## Key Features Implementation

### 1. Dynamic Color Theming

**Implementation**: Extracts dominant color from album art using `palette_generator` and applies it as a gradient background.

**Code Location**: `_extractColorsFromBytes()` method in `audio_page.dart`

### 2. Album Art Extraction

**Implementation**: Multiple fallback methods to extract album art from MP3 files:

1. Standard ID3 tag extraction (APIC/PIC)
2. Search all tags for image-related keys
3. Raw byte scanning for JPEG/PNG magic bytes

**Code Location**: `_extractMetadata()` and `_tryExtractAlbumArtFromRawBytes()` methods

### 3. Playlist Management

**Implementation**: Maintains a playlist list and current index. Supports:

-   Shuffle mode with shuffled indices array
-   Repeat modes: off, all, one
-   Navigation between songs

**Code Location**: Playlist-related state variables and navigation methods

### 4. Persistent Favorites

**Implementation**: Uses `SharedPreferences` to store favorite song IDs persistently.

**Code Location**: `FavoritesService` class

### 5. Hero Animations

**Implementation**: Uses Flutter's `Hero` widget for smooth album cover transitions.

**Code Location**: `_buildAlbumCover()` method with Hero tag

### 6. Real-time Progress Updates

**Implementation**: Listens to `positionStream` from `AudioPlayer` for real-time position updates.

**Code Location**: `initState()` method with stream listeners

### 7. Metadata Fallback

**Implementation**: Falls back to song model data if MP3 metadata extraction fails.

**Code Location**: `_extractMetadata()` method

---

## Navigation Flow

1. **Main App** → `MusicPlayerApp` (bottom navigation)
2. **Library Tab** → `LibraryPage` → `AlbumDetailPage` → `AudioPage`
3. **Favorites Tab** → `FavoritesPage` → `AudioPage`
4. **AudioPage** → Can navigate to `AlbumDetailPage` via menu

---

## Assets Configuration

Audio files are stored in the `sounds/` directory and declared in `pubspec.yaml`:

```74:79:pubspec.yaml
    assets:
        - images/ball.png
        - sounds/music.mp3
        - sounds/15. Battlefield.mp3
        - sounds/God of War.mp3
        - sounds/The Witcher 3.mp3
```

---

## Summary

This audio player implementation provides a complete Spotify-like experience with:

-   Album browsing and organization
-   Favorites management with persistence
-   Full playback controls (play, pause, next, previous)
-   Shuffle and repeat modes
-   Dynamic color theming from album art
-   Album art extraction from MP3 files
-   Metadata extraction (title, artist, album)
-   Share functionality
-   Smooth animations and transitions
-   Real-time progress tracking
-   Playlist management

The architecture is modular and maintainable, making it easy to extend with additional features like search, playlists, equalizer, or integration with music streaming services.

---

## Background Playback & Notification Controls

To let music continue playing outside the app and expose play/pause/skip controls in the Android/iOS notification area, the project integrates `audio_service`, `audio_session`, and `just_audio_background`.

-   **Dependencies (`pubspec.yaml`)**

    -   `audio_service` registers platform media sessions and links the Flutter engine to the system notification.
    -   `just_audio_background` bridges `just_audio` with `audio_service`, automatically publishing metadata for the active track.
    -   `audio_session` requests the appropriate audio focus category (music) so playback can continue in the background.

-   **App Initialization (`lib/main.dart`)**

    ```13:33:lib/main.dart
    WidgetsFlutterBinding.ensureInitialized();
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.example.flutter_application_test.audio',
      androidNotificationChannelName: 'Music playback',
      androidNotificationOngoing: true,
    );
    ```

    `JustAudioBackground.init` must run before `runApp` so that the notification channel is ready when the player starts.

-   **Activity Setup**

    Android’s entry activity extends `AudioServiceActivity` instead of `FlutterActivity`, ensuring the plugin receives the correct `FlutterEngine`.

    ```1:5:android/app/src/main/kotlin/com/example/flutter_application_test/MainActivity.kt
    import com.ryanheise.audioservice.AudioServiceActivity
    class MainActivity : AudioServiceActivity()
    ```

-   **Platform Permissions**

    -   Android manifest adds the media foreground service permission plus the `AudioService` declaration:

        ```14:27:android/app/src/main/AndroidManifest.xml
        <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
        <service
            android:name="com.ryanheise.audioservice.AudioService"
            android:enabled="true"
            android:exported="false"
            android:foregroundServiceType="mediaPlayback" />
        ```

    -   iOS `Info.plist` enables the `audio` background mode so playback continues when the app is suspended.

-   **Player Integration (`lib/audio_page.dart`)**

    -   Configures an `AudioSession` for music playback during `initState`.
    -   Every `AudioSource.asset` is created with a `MediaItem` tag that includes title/artist/album/duration and an `artUri`. Those tags populate the notification UI.
    -   When playback state changes (play, pause, skip), `just_audio_background` automatically reflects the state in the notification, giving the user lock-screen and shade controls.

With these pieces in place, songs keep playing after the user leaves the UI, and the system notification exposes media controls plus artwork/metadata without reopening the app.
