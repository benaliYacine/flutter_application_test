import 'package:shared_preferences/shared_preferences.dart';
import '../models/song.dart';

class FavoritesService {
  static final FavoritesService _instance = FavoritesService._internal();
  factory FavoritesService() => _instance;
  FavoritesService._internal();

  static const String _favoritesKey = 'favorite_songs';
  List<String> _favoriteIds = [];

  Future<void> initialize() async {
    await _loadFavorites();
  }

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

  bool isFavorite(String songId) {
    return _favoriteIds.contains(songId);
  }

  Future<bool> toggleFavorite(String songId) async {
    if (_favoriteIds.contains(songId)) {
      _favoriteIds.remove(songId);
    } else {
      _favoriteIds.add(songId);
    }
    await _saveFavorites();
    return isFavorite(songId);
  }

  Future<void> addFavorite(String songId) async {
    if (!_favoriteIds.contains(songId)) {
      _favoriteIds.add(songId);
      await _saveFavorites();
    }
  }

  Future<void> removeFavorite(String songId) async {
    _favoriteIds.remove(songId);
    await _saveFavorites();
  }

  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);

  List<Song> getFavoriteSongs(List<Song> allSongs) {
    return allSongs.where((song) => _favoriteIds.contains(song.id)).toList();
  }

  Future<void> clearFavorites() async {
    _favoriteIds.clear();
    await _saveFavorites();
  }
}



