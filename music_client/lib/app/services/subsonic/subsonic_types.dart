/// A class representing a song.
class Song {
  final String id;
  final String? parent;
  final String title;
  final String? album;
  final String? artist;
  final bool isDir;
  final String? coverArt;
  final DateTime? created;
  final int duration;
  final int? bitRate;
  final int? size;
  final String? suffix;
  final String? contentType;
  final bool? isVideo;
  final String? path;
  final String? albumId;
  final String? artistId;
  final String? genre;
  final DateTime? played;
  final int? track;
  final int? disc;
  final int? year;
  final DateTime? starred;

  /// ReplayGain track gain in dB (OpenSubsonic `replayGain.trackGain`).
  final double? trackGain;

  Song({
    required this.id,
    this.parent,
    required this.title,
    this.album,
    this.artist,
    required this.isDir,
    this.coverArt,
    this.created,
    required this.duration,
    this.bitRate,
    this.size,
    this.suffix,
    this.contentType,
    this.isVideo,
    this.path,
    this.albumId,
    this.artistId,
    this.genre,
    this.played,
    this.track,
    this.disc,
    this.year,
    this.starred,
    this.trackGain,
  });

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id'] as String? ?? '',
      parent: json['parent'] as String?,
      title: _decodeString(json['title']) ?? '',
      album: _decodeString(json['album']),
      artist: _decodeString(json['artist']),
      isDir: json['isDir'] as bool? ?? false,
      coverArt: json['coverArt'] as String?,
      created: _parseDateTime(json['created']),
      duration: json['duration'] as int? ?? 0,
      bitRate: json['bitRate'] as int?,
      size: json['size'] as int?,
      suffix: json['suffix'] as String?,
      contentType: json['contentType'] as String?,
      isVideo: json['isVideo'] as bool?,
      path: _decodeString(json['path']),
      albumId: json['albumId'] as String?,
      artistId: json['artistId'] as String?,
      genre: json['genre'] as String?,
      played: _parseDateTime(json['played']),
      track: json['track'] as int?,
      disc: json['disc'] as int?,
      year: json['year'] as int?,
      starred: _parseDateTime(json['starred']),
      trackGain: (json['replayGain']?['trackGain'] as num?)?.toDouble(),
    );
  }

  static String? _decodeString(dynamic value) {
    if (value == null) return null;
    return value.toString();
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    try {
      return DateTime.parse(value.toString());
    } catch (e) {
      return null;
    }
  }
}

/// A class representing an album.
class Album {
  final String id;
  final String name;
  final String? coverArt;
  final int songCount;
  final DateTime? created;
  final int duration;
  final String? artist;
  final String? artistId;
  final List<Song> songs;
  final String? genre;
  final int? year;

  Album({
    required this.id,
    required this.name,
    this.coverArt,
    required this.songCount,
    this.created,
    required this.duration,
    this.artist,
    this.artistId,
    required this.songs,
    this.genre,
    this.year,
  });

  factory Album.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return Album(id: '', name: '', songCount: 0, duration: 0, songs: []);
    }

    final songsList =
        (json['song'] as List?)
            ?.map((songJson) => Song.fromJson(songJson))
            .toList() ??
        [];

    return Album(
      id: json['id'] as String? ?? '',
      name: Song._decodeString(json['name']) ?? '',
      coverArt: json['coverArt'] as String?,
      songCount: json['songCount'] as int? ?? 0,
      created: Song._parseDateTime(json['created']),
      duration: json['duration'] as int? ?? 0,
      artist: Song._decodeString(json['artist']),
      artistId: json['artistId'] as String?,
      songs: songsList,
      genre: json['genre'] as String?,
      year: json['year'] as int?,
    );
  }

  /// Create an Album from a Song (for API compatibility)
  factory Album.fromSong(Song song, int songCount) {
    return Album(
      id: song.id,
      name: song.album ?? '',
      coverArt: song.coverArt,
      songCount: songCount,
      created: song.created,
      duration: song.duration,
      artist: song.artist,
      artistId: song.artistId,
      songs: [],
      genre: song.genre,
      year: song.year,
    );
  }
}

/// A class representing an artist.
class Artist {
  final String id;
  final String name;
  final int albumCount;
  final String? coverArt;
  final String? artistImageUrl;
  final List<Album> albums;

  Artist({
    required this.id,
    required this.name,
    required this.albumCount,
    this.coverArt,
    this.artistImageUrl,
    required this.albums,
  });

  factory Artist.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return Artist(id: '', name: '', albumCount: 0, albums: []);
    }

    final albumsList =
        (json['album'] as List?)
            ?.map((albumJson) => Album.fromJson(albumJson))
            .toList() ??
        [];

    return Artist(
      id: json['id'] as String? ?? '',
      name: Song._decodeString(json['name']) ?? '',
      albumCount: json['albumCount'] as int? ?? 0,
      coverArt: json['coverArt'] as String?,
      artistImageUrl: json['artistImageUrl'] as String?,
      albums: albumsList,
    );
  }
}

/// A class representing a playlist.
class Playlist {
  final String id;
  String name;
  final String? comment;
  final String? owner;
  final bool isPublic;
  int songCount;
  final int duration;
  final DateTime? created;
  final DateTime? changed;
  final String? coverArt;
  final List<Song> songs;

  Playlist({
    required this.id,
    required this.name,
    this.comment,
    this.owner,
    required this.isPublic,
    required this.songCount,
    required this.duration,
    this.created,
    this.changed,
    this.coverArt,
    required this.songs,
  });

  factory Playlist.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return Playlist(
        id: '',
        name: '',
        isPublic: false,
        songCount: 0,
        duration: 0,
        songs: [],
      );
    }

    final songsList =
        (json['entry'] as List?)
            ?.map((songJson) => Song.fromJson(songJson))
            .toList() ??
        [];

    return Playlist(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      comment: json['comment'] as String?,
      owner: json['owner'] as String?,
      isPublic: json['public'] as bool? ?? false,
      songCount: json['songCount'] as int? ?? 0,
      duration: json['duration'] as int? ?? 0,
      created: Song._parseDateTime(json['created']),
      changed: Song._parseDateTime(json['changed']),
      coverArt: json['coverArt'] as String?,
      songs: songsList,
    );
  }
}

/// A class representing a genre.
class Genre {
  final String value;
  final int songCount;
  final int albumCount;
  final int? duration;
  final String? coverArt;

  Genre({
    required this.value,
    required this.songCount,
    required this.albumCount,
    this.duration,
    this.coverArt,
  });

  factory Genre.fromJson(Map<String, dynamic> json) {
    return Genre(
      value: json['value'] as String? ?? '',
      songCount: json['songCount'] as int? ?? 0,
      albumCount: json['albumCount'] as int? ?? 0,
      duration: json['duration'] as int?,
      coverArt: json['coverArt'] as String?,
    );
  }
}

/// Album list types for sorting
enum AlbumListType {
  random,
  newest,
  frequent,
  recent,
  starred,
  alphabeticalByName,
  alphabeticalByArtist;

  @override
  String toString() => name;
}

/// Album search parameters
class AlbumParams {
  AlbumListType type;
  int size;
  int offset;
  String? fromYear;
  String? toYear;
  String? genre;

  AlbumParams({
    this.type = AlbumListType.alphabeticalByName,
    this.size = 10,
    this.offset = 0,
    this.fromYear,
    this.toYear,
    this.genre,
  }) {
    // Validate parameters
    size = size.clamp(0, 500);
    offset = offset.clamp(0, size);
  }

  @override
  String toString() {
    final params = <String>[];
    params.add('type=$type');
    params.add('size=$size');
    params.add('offset=$offset');

    if (fromYear?.isNotEmpty == true) params.add('fromYear=$fromYear');
    if (toYear?.isNotEmpty == true) params.add('toYear=$toYear');
    if (genre?.isNotEmpty == true) params.add('genre=$genre');

    return params.join('&');
  }
}

/// Search parameters
class SearchParams {
  final int artistCount;
  final int artistOffset;
  final int albumCount;
  final int albumOffset;
  final int songCount;
  final int songOffset;

  const SearchParams({
    this.artistCount = 20,
    this.artistOffset = 0,
    this.albumCount = 20,
    this.albumOffset = 0,
    this.songCount = 20,
    this.songOffset = 0,
  });

  @override
  String toString() {
    return 'artistCount=$artistCount&artistOffset=$artistOffset'
        '&albumCount=$albumCount&albumOffset=$albumOffset'
        '&songCount=$songCount&songOffset=$songOffset';
  }
}

/// Search result container
class SearchResult {
  final List<Artist>? artists;
  final List<Album>? albums;
  final List<Song>? songs;

  const SearchResult({this.artists, this.albums, this.songs});

  factory SearchResult.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SearchResult();

    return SearchResult(
      artists:
          (json['artist'] as List?)
              ?.map((artistJson) => Artist.fromJson(artistJson))
              .toList(),
      albums:
          (json['album'] as List?)
              ?.map((albumJson) => Album.fromJson(albumJson))
              .toList(),
      songs:
          (json['song'] as List?)
              ?.map((songJson) => Song.fromJson(songJson))
              .toList(),
    );
  }
}

/// License information
class License {
  final bool? valid;
  final String? email;
  final DateTime? licenseExpires;

  const License({this.valid, this.email, this.licenseExpires});

  factory License.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const License();

    return License(
      valid: json['valid'] as bool?,
      email: json['email'] as String?,
      licenseExpires: Song._parseDateTime(json['licenseExpires']),
    );
  }
}
