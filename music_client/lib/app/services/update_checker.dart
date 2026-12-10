import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const _latestReleaseUrl =
    'https://api.github.com/repos/madagaga/sundrome/releases/latest';

/// Checks GitHub for a newer release and offers to open its page; the user
/// downloads and installs the APK from the browser. Fails silently offline.
Future<void> checkForUpdate() async {
  try {
    final res = await http
        .get(Uri.parse(_latestReleaseUrl))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return;
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final latest = (json['tag_name'] as String).replaceFirst('v', '');
    final current = (await PackageInfo.fromPlatform()).version;
    if (!_isNewer(latest, current)) return;

    debugPrint('Update available: $current -> $latest');
    Get.dialog(AlertDialog(
      title: const Text('Nouvelle version'),
      content: Text('SunDrome $latest est disponible (installée : $current).'),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Plus tard')),
        TextButton(
          onPressed: () {
            Get.back();
            launchUrl(Uri.parse(json['html_url'] as String),
                mode: LaunchMode.externalApplication);
          },
          child: const Text('Télécharger'),
        ),
      ],
    ));
  } catch (e) {
    debugPrint('Update check failed: $e');
  }
}

bool _isNewer(String latest, String current) {
  List<int> parse(String v) =>
      v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final a = parse(latest), b = parse(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}
