import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_client/app/modules/library/controllers/library_controller.dart';
import 'package:music_client/app/modules/library/views/library_view.dart';
import 'package:music_client/app/services/audio/audio_service.dart';
import 'package:music_client/app/services/music/music_service.dart';
import 'package:music_client/app/services/subsonic/subsonic_types.dart';
import 'package:shared_preferences/shared_preferences.dart';

Playlist _playlist(String id, String owner) => Playlist(
      id: id,
      name: 'List $id',
      owner: owner,
      isPublic: true,
      songCount: 1,
      duration: 1,
      songs: [],
    );

class _FakeMusic extends GetxService implements MusicService {
  final groups = <String, String>{};

  @override
  Future<List<Playlist>> getPlaylists({bool forceRefresh = false}) async =>
      [_playlist('a', 'bob'), _playlist('b', 'me'), _playlist('c', 'me')];

  @override
  Future<Map<String, String>> getPlaylistGroups() async => {...groups};

  @override
  Future<void> setPlaylistGroup(String playlistId, String? group) async {
    if (group == null) {
      groups.remove(playlistId);
    } else {
      groups[playlistId] = group;
    }
  }

  @override
  Future<void> renamePlaylistGroup(String name, String newName) async =>
      groups.updateAll((_, g) => g == name ? newName : g);

  @override
  Future<void> deletePlaylistGroup(String name) async =>
      groups.removeWhere((_, g) => g == name);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('create, expand, rename and dissolve a playlist group',
      (tester) async {
    SharedPreferences.setMockInitialValues({'login': 'Me'});
    final music = _FakeMusic();
    Get.put<MusicService>(music);
    Get.put(AudioService());
    Get.put(LibraryController());
    await tester.pumpWidget(const GetMaterialApp(home: LibraryView()));
    await tester.pumpAndSettle();

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    // Own playlists come first, whatever the order sent by the server.
    expect(y('List b') < y('List a'), isTrue);
    expect(y('PUBLIC PLAYLISTS') < y('List a'), isTrue);

    await tester.longPress(find.text('List b'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New group…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), ' Rock ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(music.groups, {'b': 'Rock'});
    expect(find.text('List b'), findsNothing);

    await tester.longPress(find.text('List a'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to "Rock"'));
    await tester.pumpAndSettle();
    expect(find.text('2 PLAYLISTS'), findsOneWidget);

    await tester.tap(find.text('Rock'));
    await tester.pumpAndSettle();
    expect(find.text('List b'), findsOneWidget);

    await tester.longPress(find.text('Rock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Metal');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Metal'), findsOneWidget);
    expect(find.text('List b'), findsOneWidget); // still expanded

    await tester.longPress(find.text('List b'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from "Metal"'));
    await tester.pumpAndSettle();
    expect(music.groups, {'a': 'Metal'});

    await tester.longPress(find.text('Metal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ungroup (playlists are kept)'));
    await tester.pumpAndSettle();
    expect(music.groups, isEmpty);
    expect(find.text('List a'), findsOneWidget);
    expect(find.text('GROUPS'), findsNothing);
  });
}
