import 'package:get/get.dart';
import 'subsonic_client.dart';
import 'subsonic_types.dart';

/// Pure HTTP client — no database access.
/// All DB logic lives in MusicService.
class SubsonicService extends GetxService {
  SubSonicClient? _client;

  final RxBool isConnected = false.obs;
  final RxString serverVersion = ''.obs;
  final RxString errorMessage = ''.obs;

  DateTime? _lastUnreachableNotice;

  /// Tells the user the server is down, at most once every 30 seconds since
  /// several requests usually fail together.
  void _notifyUnreachable() {
    if (Get.overlayContext == null) return; // UI not ready yet
    final now = DateTime.now();
    final last = _lastUnreachableNotice;
    if (last != null && now.difference(last).inSeconds < 30) return;
    _lastUnreachableNotice = now;
    Get.snackbar(
      'Serveur indisponible',
      'Impossible de joindre Navidrome. Vérifie ta connexion.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 3),
    );
  }

  Future<SubsonicService> init({
    required String primaryServerUrl,
    required String username,
    required String password,
  }) async {
    try {
      _client = SubSonicClient(
        primaryServerUrl,
        username,
        password,
        onUnreachable: _notifyUnreachable,
      );
      await testConnection();
      return this;
    } catch (e) {
      errorMessage.value = 'Failed to initialize: $e';
      return this;
    }
  }

  Future<bool> testConnection() async {
    try {
      if (_client == null) {
        isConnected.value = false;
        errorMessage.value = 'Client not initialized';
        return false;
      }
      final response = await _client!.ping();
      if (response.status == 'ok') {
        isConnected.value = true;
        serverVersion.value = response.serverVersion;
        errorMessage.value = '';
        return true;
      } else {
        isConnected.value = false;
        errorMessage.value =
            response.error?['message']?.toString() ?? 'Unknown error';
        return false;
      }
    } catch (e) {
      isConnected.value = false;
      errorMessage.value = 'Connection error: $e';
      return false;
    }
  }

  bool get isReady => _client != null;

  Future<SearchResult> search3(String query, SearchParams params) async {
    _assertReady();
    return await _client!.search3(query, params);
  }

  Future<List<Song>> getRandomSongs(int size) async {
    _assertReady();
    return await _client!.getRandomSongs(size);
  }

  Future<List<Song>> getStarred2() async {
    _assertReady();
    return await _client!.getStarred2();
  }

  Future<void> star(String songId) async {
    _assertReady();
    await _client!.star(songId);
  }

  Future<void> unstar(String songId) async {
    _assertReady();
    await _client!.unstar(songId);
  }

  Future<Artist?> getArtist(String artistId) async {
    _assertReady();
    return await _client!.getArtist(artistId);
  }

  Future<Album?> getAlbum(String albumId) async {
    _assertReady();
    return await _client!.getAlbum(albumId);
  }

  Future<List<Album>> getAlbumList2(AlbumParams params) async {
    if (_client == null) return [];
    return await _client!.getAlbumList2(params);
  }

  Future<List<Song>> getSimilarSongs(String artistId, int count) async {
    _assertReady();
    return await _client!.getSimilarSongs(artistId, count);
  }

  Future<List<Playlist>> getPlaylists() async {
    _assertReady();
    return await _client!.getPlaylists();
  }

  Future<Playlist> getPlaylist(String playlistId) async {
    _assertReady();
    return await _client!.getPlaylist(playlistId);
  }

  Future<Playlist> createPlaylist(String name) async {
    _assertReady();
    return await _client!.createPlaylist(name);
  }

  Future<bool> updatePlaylist(String playlistId, {
    String name = '',
    String songIdToAdd = '',
    String songIndexToRemove = '',
  }) async {
    _assertReady();
    return await _client!.updatePlaylist(
      playlistId,
      name: name,
      songIdToAdd: songIdToAdd,
      songIndexToRemove: songIndexToRemove,
    );
  }

  Future<bool> deletePlaylist(String playlistId) async {
    _assertReady();
    return await _client!.deletePlaylist(playlistId);
  }

  void scrobble(String songId) {
    if (_client == null) return;
    _client!.scrobble(songId);
  }

  String getStreamUrl(String songId) {
    if (_client == null) return '';
    return _client!.getStreamUrl(songId).toString();
  }

  String getCoverArtUrl(String coverId, int size) {
    if (_client == null) return '';
    return _client!.getCoverArtUrl(coverId, size);
  }

  void _assertReady() {
    if (_client == null) throw Exception('SubsonicService not initialized');
  }
}
