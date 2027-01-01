import 'package:flutter/foundation.dart';
import 'dart:math';
import 'package:get/get.dart';
import '../database/database_service.dart';
import '../subsonic/subsonic_service.dart';
import '../subsonic/subsonic_types.dart';

/// Neutral facade — routes requests to DatabaseService (local-first)
/// or SubsonicService (HTTP-only). Controllers depend only on MusicService.
class MusicService extends GetxService {
  late DatabaseService _db;
  late SubsonicService _remote;

  // Sync observables
  final RxBool isSyncing = false.obs;
  final RxInt syncedSongsCount = 0.obs;
  final RxInt syncedPlaylistsCount = 0.obs;
  final RxString lastSyncTime = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _db = Get.find<DatabaseService>();
    _remote = Get.find<SubsonicService>();
    _loadSyncMeta();
  }

  Future<void> _loadSyncMeta() async {
    syncedSongsCount.value = await _db.getSongCount();
    lastSyncTime.value = await _db.getSetting('last_sync_time') ?? '';
  }

  // ===== Delegated connection observables =====
  RxBool get isConnected => _remote.isConnected;
  RxString get errorMessage => _remote.errorMessage;

  // ===== SYNC =====

  Future<void> syncLibrary() async {
    if (isSyncing.value || !_remote.isReady) return;

    try {
      isSyncing.value = true;
      syncedSongsCount.value = 0;
      syncedPlaylistsCount.value = 0;

      await _db.clearAllData();

      // Songs — full sweep in batches
      int offset = 0;
      const int batchSize = 500;
      while (true) {
        final result = await _remote.search3('', SearchParams(
          songCount: batchSize,
          songOffset: offset,
          artistCount: 0,
          albumCount: 0,
        ));
        final songs = result.songs ?? [];
        if (songs.isEmpty) break;
        await _db.insertSongsBatch(songs);
        offset += songs.length;
        syncedSongsCount.value = offset;
        if (songs.length < batchSize) break;
      }

      // Playlists
      final playlists = await _remote.getPlaylists();
      for (final p in playlists) {
        final full = await _remote.getPlaylist(p.id);
        await _db.insertPlaylistWithSongs(full);
        syncedPlaylistsCount.value++;
      }

      final now = DateTime.now().toIso8601String();
      await _db.saveSetting('last_sync_time', now);
      lastSyncTime.value = now;
    } catch (e) {
      _remote.errorMessage.value = 'Sync failed: $e';
    } finally {
      isSyncing.value = false;
    }
  }

  // ===== SONGS — local first =====

  Future<List<Song>> getRandomSongs(int size) async {
    final local = await _db.getRandomSongs(size);
    if (local.isNotEmpty) return local;
    return _remote.isReady ? await _remote.getRandomSongs(size) : [];
  }

  Future<List<Song>> getRecentlyPlayedSongs(int limit) =>
      _db.getRecentlyPlayedSongs(limit);

  Future<List<Song>> getRecentlyAddedSongs(int limit) =>
      _db.getRecentlyAddedSongs(limit);

  /// Local song search; [fuzzy] adds a typo-tolerant scan when nothing matches.
  /// The fuzzy fallback is disabled for now (code kept in
  /// `DatabaseService.searchSongsFuzzy` and `utils/search_text.dart`).
  Future<List<Song>> searchSongs(String query, {bool fuzzy = true}) async {
    // final exact = await _db.searchSongs(query);
    // return exact.isNotEmpty || !fuzzy ? exact : _db.searchSongsFuzzy(query);
    return _db.searchSongs(query);
  }

  /// Remote fallback: called when local search returns nothing.
  /// Results are inserted into local DB so subsequent searches find them.
  Future<SearchResult> searchRemote(String query) async {
    final result = await _remote.search3(
      query,
      const SearchParams(songCount: 20, artistCount: 5, albumCount: 5),
    );
    if (result.songs != null) {
      await _db.insertSongsBatch(result.songs!);
    }
    return result;
  }

  Future<List<Album>> searchAlbums(String query) => _db.searchAlbums(query);

  Future<List<Artist>> searchArtists(String query) => _db.searchArtists(query);

  Future<List<Song>> getSongsByArtist(String artistId) =>
      _db.getSongsByArtist(artistId);

  Future<List<Album>> getAlbumsByArtist(String artistId) =>
      _db.getAlbumsByArtist(artistId);

  Future<List<Song>> getSongsByAlbum(String albumId) =>
      _db.getSongsByAlbum(albumId);

  Future<void> insertSong(Song song) => _db.insertSong(song);

  // ===== PLAYLISTS — local first, fallback + DB write after remote =====

  Future<List<Playlist>> getPlaylists({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final local = await _db.getAllPlaylists();
      if (local.isNotEmpty) return local;
    }
    final playlists = await _remote.getPlaylists();
    for (final p in playlists) {
      await _db.insertPlaylist(p);
    }
    return await _db.getAllPlaylists();
  }

  Future<Playlist?> getPlaylist(String id, {bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final local = await _db.getPlaylistById(id);
      if (local != null) {
        final songs = await _db.getPlaylistSongs(id);
        if (songs.isNotEmpty) {
          return Playlist(
            id: local.id,
            name: local.name,
            comment: local.comment,
            owner: local.owner,
            isPublic: local.isPublic,
            songCount: local.songCount,
            duration: local.duration,
            created: local.created,
            changed: local.changed,
            coverArt: local.coverArt,
            songs: songs,
          );
        }
      }
    }
    final playlist = await _remote.getPlaylist(id);
    await _db.insertPlaylistWithSongs(playlist);
    return playlist;
  }

  Future<bool> createPlaylist(String name) async {
    final playlist = await _remote.createPlaylist(name);
    await _db.insertPlaylist(playlist);
    return true;
  }

  Future<bool> updatePlaylist(String playlistId, String name) async {
    final ok = await _remote.updatePlaylist(playlistId, name: name);
    if (ok) {
      final updated = await _remote.getPlaylist(playlistId);
      await _db.insertPlaylistWithSongs(updated);
    }
    return ok;
  }

  Future<bool> addSongToPlaylist(String playlistId, String songId) async {
    final ok = await _remote.updatePlaylist(playlistId, songIdToAdd: songId);
    if (ok) {
      final updated = await _remote.getPlaylist(playlistId);
      await _db.insertPlaylistWithSongs(updated);
    }
    return ok;
  }

  Future<bool> removeSongFromPlaylist(String playlistId, int songIndex) async {
    final ok = await _remote.updatePlaylist(
      playlistId,
      songIndexToRemove: '$songIndex',
    );
    if (ok) {
      final updated = await _remote.getPlaylist(playlistId);
      await _db.insertPlaylistWithSongs(updated);
    }
    return ok;
  }

  Future<bool> deletePlaylist(String playlistId) async {
    final ok = await _remote.deletePlaylist(playlistId);
    if (ok) await _db.deletePlaylist(playlistId);
    return ok;
  }

  // ===== PLAYLIST GROUPS — local only =====

  Future<Map<String, String>> getPlaylistGroups() => _db.getPlaylistGroups();

  Future<void> setPlaylistGroup(String playlistId, String? group) =>
      _db.setPlaylistGroup(playlistId, group);

  Future<void> renamePlaylistGroup(String name, String newName) =>
      _db.renamePlaylistGroup(name, newName);

  Future<void> deletePlaylistGroup(String name) =>
      _db.deletePlaylistGroup(name);

  // ===== REMOTE ONLY =====

  Future<void> star(String songId) async {
    await _remote.star(songId);
    await _db.updateSongStarred(songId, DateTime.now());
  }

  Future<void> unstar(String songId) async {
    await _remote.unstar(songId);
    await _db.updateSongStarred(songId, null);
  }

  /// Fetches starred songs from server, syncs starred status to DB, returns local list.
  Future<List<Song>> getStarred() async {
    final remote = await _remote.getStarred2();
    await _db.replaceStarred(remote);
    return _db.getStarredSongs();
  }

  Future<List<Song>> getLocalStarred() => _db.getStarredSongs();

  Future<bool> isStarred(String songId) => _db.isSongStarred(songId);

  // ===== DIFFERENTIAL SYNC =====

  /// Silent background sync at app launch.
  /// Picks up newest albums and changed playlists since the last full sync.
  /// Safe to fire-and-forget — never throws, never sets isSyncing.
  Future<void> syncDiff() async {
    if (!_remote.isReady) return;

    final lastSyncStr = await _db.getSetting('last_sync_time');
    if (lastSyncStr == null || lastSyncStr.isEmpty) return;

    final since = DateTime.tryParse(lastSyncStr);
    if (since == null) return;

    try {
      await _syncNewestAlbumsSince(since);
      await _syncPlaylistsDiff();
      final now = DateTime.now().toIso8601String();
      await _db.saveSetting('last_sync_time', now);
      lastSyncTime.value = now;
      syncedSongsCount.value = await _db.getSongCount();
    } catch (e) {
      debugPrint('syncDiff error: $e');
    }
  }

  Future<List<Song>> _syncNewestAlbumsSince(DateTime since) async {
    int offset = 0;
    const batchSize = 50;
    final added = <Song>[];

    while (true) {
      final albums = await _remote.getAlbumList2(
        AlbumParams(type: AlbumListType.newest, size: batchSize, offset: offset),
      );
      if (albums.isEmpty) break;

      final toFetch = <Album>[];
      bool reachedOld = false;

      for (final album in albums) {
        if (album.created != null && album.created!.isBefore(since)) {
          reachedOld = true;
          break;
        }
        toFetch.add(album);
      }

      for (final album in toFetch) {
        try {
          final full = await _remote.getAlbum(album.id);
          if (full != null && full.songs.isNotEmpty) {
            await _db.insertSongsBatch(full.songs);
            added.addAll(full.songs);
          }
        } catch (_) {}
      }

      if (reachedOld || albums.length < batchSize) break;
      offset += batchSize;
    }

    return added;
  }

  Future<void> _syncPlaylistsDiff() async {
    final serverPlaylists = await _remote.getPlaylists();
    final localPlaylists = await _db.getAllPlaylists();
    final localMap = {for (final p in localPlaylists) p.id: p};

    for (final sp in serverPlaylists) {
      final lp = localMap[sp.id];
      final needsUpdate = lp == null ||
          (sp.changed != null &&
              (lp.changed == null || sp.changed!.isAfter(lp.changed!)));
      if (needsUpdate) {
        try {
          final full = await _remote.getPlaylist(sp.id);
          await _db.insertPlaylistWithSongs(full);
        } catch (_) {}
      }
    }
  }

  Future<List<Song>> syncNewDownload(DateTime since) async {
    if (!_remote.isReady) return [];
    return _syncNewestAlbumsSince(since);
  }

  Future<void> scrobble(String songId) async {
    _remote.scrobble(songId);
    await _db.insertPlayEvent(songId, 'played');
  }

  Future<void> recordSkip(String songId, {String? previousSongId}) =>
      _db.insertPlayEvent(songId, 'skipped', previousSongId: previousSongId);
  String getStreamUrl(String songId) => _remote.getStreamUrl(songId);
  String getCoverArtUrl(String coverId, int size) =>
      _remote.getCoverArtUrl(coverId, size);
  Future<List<Song>> getSimilarSongs(String artistId, int count) =>
      _remote.getSimilarSongs(artistId, count);

  // ===== MIX GENERATION =====

  static const String mixId = '_local_mix_main';
  final RxBool isGeneratingMix = false.obs;
  final _rng = Random();

  Future<void> generateMix() async {
    if (isGeneratingMix.value) return;
    isGeneratingMix.value = true;

    try {
      // Step 1 — scored songs from DB
      final raw = await _db.getScoredSongs();
      if (raw.isEmpty) return;

      // Calcul des scores en Dart (POWER() absent avant SQLite 3.35)
      final now = DateTime.now();
      final scored = raw.map((m) {
        final lastPlayedStr = m['last_played_at'] as String?;
        final playCount    = (m['play_count']    as num? ?? 0).toInt();
        final totalEvents  = (m['total_events']  as num? ?? 0).toInt();

        double daysSince = double.infinity;
        if (lastPlayedStr != null) {
          final lp = DateTime.tryParse(lastPlayedStr);
          if (lp != null) daysSince = now.difference(lp).inHours / 24.0;
        }

        final recency    = daysSince.isInfinite ? 0.1 : pow(0.5, daysSince / 30.0).toDouble();
        final appetence  = totalEvents == 0     ? 0.1 : playCount / totalEvents.toDouble();
        final rediscovery = (playCount >= 3 && daysSince > 60) ? 1.6 : 1.0;

        return {
          ...m,
          'recency_score':        recency,
          'appetence_score':      appetence,
          'rediscovery_multiplier': rediscovery,
          'score':     recency * appetence * rediscovery,
          'is_unknown':  recency == 0.1 && appetence == 0.1,
          'is_forgotten': rediscovery == 1.6,
        };
      }).toList();

      // Step 2 — dominant genre by sum of scores among played songs
      final genreWeight = <String, double>{};
      for (final s in scored) {
        if (s['is_unknown'] == true) continue;
        final genre = s['genre'] as String;
        genreWeight[genre] = (genreWeight[genre] ?? 0) + (s['score'] as double);
      }
      if (genreWeight.isEmpty) return;
      final dominantGenre = genreWeight.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;

      // Step 3 — candidates for dominant genre, split into buckets
      final genreSongs = scored
          .where((s) => s['genre'] == dominantGenre)
          .toList();

      final loved = genreSongs
          .where((s) => s['is_unknown'] == false && s['is_forgotten'] == false)
          .toList()
        ..sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

      final forgotten = genreSongs
          .where((s) => s['is_forgotten'] == true)
          .toList()
        ..sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

      final unknownBucket = genreSongs
          .where((s) => s['is_unknown'] == true)
          .toList();

      // Step 4 — getSimilarSongs expansion on top 4 loved songs
      final scoredIds = scored.map((s) => s['id'] as String).toSet();
      final unknownIds = unknownBucket.map((s) => s['id'] as String).toSet();

      for (final top in loved.take(4)) {
        final artistId = top['artist_id'] as String?;
        if (artistId == null || artistId.isEmpty) continue;
        try {
          final similar = await _remote.getSimilarSongs(artistId, 5);
          for (final s in similar) {
            if (!scoredIds.contains(s.id)) continue;
            if (unknownIds.contains(s.id)) continue;
            if (loved.any((l) => l['id'] == s.id)) continue;
            if (forgotten.any((f) => f['id'] == s.id)) continue;
            unknownBucket.add({
              'id': s.id,
              'title': s.title,
              'artist_id': s.artistId,
              'artist_name': s.artist ?? '',
              'album_id': s.albumId,
              'album_name': s.album ?? '',
              'genre': dominantGenre,
              'duration': s.duration,
              'cover_art': s.coverArt,
              'score': 0.1,
              'is_unknown': true,
              'is_forgotten': false,
            });
            unknownIds.add(s.id);
          }
        } catch (_) {}
      }

      // Step 5 — weighted draw: 15 loved + 6 forgotten + 4 unknown
      final picked = [
        ..._weightedDraw(loved, 15),
        ..._weightedDraw(forgotten, 6),
        ..._weightedDraw(unknownBucket, 4),
      ];

      // Step 6 — diversity constraints
      final playlist = _applyDiversity(picked);

      // Convert to Song objects
      final songs = playlist
          .map(
            (m) => Song(
              id: m['id'] as String,
              title: m['title'] as String,
              artistId: m['artist_id'] as String?,
              artist: m['artist_name'] as String?,
              albumId: m['album_id'] as String?,
              album: m['album_name'] as String?,
              genre: m['genre'] as String?,
              duration: (m['duration'] as int?) ?? 0,
              coverArt: m['cover_art'] as String?,
              isDir: false,
            ),
          )
          .toList();

      // Step 7 — persist
      await _db.createOrUpdateMix(
        mixId,
        'Mon Mix · $dominantGenre',
        songs,
      );
    } finally {
      isGeneratingMix.value = false;
    }
  }

  List<Map<String, dynamic>> _weightedDraw(
    List<Map<String, dynamic>> pool,
    int count,
  ) {
    if (pool.isEmpty) return [];
    final remaining = [...pool];
    final result = <Map<String, dynamic>>[];

    for (int i = 0; i < count && remaining.isNotEmpty; i++) {
      final totalWeight = remaining.fold(
        0.0,
        (sum, s) => sum + ((s['score'] as double).clamp(0.001, double.infinity)),
      );
      double threshold = _rng.nextDouble() * totalWeight;
      double cumulative = 0;
      int selected = remaining.length - 1;
      for (int j = 0; j < remaining.length; j++) {
        cumulative += (remaining[j]['score'] as double).clamp(0.001, double.infinity);
        if (cumulative >= threshold) {
          selected = j;
          break;
        }
      }
      result.add(remaining[selected]);
      remaining.removeAt(selected);
    }
    return result;
  }

  List<Map<String, dynamic>> _applyDiversity(List<Map<String, dynamic>> songs) {
    // Max 3 per artist
    final artistCount = <String, int>{};
    final filtered = <Map<String, dynamic>>[];
    for (final s in songs) {
      final aId = (s['artist_id'] as String?) ?? (s['artist_name'] as String?) ?? '';
      final count = (artistCount[aId] ?? 0) + 1;
      if (count <= 3) {
        artistCount[aId] = count;
        filtered.add(s);
      }
    }

    // No 2 consecutive same artist
    for (int i = 0; i < filtered.length - 1; i++) {
      if (filtered[i]['artist_id'] == filtered[i + 1]['artist_id']) {
        for (int j = i + 2; j < filtered.length; j++) {
          if (filtered[j]['artist_id'] != filtered[i]['artist_id']) {
            final tmp = filtered[i + 1];
            filtered[i + 1] = filtered[j];
            filtered[j] = tmp;
            break;
          }
        }
      }
    }

    // No 2 consecutive same album (best effort)
    for (int i = 0; i < filtered.length - 1; i++) {
      final aId = filtered[i]['album_id'];
      if (aId != null && aId == filtered[i + 1]['album_id']) {
        for (int j = i + 2; j < filtered.length; j++) {
          if (filtered[j]['album_id'] != aId) {
            final tmp = filtered[i + 1];
            filtered[i + 1] = filtered[j];
            filtered[j] = tmp;
            break;
          }
        }
      }
    }

    return filtered;
  }
}
