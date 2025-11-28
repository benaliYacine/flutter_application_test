import 'dart:typed_data';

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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'assetPath': assetPath,
      'duration': duration?.inSeconds,
      'albumArtPath': albumArtPath,
    };
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String,
      assetPath: json['assetPath'] as String,
      duration: json['duration'] != null
          ? Duration(seconds: json['duration'] as int)
          : null,
      albumArtPath: json['albumArtPath'] as String?,
    );
  }

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? assetPath,
    Duration? duration,
    Uint8List? albumArtBytes,
    String? albumArtPath,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      assetPath: assetPath ?? this.assetPath,
      duration: duration ?? this.duration,
      albumArtBytes: albumArtBytes ?? this.albumArtBytes,
      albumArtPath: albumArtPath ?? this.albumArtPath,
    );
  }
}



