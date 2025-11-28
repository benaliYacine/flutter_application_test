import 'song.dart';
import 'dart:typed_data';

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

  int get songCount => songs.length;

  Duration get totalDuration {
    return songs.fold<Duration>(
      Duration.zero,
      (total, song) => total + (song.duration ?? Duration.zero),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'artist': artist,
      'coverArtPath': coverArtPath,
      'year': year,
      'songs': songs.map((s) => s.toJson()).toList(),
    };
  }

  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String,
      name: json['name'] as String,
      artist: json['artist'] as String,
      coverArtPath: json['coverArtPath'] as String?,
      year: json['year'] as int? ?? 2024,
      songs: (json['songs'] as List)
          .map((s) => Song.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}

