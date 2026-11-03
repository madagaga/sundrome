import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// A track found by the optional downloader service.
class YtResult {
  final String title;
  final String artist;
  final String url;

  const YtResult({required this.title, required this.artist, required this.url});

  factory YtResult.fromJson(Map<String, dynamic> json) => YtResult(
        title: json['title'] as String? ?? '',
        artist: json['artist'] as String? ?? '',
        url: json['url'] as String? ?? '',
      );
}

/// Client for the optional downloader service (search and download of
/// external tracks). Disabled until both URL and API key are configured.
class DownloaderService extends GetxService {
  static const _urlKey = 'downloaderUrl';
  static const _apiKeyKey = 'downloaderApiKey';

  final RxString baseUrl = ''.obs;
  final RxString apiKey = ''.obs;

  bool get isConfigured => baseUrl.value.isNotEmpty && apiKey.value.isNotEmpty;

  Future<DownloaderService> init() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl.value = prefs.getString(_urlKey) ?? '';
    apiKey.value = prefs.getString(_apiKeyKey) ?? '';
    return this;
  }

  Future<void> save(String url, String key) async {
    baseUrl.value = url.trim().replaceAll(RegExp(r'/+$'), '');
    apiKey.value = key.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, baseUrl.value);
    await prefs.setString(_apiKeyKey, apiKey.value);
  }

  Map<String, String> get _headers => {'X-Api-Key': apiKey.value};

  /// Returns true when the server is reachable and accepts the API key.
  Future<bool> ping() async {
    if (!isConfigured) return false;
    try {
      final res = await http
          .get(Uri.parse('${baseUrl.value}/api/ping'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 204) {
        debugPrint('Downloader ping: HTTP ${res.statusCode}');
      }
      return res.statusCode == 204;
    } catch (e) {
      debugPrint('Downloader ping failed: $e');
      return false;
    }
  }

  Future<List<YtResult>> search(String query) async {
    if (!isConfigured) return const [];
    try {
      final uri = Uri.parse('${baseUrl.value}/api/search')
          .replace(queryParameters: {'q': query});
      final res = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 40));
      if (res.statusCode != 200) {
        debugPrint('Downloader search "$query": HTTP ${res.statusCode}');
        return const [];
      }
      final results = (jsonDecode(res.body) as List)
          .map((e) => YtResult.fromJson(e as Map<String, dynamic>))
          .where((r) => r.url.isNotEmpty)
          .toList();
      debugPrint('Downloader search "$query": ${results.length} results');
      return results;
    } catch (e) {
      debugPrint('Downloader search "$query" failed: $e');
      return const [];
    }
  }

  /// Asks the server to download [url] into the music library. Resolves when
  /// the server finishes; returns false if it reported an error.
  Future<bool> download(String url) async {
    if (!isConfigured) return false;
    try {
      final res = await http
          .post(
            Uri.parse('${baseUrl.value}/api/download'),
            headers: {..._headers, 'Content-Type': 'application/json'},
            body: jsonEncode({'url': url}),
          )
          .timeout(const Duration(minutes: 10));
      final ok = res.statusCode == 200 && !res.body.contains('[ERROR]');
      debugPrint('Downloader download $url: ${ok ? 'ok' : 'failed'} '
          '(HTTP ${res.statusCode})');
      if (!ok) debugPrint(res.body);
      return ok;
    } catch (e) {
      debugPrint('Downloader download $url failed: $e');
      return false;
    }
  }
}
