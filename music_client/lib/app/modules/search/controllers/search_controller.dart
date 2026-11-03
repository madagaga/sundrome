import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/downloader/downloader_service.dart';
import '../../../services/music/music_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../services/audio/audio_service.dart';

class SearchController extends GetxController {
  final RxString searchQuery = ''.obs;
  final RxList<Song> songs = <Song>[].obs;
  final RxList<Album> albums = <Album>[].obs;
  final RxList<Artist> artists = <Artist>[].obs;
  final RxList<YtResult> ytMusicResults = <YtResult>[].obs;
  final RxList<String> recentSearches = <String>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool hasSearched = false.obs;
  final RxBool isExternalLoading = false.obs;

  final TextEditingController textController = TextEditingController();

  static const _minLiveChars = 2;
  static const _liveDelay = Duration(milliseconds: 250);
  Timer? _debounce;
  int _searchSeq = 0; // lets a newer search discard the results of an older one

  late final MusicService _music;
  final AudioService _audioService = Get.find<AudioService>();
  final DownloaderService downloader = Get.find<DownloaderService>();

  @override
  void onInit() {
    super.onInit();
    try {
      _music = Get.find<MusicService>();
    } catch (e) {
      debugPrint('Error getting MusicService: $e');
    }

    // Live local search while typing. The listener also fires on cursor moves,
    // hence the text comparison.
    textController.addListener(() {
      final text = textController.text;
      if (text == searchQuery.value) return;
      searchQuery.value = text;
      _onQueryChanged(text.trim());
    });

    _loadRecentSearches();
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    if (ytMusicResults.isNotEmpty) ytMusicResults.clear();
    if (q.length < _minLiveChars) {
      _searchSeq++;
      songs.clear();
      albums.clear();
      artists.clear();
      hasSearched.value = false;
      return;
    }
    _debounce = Timer(_liveDelay, () => _searchLocal(q));
  }

  /// Local-only search run while typing (no fuzzy scan, no network).
  Future<void> _searchLocal(String q) async {
    final seq = ++_searchSeq;
    final results = await Future.wait([
      _music.searchSongs(q, fuzzy: false),
      _music.searchAlbums(q),
      _music.searchArtists(q),
    ]);
    if (seq != _searchSeq) return;
    songs.value = results[0] as List<Song>;
    albums.value = results[1] as List<Album>;
    artists.value = results[2] as List<Artist>;
    isLoading.value = false;
    hasSearched.value = true;
  }

  /// Full search on validation: local (with typo tolerance), then Subsonic
  /// if nothing was found locally.
  void search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      clearSearch();
      return;
    }
    _debounce?.cancel();
    final seq = ++_searchSeq;
    searchQuery.value = q;
    isLoading.value = true;
    hasSearched.value = true;
    _saveRecentSearch(q);

    final results = await Future.wait([
      _music.searchSongs(q),
      _music.searchAlbums(q),
      _music.searchArtists(q),
    ]);
    if (seq != _searchSeq) return;
    songs.value = results[0] as List<Song>;
    albums.value = results[1] as List<Album>;
    artists.value = results[2] as List<Artist>;

    if (songs.isEmpty && albums.isEmpty && artists.isEmpty) {
      final remote = await _music.searchRemote(q);
      if (seq != _searchSeq) return;
      songs.value = remote.songs ?? [];
      albums.value = remote.albums ?? [];
      artists.value = remote.artists ?? [];
    }

    isLoading.value = false;
  }

  void clearSearch() {
    _debounce?.cancel();
    _searchSeq++;
    songs.clear();
    albums.clear();
    artists.clear();
    ytMusicResults.clear();
    textController.clear();
    searchQuery.value = '';
    hasSearched.value = false;
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    recentSearches.value = prefs.getStringList('recent_searches') ?? [];
  }

  Future<void> _saveRecentSearch(String query) async {
    if (query.isEmpty) return;
    final updated =
        [query, ...recentSearches.where((s) => s != query)].take(10).toList();
    recentSearches.value = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_searches', updated);
  }

  Future<void> removeRecentSearch(String query) async {
    recentSearches.remove(query);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_searches', recentSearches.toList());
  }

  void clearRecentSearches() async {
    recentSearches.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recent_searches');
  }

  @override
  void onClose() {
    _debounce?.cancel();
    textController.dispose();
    super.onClose();
  }

  String getCoverUrl(String coverId) => _music.getCoverArtUrl(coverId, 300);

  void enqueueSong(Song song) => _audioService.addToQueue([song]);

  void play(Song song) => _audioService.play([song]);

  /// Searches the downloader service for external tracks.
  Future<void> searchExternal() async {
    isExternalLoading.value = true;
    ytMusicResults.value = await downloader.search(searchQuery.value);
    // An empty list can also mean the server is down: tell the user.
    if (ytMusicResults.isEmpty && !await downloader.ping()) {
      Get.snackbar(
        'Downloader unavailable',
        'Check its URL and API key in Settings.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
    isExternalLoading.value = false;
  }

  Future<bool> download(String name, String url) async {
    try {
      // Show a snackbar
      Get.snackbar(
        'Téléchargement en cours',
        'Le téléchargement a démarré. Veuillez patienter ',
        snackPosition: SnackPosition.BOTTOM,
        duration: Duration(days: 365), // Durée très longue
        showProgressIndicator: true,
        isDismissible: false,
      );

      final downloadedAt = DateTime.now();
      final ok = await downloader.download(url);
      Get.closeCurrentSnackbar();
      if (!ok) {
        Get.snackbar(
          'Erreur',
          'Le téléchargement a échoué',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return false;
      }

      // Retry loop — up to 3 attempts, 5s apart
      List<Song> newSongs = [];
      for (int attempt = 1; attempt <= 3; attempt++) {
        Get.snackbar(
          'Synchronisation',
          'Récupération du morceau… tentative $attempt/3',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 5),
          showProgressIndicator: true,
          isDismissible: false,
        );
        await Future.delayed(const Duration(seconds: 5));
        newSongs = await _music.syncNewDownload(downloadedAt);
        Get.closeCurrentSnackbar();
        if (newSongs.isNotEmpty) break;
      }

      if (newSongs.isNotEmpty) {
        songs.value = newSongs;
        Get.snackbar(
          'Succès',
          '${newSongs.length} morceau(x) ajouté(s)',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      } else {
        Get.snackbar(
          'Téléchargé',
          'Morceau téléchargé, synchronisation différée',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      }
      return true;
    } catch (e) {
      Get.closeCurrentSnackbar();

      Get.snackbar(
        'Erreur',
        'Impossible d\'ajouter les chansons',
        duration: Duration(seconds: 3),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
  }

}
