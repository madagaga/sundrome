import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:get/get.dart';
import '../../utils/search_text.dart';
import '../subsonic/subsonic_types.dart';

class DatabaseService extends GetxService {
  late Database _db;

  Future<DatabaseService> init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'music_client.db');

    _db = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE songs (
            id TEXT PRIMARY KEY,
            parent_id TEXT,
            title TEXT NOT NULL,
            album_id TEXT,
            album_name TEXT,
            artist_id TEXT,
            artist_name TEXT,
            is_dir INTEGER,
            cover_art TEXT,
            created TEXT,
            duration INTEGER,
            bit_rate INTEGER,
            size INTEGER,
            suffix TEXT,
            content_type TEXT,
            path TEXT,
            genre TEXT,
            starred TEXT,
            track INTEGER,
            disc INTEGER,
            year INTEGER,
            search_key TEXT,
            track_gain REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlists (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            comment TEXT,
            owner TEXT,
            is_public INTEGER,
            song_count INTEGER,
            duration INTEGER,
            created TEXT,
            changed TEXT,
            cover_art TEXT,
            local INTEGER
          )
        ''');

        await db.execute('''
          CREATE TABLE playlist_entries (
            playlist_id TEXT,
            song_id TEXT,
            sort_order INTEGER,
            PRIMARY KEY (playlist_id, song_id, sort_order),
            FOREIGN KEY(playlist_id) REFERENCES playlists(id),
            FOREIGN KEY(song_id) REFERENCES songs(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE play_events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            song_id TEXT NOT NULL,
            event TEXT NOT NULL CHECK(event IN ('played', 'skipped')),
            created_at TEXT NOT NULL,
            previous_song_id TEXT,
            FOREIGN KEY(song_id) REFERENCES songs(id)
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_play_events_song_id ON play_events(song_id)',
        );
        await db.execute(
          'CREATE INDEX idx_play_events_created_at ON play_events(created_at)',
        );
        await db.execute(
          'CREATE INDEX idx_play_events_song_created ON play_events(song_id, created_at)',
        );
        await _createSongIndexes(db);
        await _createPlaylistGroups(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createSongIndexes(db);
        if (oldVersion < 3) await _createPlaylistGroups(db);
      },
    );
    return this;
  }

  Future<void> _createSongIndexes(Database db) async {
    await db.execute('CREATE INDEX idx_songs_artist_id ON songs(artist_id)');
    await db.execute('CREATE INDEX idx_songs_album_id ON songs(album_id)');
    await db.execute('CREATE INDEX idx_songs_created ON songs(created)');
  }

  /// Local-only grouping: one group at most per playlist, and a group exists
  /// as long as a playlist refers to it.
  Future<void> _createPlaylistGroups(Database db) => db.execute('''
    CREATE TABLE playlist_groups (
      playlist_id TEXT PRIMARY KEY,
      name TEXT NOT NULL
    )
  ''');

  // ===== SETTINGS =====
  Future<void> saveSetting(String key, String value) async {
    await _db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSetting(String key) async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isEmpty) return null;
    return maps.first['value'] as String;
  }

  // ===== SONGS =====
  Map<String, Object?> _songRow(Song song, String now) => {
        'id': song.id,
        'parent_id': song.parent,
        'title': song.title,
        'album_id': song.albumId,
        'album_name': song.album,
        'artist_id': song.artistId,
        'artist_name': song.artist,
        'is_dir': song.isDir ? 1 : 0,
        'cover_art': song.coverArt,
        'created': song.created?.toIso8601String() ?? now,
        'duration': song.duration,
        'bit_rate': song.bitRate,
        'size': song.size,
        'suffix': song.suffix,
        'content_type': song.contentType,
        'path': song.path,
        'genre': song.genre,
        'starred': song.starred?.toIso8601String(),
        'track': song.track,
        'disc': song.disc,
        'year': song.year,
        'search_key': normalizeSearch(
            '${song.artist ?? ''} ${song.title} ${song.album ?? ''}'),
        'track_gain': song.trackGain,
      };

  Future<void> insertSong(Song song) async {
    await _db.insert(
      'songs',
      _songRow(song, DateTime.now().toIso8601String()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertSongsBatch(List<Song> songs) async {
    final now = DateTime.now().toIso8601String();
    final batch = _db.batch();
    for (final song in songs) {
      batch.insert('songs', _songRow(song, now),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateSongStarred(String songId, DateTime? starred) async {
    await _db.update(
      'songs',
      {'starred': starred?.toIso8601String()},
      where: 'id = ?',
      whereArgs: [songId],
    );
  }

  /// Makes [songs] the only starred ones, in a single transaction.
  Future<void> replaceStarred(List<Song> songs) async {
    final now = DateTime.now();
    final batch = _db.batch();
    batch.update('songs', {'starred': null}, where: 'starred IS NOT NULL');
    for (final song in songs) {
      batch.update(
        'songs',
        {'starred': (song.starred ?? now).toIso8601String()},
        where: 'id = ?',
        whereArgs: [song.id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<bool> isSongStarred(String songId) async {
    final rows = await _db.query(
      'songs',
      columns: ['id'],
      where: 'id = ? AND starred IS NOT NULL',
      whereArgs: [songId],
    );
    return rows.isNotEmpty;
  }

  Future<List<Song>> getStarredSongs() async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      where: 'starred IS NOT NULL',
      orderBy: 'starred DESC',
    );
    return _mapsToSongs(maps);
  }

  Future<int> getSongCount() async {
    final result = await _db.rawQuery('SELECT COUNT(*) FROM songs');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Song>> getAllSongs() async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      orderBy: 'title',
    );
    return _mapsToSongs(maps);
  }

  Future<List<Song>> searchSongs(String query) async {
    final q = normalizeSearch(query.trim());
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      where: 'search_key LIKE ?',
      whereArgs: ['%$q%'],
      limit: 50,
    );
    return _mapsToSongs(maps);
  }

  /// Typo-tolerant fallback for [searchSongs]. Only the search keys are
  /// scanned; full rows are loaded for the (at most 50) matches.
  Future<List<Song>> searchSongsFuzzy(String query) async {
    final words =
        normalizeSearch(query).split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return [];
    final keys = await _db.query('songs', columns: ['id', 'search_key']);
    final ids = <String>[];
    for (final row in keys) {
      if (fuzzyMatches(words, row['search_key'] as String? ?? '')) {
        ids.add(row['id'] as String);
        if (ids.length == 50) break;
      }
    }
    if (ids.isEmpty) return [];
    final maps = await _db.query(
      'songs',
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
    return _mapsToSongs(maps);
  }

  Future<List<Album>> searchAlbums(String query) async {
    final q = '%${query.toLowerCase()}%';
    final List<Map<String, dynamic>> maps = await _db.rawQuery(
      '''
      SELECT album_id AS id, album_name AS name, artist_id, artist_name, cover_art,
             COUNT(*) AS song_count, SUM(duration) AS duration
      FROM songs
      WHERE LOWER(album_name) LIKE ? OR LOWER(artist_name) LIKE ?
      GROUP BY COALESCE(album_id, album_name)
      ORDER BY album_name
      LIMIT 30
      ''',
      [q, q],
    );
    return maps
        .map(
          (m) => Album(
            id: m['id'] as String? ?? '',
            name: m['name'] as String? ?? '',
            artistId: m['artist_id'] as String?,
            artist: m['artist_name'] as String?,
            coverArt: m['cover_art'] as String?,
            songCount: (m['song_count'] as int?) ?? 0,
            duration: (m['duration'] as int?) ?? 0,
            songs: [],
          ),
        )
        .toList();
  }

  Future<List<Artist>> searchArtists(String query) async {
    final q = '%${query.toLowerCase()}%';
    final List<Map<String, dynamic>> maps = await _db.rawQuery(
      '''
      SELECT artist_id AS id, artist_name AS name, cover_art
      FROM songs
      WHERE LOWER(artist_name) LIKE ?
      GROUP BY COALESCE(artist_id, artist_name)
      ORDER BY artist_name
      LIMIT 20
      ''',
      [q],
    );
    return maps
        .map(
          (m) => Artist(
            id: m['id'] as String? ?? '',
            name: m['name'] as String? ?? '',
            coverArt: m['cover_art'] as String?,
            albumCount: 0,
            albums: [],
          ),
        )
        .toList();
  }

  Future<List<Album>> getAlbumsByArtist(String artistId) async {
    final List<Map<String, dynamic>> maps = await _db.rawQuery(
      '''
      SELECT album_id AS id, album_name AS name, artist_id, artist_name, cover_art,
             COUNT(*) AS song_count, SUM(duration) AS duration, MIN(year) AS year
      FROM songs
      WHERE artist_id = ?
      GROUP BY COALESCE(album_id, album_name)
      ORDER BY year ASC, album_name ASC
      ''',
      [artistId],
    );
    return maps
        .map(
          (m) => Album(
            id: m['id'] as String? ?? '',
            name: m['name'] as String? ?? '',
            artistId: m['artist_id'] as String?,
            artist: m['artist_name'] as String?,
            coverArt: m['cover_art'] as String?,
            songCount: (m['song_count'] as int?) ?? 0,
            duration: (m['duration'] as int?) ?? 0,
            year: m['year'] as int?,
            songs: [],
          ),
        )
        .toList();
  }

  Future<List<Song>> getSongsByArtist(String artistId) async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      where: 'artist_id = ?',
      whereArgs: [artistId],
      orderBy: 'album_name, disc, track',
    );
    return _mapsToSongs(maps);
  }

  Future<List<Song>> getSongsByAlbum(String albumId) async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      where: 'album_id = ?',
      whereArgs: [albumId],
      orderBy: 'disc, track',
    );
    return _mapsToSongs(maps);
  }

  List<Song> _mapsToSongs(List<Map<String, dynamic>> maps) {
    return List.generate(maps.length, (i) {
      return Song(
        id: maps[i]['id'],
        parent: maps[i]['parent_id'],
        title: maps[i]['title'],
        albumId: maps[i]['album_id'],
        album: maps[i]['album_name'],
        artistId: maps[i]['artist_id'],
        artist: maps[i]['artist_name'],
        isDir: maps[i]['is_dir'] == 1,
        coverArt: maps[i]['cover_art'],
        created:
            maps[i]['created'] != null
                ? DateTime.parse(maps[i]['created'])
                : null,
        duration: maps[i]['duration'],
        bitRate: maps[i]['bit_rate'],
        size: maps[i]['size'],
        suffix: maps[i]['suffix'],
        contentType: maps[i]['content_type'],
        path: maps[i]['path'],
        genre: maps[i]['genre'],
        played:
            maps[i]['played'] != null
                ? DateTime.parse(maps[i]['played'])
                : null,
        starred:
            maps[i]['starred'] != null
                ? DateTime.parse(maps[i]['starred'])
                : null,
        track: maps[i]['track'],
        disc: maps[i]['disc'],
        year: maps[i]['year'],
        trackGain: maps[i]['track_gain'] as double?,
      );
    });
  }

  // ===== PLAYLISTS =====
  Future<void> insertPlaylist(
    Playlist playlist, [
    DatabaseExecutor? executor,
  ]) async {
    final exec = executor ?? _db;
    await exec.insert('playlists', {
      'id': playlist.id,
      'name': playlist.name,
      'comment': playlist.comment,
      'owner': playlist.owner,
      'is_public': playlist.isPublic ? 1 : 0,
      'song_count': playlist.songCount,
      'duration': playlist.duration,
      'created': playlist.created?.toIso8601String(),
      'changed': playlist.changed?.toIso8601String(),
      'cover_art': playlist.coverArt,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertPlaylistWithSongs(Playlist playlist) async {
    await _db.transaction((txn) async {
      await insertPlaylist(playlist, txn);

      await txn.delete(
        'playlist_entries',
        where: 'playlist_id = ?',
        whereArgs: [playlist.id],
      );

      final now = DateTime.now().toIso8601String();
      final batch = txn.batch();
      for (int i = 0; i < playlist.songs.length; i++) {
        final song = playlist.songs[i];
        batch.insert('songs', _songRow(song, now),
            conflictAlgorithm: ConflictAlgorithm.replace);
        batch.insert('playlist_entries', {
          'playlist_id': playlist.id,
          'song_id': song.id,
          'sort_order': i,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<Playlist?> getPlaylistById(String id) async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    final map = maps.first;
    return Playlist(
      id: map['id'],
      name: map['name'],
      comment: map['comment'],
      owner: map['owner'],
      isPublic: map['is_public'] == 1,
      songCount: map['song_count'],
      duration: map['duration'],
      created: map['created'] != null ? DateTime.parse(map['created']) : null,
      changed: map['changed'] != null ? DateTime.parse(map['changed']) : null,
      coverArt: map['cover_art'],
      songs: [],
    );
  }

  Future<List<Playlist>> getAllPlaylists() async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'playlists',
      orderBy: 'local DESC,name',
    );
    return List.generate(maps.length, (i) {
      return Playlist(
        id: maps[i]['id'],
        name: maps[i]['name'],
        comment: maps[i]['comment'],
        owner: maps[i]['owner'],
        isPublic: maps[i]['is_public'] == 1,
        songCount: maps[i]['song_count'],
        duration: maps[i]['duration'],
        created:
            maps[i]['created'] != null
                ? DateTime.parse(maps[i]['created'])
                : null,
        changed:
            maps[i]['changed'] != null
                ? DateTime.parse(maps[i]['changed'])
                : null,
        coverArt: maps[i]['cover_art'],
        songs: [],
      );
    });
  }

  Future<List<Song>> getPlaylistSongs(String playlistId) async {
    final List<Map<String, dynamic>> maps = await _db.rawQuery(
      '''
      SELECT songs.* FROM songs
      INNER JOIN playlist_entries ON songs.id = playlist_entries.song_id
      WHERE playlist_entries.playlist_id = ?
      ORDER BY playlist_entries.sort_order ASC
      ''',
      [playlistId],
    );
    return _mapsToSongs(maps);
  }

  Future<void> insertPlayEvent(
    String songId,
    String event, {
    String? previousSongId,
  }) async {
    await _db.insert('play_events', {
      'song_id': songId,
      'event': event,
      'created_at': DateTime.now().toIso8601String(),
      'previous_song_id': previousSongId,
    });
  }

  Future<List<Song>> getRecentlyPlayedSongs(int limit) async {
    final List<Map<String, dynamic>> maps = await _db.rawQuery(
      '''
      SELECT DISTINCT songs.* FROM songs
      INNER JOIN play_events ON songs.id = play_events.song_id
      WHERE play_events.event = 'played'
      ORDER BY play_events.created_at DESC
      LIMIT ?
      ''',
      [limit],
    );
    return _mapsToSongs(maps);
  }

  Future<List<Song>> getRecentlyAddedSongs(int limit) async {
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      orderBy: 'created DESC',
      limit: limit,
    );
    return _mapsToSongs(maps);
  }

  Future<List<Song>> getRandomSongs(int limit) async {
    // Shuffle the ids only, then load the full rows of the drawn songs.
    final List<Map<String, dynamic>> maps = await _db.query(
      'songs',
      where: 'id IN (SELECT id FROM songs ORDER BY RANDOM() LIMIT ?)',
      whereArgs: [limit],
    );
    return _mapsToSongs(maps);
  }

  Future<void> deletePlaylist(String id) async {
    await _db.transaction((txn) async {
      await txn.delete(
        'playlist_entries',
        where: 'playlist_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'playlist_groups',
        where: 'playlist_id = ?',
        whereArgs: [id],
      );
      await txn.delete('playlists', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ===== PLAYLIST GROUPS =====

  /// Group name by playlist id.
  Future<Map<String, String>> getPlaylistGroups() async {
    final rows = await _db.query('playlist_groups');
    return {
      for (final r in rows) r['playlist_id'] as String: r['name'] as String,
    };
  }

  /// Moves a playlist to [group], or out of its group when null.
  Future<void> setPlaylistGroup(String playlistId, String? group) async {
    if (group == null) {
      await _db.delete(
        'playlist_groups',
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
      );
    } else {
      await _db.insert('playlist_groups', {
        'playlist_id': playlistId,
        'name': group,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> renamePlaylistGroup(String name, String newName) => _db.update(
        'playlist_groups',
        {'name': newName},
        where: 'name = ?',
        whereArgs: [name],
      );

  Future<void> deletePlaylistGroup(String name) =>
      _db.delete('playlist_groups', where: 'name = ?', whereArgs: [name]);

  // ===== MIX GENERATION =====

  // Données brutes — scores calculés en Dart (POWER absent avant SQLite 3.35/Android 12)
  Future<List<Map<String, dynamic>>> getScoredSongs() {
    return _db.rawQuery('''
      SELECT
        s.id,
        s.title,
        s.artist_id,
        s.artist_name,
        s.album_id,
        s.album_name,
        s.genre,
        s.duration,
        s.year,
        s.starred,
        s.cover_art,
        MAX(CASE WHEN pe.event = 'played' THEN pe.created_at END) AS last_played_at,
        COUNT(CASE WHEN pe.event = 'played' THEN 1 END)            AS play_count,
        COUNT(pe.id)                                               AS total_events

      FROM songs s
      LEFT JOIN play_events pe
        ON pe.song_id = s.id
        AND pe.created_at >= date('now', '-90 days')

      WHERE s.is_dir = 0
        AND s.genre IS NOT NULL

      GROUP BY s.id
    ''');
  }

  Future<void> createOrUpdateMix(
    String id,
    String name,
    List<Song> songs,
  ) async {
    final now = DateTime.now().toIso8601String();
    await _db.transaction((txn) async {
      await txn.insert('playlists', {
        'id': id,
        'name': name,
        'local': 1,
        'is_public': 0,
        'song_count': songs.length,
        'duration': songs.fold<int>(0, (sum, s) => sum + s.duration),
        'created': now,
        'changed': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.delete(
        'playlist_entries',
        where: 'playlist_id = ?',
        whereArgs: [id],
      );

      final batch = txn.batch();
      for (int i = 0; i < songs.length; i++) {
        batch.insert('playlist_entries', {
          'playlist_id': id,
          'song_id': songs[i].id,
          'sort_order': i,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Clears what a full sync rebuilds; play events and playlist groups only
  /// exist locally and are kept.
  Future<void> clearAllData() async {
    await _db.transaction((txn) async {
      await txn.delete('playlist_entries');
      await txn.delete('playlists');
      await txn.delete('songs');
    });
  }
}
