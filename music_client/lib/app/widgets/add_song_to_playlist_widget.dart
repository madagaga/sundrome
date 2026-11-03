import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/subsonic/subsonic_types.dart';
import '../services/music/music_service.dart';

class AddSongToPlaylistDialog extends StatelessWidget {
  final String songId;
  final String title;
  final String successMessage;
  final Duration snackbarDuration;

  const AddSongToPlaylistDialog({
    super.key,
    required this.songId,
    this.title = 'Add to Playlist',
    this.successMessage = 'Song added to playlist successfully',
    this.snackbarDuration = const Duration(seconds: 2),
  });

 @override
Widget build(BuildContext context) {
  final MusicService subsonicService = Get.find<MusicService>();
  
  return Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text('Add to playlist', style: TextStyle(fontSize: 18)),
            ),
            IconButton(
              icon: Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        Divider(),
        Expanded(
          child: FutureBuilder<List<Playlist>>(
            future: subsonicService.getPlaylists(),  // Appel asynchrone ici
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());  // ⏳ Chargement
              }
              
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));  // ❌ Erreur
              }
              
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(child: Text('Aucune playlist'));  // 📭 Vide
              }
              
              final playlists = snapshot.data!;
              return ListView.builder(
                shrinkWrap: true,
                itemCount: playlists.length,
                itemBuilder: (BuildContext context, int index) {
                  Playlist playlist = playlists[index];
                  return ListTile(
                    title: Text(playlist.name),
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      bool success = await subsonicService.addSongToPlaylist(
                        playlist.id, songId,
                      );
                      
                      if (success) {
                        Get.snackbar(
                          'Success',
                          successMessage,
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.green,
                          colorText: Colors.white,
                          duration: snackbarDuration,
                        );
                      } else {
                        Get.snackbar(
                          'Error',
                          'Failed to add song to playlist',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: Colors.red,
                          colorText: Colors.white,
                          duration: snackbarDuration,
                        );
                      }
                      navigator.pop();
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
}