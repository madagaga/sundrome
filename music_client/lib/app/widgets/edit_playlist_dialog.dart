import 'package:flutter/material.dart';

class EditPlaylistDialog extends StatefulWidget {
  final String? initialName;
  final bool initialIsPublic;
  final String title;
  final Function(String name, bool isPublic) onSave;

  const EditPlaylistDialog({
    super.key,
    this.initialName,
    this.initialIsPublic = false,
    this.title = 'Create Playlist',
    required this.onSave,
  });

  @override
  State<EditPlaylistDialog> createState() => _EditPlaylistDialogState();
}

class _EditPlaylistDialogState extends State<EditPlaylistDialog> {
  late TextEditingController nameController;
  late bool isPublic;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.initialName);
    isPublic = widget.initialIsPublic;
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Name'),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          CheckboxListTile(
            title: const Text('Shared'),
            value: isPublic,
            onChanged: (bool? value) {
              setState(() {
                isPublic = value ?? false;
              });
            },
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (nameController.text.isNotEmpty) {
              widget.onSave(nameController.text, isPublic);
            }
            Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
