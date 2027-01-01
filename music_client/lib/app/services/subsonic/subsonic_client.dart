import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'subsonic_types.dart';
import 'internal_types.dart';

/// Custom exception for Subsonic/Navidrome API errors
class SubsonicException implements Exception {
  final dynamic code;
  final String message;

  SubsonicException({required this.code, required this.message});

  @override
  String toString() => 'Subsonic Error ($code): $message';
}

/// SubSonicClient
///
/// A client for interacting with a Subsonic server.
class SubSonicClient {
  static const _isolateThreshold = 50 * 1024;

  static Map<String, dynamic> _decodeJson(String body) =>
      json.decode(body) as Map<String, dynamic>;

  /// The HTTP client for making requests.
  /// The connection timeout makes an unreachable server fail fast (the OS
  /// default can be minutes) without limiting slow but working responses.
  final http.Client _httpClient = IOClient(
    HttpClient()..connectionTimeout = const Duration(seconds: 10),
  );

  /// Called when the server cannot be reached or answers with a 5xx error.
  final void Function()? onUnreachable;

  /// The URL of the Subsonic server.
  late String _url;

  /// The username for the Subsonic server.
  final String _username;

  /// The auth token for the Subsonic server.
  late String _token;

  /// The salt for the Subsonic server.
  late String _salt;

  /// The client name.
  final String _clientName = "MusicClient";

  /// The client version. (Navidrome works best with 1.16.1 compat)
  final String _clientVersion = "1.16.1";

  SubSonicClient(
    this._url,
    this._username,
    String password, {
    this.onUnreachable,
  }) {
    _generateAuth(password);
  }

  void _generateAuth(String password) {
    _salt = DateTime.now().millisecondsSinceEpoch.toString();
    _token = md5.convert(utf8.encode(password + _salt)).toString();
  }

  void setUrl(String newUrl) {
    _url = newUrl;
  }

  /// Internal method to build the URI with all standard Subsonic parameters
  Uri _buildUri(String endpoint, [Map<String, String>? additionalParams]) {
    final baseUri = Uri.parse(_url);
    
    // Combine standard params with additional ones
    final queryParameters = {
      'u': _username,
      't': _token,
      's': _salt,
      'v': _clientVersion,
      'c': _clientName,
      'f': 'json',
      if (additionalParams != null) ...additionalParams,
    };

    // Construct the path properly
    String path = baseUri.path;
    if (path.endsWith('/')) {
      path = '${path}rest/$endpoint.view';
    } else {
      path = '$path/rest/$endpoint.view';
    }

    return baseUri.replace(
      path: path,
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, dynamic>> _makeApiRequest(
    String endpoint, [
    Map<String, String>? queryParams,
  ]) async {
    final uri = _buildUri(endpoint, queryParams);

    if (kDebugMode) {
      debugPrint('Loading Subsonic URL: ${uri.toString()}');
    }

    try {
      final http.Response response;
      try {
        response = await _httpClient.get(uri);
      } catch (_) {
        _reportUnreachable(endpoint);
        rethrow;
      }
      if (response.statusCode >= 500) _reportUnreachable(endpoint);
      
      if (response.statusCode == 200) {
        // Spawning an isolate costs more than decoding a small response.
        final body = response.body;
        final jsonResponse = body.length > _isolateThreshold
            ? await compute(_decodeJson, body)
            : _decodeJson(body);
        
        final subsonicResponse = jsonResponse['subsonic-response'];
        
        if (subsonicResponse == null) {
          throw Exception('Invalid Subsonic response format');
        }

        if (subsonicResponse['status'] == 'ok') {
          return subsonicResponse;
        } else {
          final error = subsonicResponse['error'];
          throw SubsonicException(
            code: error['code'],
            message: error['message'] ?? 'Unknown Subsonic error',
          );
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is SubsonicException) rethrow;
      throw Exception('Request failed: $e');
    }
  }

  /// Pings are skipped: the Settings screen already shows their result.
  void _reportUnreachable(String endpoint) {
    if (endpoint != 'ping') onUnreachable?.call();
  }

  String getCoverArtUrl(String coverId, int size) {
    return _buildUri('getCoverArt', {
      'id': coverId,
      'size': size.toString(),
    }).toString();
  }

  /// Ping the server
  Future<SubSonicResponse> ping() async {
    return SubSonicResponse.fromJson(await _makeApiRequest('ping'));
  }

  /// Get license
  Future<License> getLicense() async {
    var res = SubSonicResponse.fromJson(await _makeApiRequest('getLicence'));
    return res.license ?? const License();
  }

  /// Get music folders
  Future<SubSonicResponse> getMusicFolders() async {
    return SubSonicResponse.fromJson(await _makeApiRequest('getMusicFolders'));
  }

  /// Get indexes
  Future<SubSonicResponse> getIndexes() async {
    return SubSonicResponse.fromJson(await _makeApiRequest('getIndexes'));
  }

  /// Get music directory
  Future<SubSonicResponse> getMusicDirectory(int id) async {
    return SubSonicResponse.fromJson(
      await _makeApiRequest('getMusicDirectory', {'id': id.toString()}),
    );
  }

  /// Get artists
  Future<List<Artist>> getArtists() async {
    var res = SubSonicResponse.fromJson(await _makeApiRequest('getArtists'));
    if (res.artists == null || res.artists?.index == null) {
      return [];
    }
    return res.artists!.index!.artists ?? [];
  }

  /// Get artist
  Future<Artist> getArtist(String artistId) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getArtist', {'id': artistId}),
    );
    return res.artist ??
        Artist(
          id: '',
          name: '',
          albumCount: 0,
          albums: [],
        );
  }

  /// Get album
  Future<Album> getAlbum(String albumId) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getAlbum', {'id': albumId}),
    );
    return res.album!;
  }

  /// Get starred songs (favorites)
  Future<List<Song>> getStarred2() async {
    var res = SubSonicResponse.fromJson(await _makeApiRequest('getStarred2'));
    return res.starredSongs ?? [];
  }

  /// Star a song
  Future<void> star(String songId) async {
    await _makeApiRequest('star', {'id': songId});
  }

  /// Unstar a song
  Future<void> unstar(String songId) async {
    await _makeApiRequest('unstar', {'id': songId});
  }

  /// Get album list
  Future<List<Album>> getAlbumList2(AlbumParams params) async {
    // Convert params to Map
    final Map<String, String> queryMap = {
      'type': params.type.toString(),
      'size': params.size.toString(),
      'offset': params.offset.toString(),
    };
    if (params.genre != null) queryMap['genre'] = params.genre!;
    if (params.fromYear != null) queryMap['fromYear'] = params.fromYear!;
    if (params.toYear != null) queryMap['toYear'] = params.toYear!;

    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getAlbumList2', queryMap),
    );
    return res.albumList ?? [];
  }

  /// Get Genres
  Future<List<Genre>> getGenres() async {
    var res = SubSonicResponse.fromJson(await _makeApiRequest('getGenres'));
    return res.genres ?? [];
  }

  /// Get stream URL
  Uri getStreamUrl(String id) {
    return _buildUri('stream', {
      'id': id,
      'maxBitRate': '192', // Could be made dynamic later
    });
  }

  /// Search 3
  Future<SearchResult> search3(String query, SearchParams params) async {
    final queryMap = {
      'query': query,
      'artistCount': params.artistCount.toString(),
      'artistOffset': params.artistOffset.toString(),
      'albumCount': params.albumCount.toString(),
      'albumOffset': params.albumOffset.toString(),
      'songCount': params.songCount.toString(),
      'songOffset': params.songOffset.toString(),
    };
    
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('search3', queryMap),
    );
    return res.searchResult ?? const SearchResult();
  }

  /// Get playlists
  Future<List<Playlist>> getPlaylists() async {
    var res = SubSonicResponse.fromJson(await _makeApiRequest('getPlaylists'));
    return res.playlists ?? [];
  }

  /// Get similar songs
  Future<List<Song>> getSimilarSongs(String artistId, int count) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getSimilarSongs2', {
        'id': artistId,
        'count': count.toString(),
      }),
    );
    return res.similarSongs ?? [];
  }

  /// Get playlist
  Future<Playlist> getPlaylist(String playlistId) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getPlaylist', {'id': playlistId}),
    );
    return res.playlist!;
  }

  /// Scrobble song
  void scrobble(String songId) {
    _makeApiRequest('scrobble', {
      'id': songId,
      'submission': 'true',
    });
  }

  /// Create playlist
  Future<Playlist> createPlaylist(String name) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('createPlaylist', {'name': name}),
    );
    return res.playlist!;
  }

  /// Update playlist
  Future<bool> updatePlaylist(
    String playlistId, {
    String name = "",
    String songIdToAdd = "",
    String songIndexToRemove = "",
  }) async {
    final Map<String, String> params = {'playlistId': playlistId};
    
    if (name.isNotEmpty) params['name'] = name;
    if (songIdToAdd.isNotEmpty) params['songIdToAdd'] = songIdToAdd;
    if (songIndexToRemove.isNotEmpty) params['songIndexToRemove'] = songIndexToRemove;

    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('updatePlaylist', params),
    );
    return res.status == 'ok';
  }

  /// Delete playlist
  Future<bool> deletePlaylist(String playlistId) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('deletePlaylist', {'id': playlistId}),
    );
    return res.status == 'ok';
  }

  /// Get random songs
  Future<List<Song>> getRandomSongs(int size) async {
    var res = SubSonicResponse.fromJson(
      await _makeApiRequest('getRandomSongs', {'size': size.toString()}),
    );
    return res.randomSongs ?? [];
  }

  /// Close the HTTP client
  void dispose() {
    _httpClient.close();
  }
}
