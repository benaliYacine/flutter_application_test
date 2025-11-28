import '../models/album.dart';
import '../models/song.dart';

class MusicService {
  static final MusicService _instance = MusicService._internal();
  factory MusicService() => _instance;
  MusicService._internal();

  // Sample albums data - in a real app, this would come from a database or API
  List<Album> _albums = [];

  List<Album> get albums => List.unmodifiable(_albums);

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
            albumArtPath: 'images/ball.png',
          ),
          Song(
            id: 'song2',
            title: 'God of War',
            artist: 'Various Artists',
            album: 'Game Soundtracks',
            assetPath: 'sounds/God of War.mp3',
            albumArtPath: 'images/ball.png',
          ),
          Song(
            id: 'song3',
            title: 'The Witcher 3',
            artist: 'Various Artists',
            album: 'Game Soundtracks',
            assetPath: 'sounds/The Witcher 3.mp3',
            albumArtPath: 'images/ball.png',
          ),
        ],
      ),
    ];
  }

  Album? getAlbumById(String id) {
    try {
      return _albums.firstWhere((album) => album.id == id);
    } catch (e) {
      return null;
    }
  }

  Song? getSongById(String id) {
    for (var album in _albums) {
      try {
        return album.songs.firstWhere((song) => song.id == id);
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  List<Song> getAllSongs() {
    return _albums.expand((album) => album.songs).toList();
  }

  List<Song> getSongsByAlbum(String albumId) {
    final album = getAlbumById(albumId);
    return album?.songs ?? [];
  }
}
