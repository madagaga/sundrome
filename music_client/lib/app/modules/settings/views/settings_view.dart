import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';
import '../../../theme/app_theme.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Obx(() => ListView(
          children: [
            _buildHeader(context),
            _buildAccountCard(),
            _buildGroup('SERVER', [
              _buildFieldRow('URL', controller.primaryServerUrl.value,
                  'server', controller.updatePrimaryServerUrl),
              _buildFieldRow('LOGIN', controller.login.value,
                  'user', controller.updateLogin),
              _buildFieldRow('PASSWORD', controller.password.value,
                  'lock', controller.updatePassword, obscure: true),
            ]),
            _buildGroup('CONNECTION', [
              _buildStatusRow(),
            ]),
            _buildGroup('DOWNLOADER (OPTIONAL)', [
              _buildFieldRow('URL', controller.downloaderUrl.value,
                  'server', (v) => controller.downloaderUrl.value = v),
              _buildFieldRow('API KEY', controller.downloaderKey.value,
                  'lock', (v) => controller.downloaderKey.value = v,
                  obscure: true),
              if (controller.downloaderOk.value != null)
                _buildInfoRow(
                    controller.downloaderOk.value!
                        ? 'Downloader reachable'
                        : 'Downloader unreachable or key rejected',
                    controller.downloaderOk.value!
                        ? Icons.check_circle_rounded
                        : Icons.error_rounded),
            ]),
            _buildOutlinedButton(
              'Test Downloader',
              () => controller.testDownloader(),
            ),
            _buildOutlinedButton(
              'Test Connection',
              controller.isLoading.value ? null : () => controller.testConnection(),
              loading: controller.isLoading.value,
            ),
            _buildPrimaryButton(
              'Save',
              () async {
                await controller.saveSettings();
                if (controller.isConnected.value) {
                  Get.snackbar('Saved', 'Settings saved successfully',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: AppTheme.accent,
                      colorText: AppTheme.surface);
                } else {
                  Get.snackbar('Warning',
                      'Saved but connection failed: ${controller.errorMessage.value}',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: AppTheme.secondary,
                      colorText: AppTheme.surface);
                }
              },
            ),
            const SizedBox(height: 8),
            _buildGroup('LIBRARY', [
              _buildInfoRow(
                  '${controller.syncedSongsCount.value} songs synced',
                  Icons.library_music_outlined),
              if (controller.lastSyncTime.value.isNotEmpty)
                _buildInfoRow(
                    'Last sync: ${_fmt(controller.lastSyncTime.value)}',
                    Icons.history_rounded),
              if (controller.isSyncing.value)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        backgroundColor: AppTheme.border,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      const SizedBox(height: 4),
                      Text('Syncing… ${controller.syncedSongsCount.value} tracks',
                          style: AppTheme.label(9)),
                    ],
                  ),
                ),
            ]),
            _buildPrimaryButton(
              controller.isSyncing.value ? 'Syncing…' : 'Sync Library',
              controller.isSyncing.value ? null : () => controller.syncLibrary(),
              loading: controller.isSyncing.value,
            ),
            const SizedBox(height: 32),
          ],
        )),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          if (Navigator.canPop(context)) ...[
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.border),
                  color: AppTheme.surface,
                ),
                child: const Icon(Icons.arrow_back_rounded,
                    size: 18, color: AppTheme.textPrimary),
              ),
            ),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PREFERENCES', style: AppTheme.label(9, letterSpacing: 3)),
              Text('Settings', style: AppTheme.display(28, height: 1.0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                controller.login.value.isNotEmpty
                    ? controller.login.value[0].toUpperCase()
                    : '?',
                style: AppTheme.display(22,
                    color: AppTheme.surface, weight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.login.value.isNotEmpty
                      ? controller.login.value
                      : 'Not configured',
                  style: AppTheme.body(15, weight: FontWeight.w600),
                ),
                Text(
                  controller.primaryServerUrl.value.isNotEmpty
                      ? controller.primaryServerUrl.value
                      : '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.label(9, letterSpacing: 0.3),
                ),
              ],
            ),
          ),
          Obx(() => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: controller.isConnected.value
                      ? AppTheme.accent
                      : AppTheme.primary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                controller.isConnected.value ? 'ONLINE' : 'OFFLINE',
                style: AppTheme.label(9,
                    color: controller.isConnected.value
                        ? AppTheme.accent
                        : AppTheme.primary,
                    letterSpacing: 1),
              ),
            ],
          )),
        ],
      ),
    );
  }

  Widget _buildGroup(String title, List<Widget> rows) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
            child: Text('── $title',
                style: AppTheme.label(9, letterSpacing: 3)),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: rows.map((r) {
                final isLast = r == rows.last;
                return Column(
                  children: [
                    r,
                    if (!isLast)
                      const Divider(
                        height: 1,
                        color: Color(0x1A2B1A10),
                        indent: 14,
                        endIndent: 14,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow(
    String labelText,
    String value,
    String iconName,
    Function(String) onChanged, {
    bool obscure = false,
  }) {
    final tc = TextEditingController(text: value);
    tc.selection = TextSelection.collapsed(offset: tc.text.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(labelText, style: AppTheme.label(9, letterSpacing: 2)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(_iconFor(iconName), size: 14, color: AppTheme.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: tc,
                  obscureText: obscure,
                  style: AppTheme.body(17, color: AppTheme.textPrimary),
                  decoration: InputDecoration.collapsed(
                    hintText: labelText.toLowerCase(),
                    hintStyle: AppTheme.body(17, color: AppTheme.textMuted),
                  ),
                  onChanged: (v) {
                    final pos = tc.selection.base.offset;
                    onChanged(v);
                    if (pos >= 0 && pos <= v.length) {
                      tc.selection = TextSelection.collapsed(offset: pos);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow() {
    return Obx(() {
      final ok = controller.isConnected.value;
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.error_rounded,
              size: 16,
              color: ok ? AppTheme.accent : AppTheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ok
                    ? 'Connected${controller.serverVersion.value.isNotEmpty ? ' · v${controller.serverVersion.value}' : ''}'
                    : controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : 'Disconnected',
                style: AppTheme.body(13,
                    color: ok ? AppTheme.accent : AppTheme.primary),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPrimaryButton(String label, VoidCallback? onTap, {bool loading = false}) {
    final enabled = onTap != null && !loading;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: enabled ? AppTheme.primary : AppTheme.border,
            borderRadius: BorderRadius.circular(14),
            boxShadow: enabled
                ? [BoxShadow(
                    color: AppTheme.primaryDeep.withValues(alpha: 0.4),
                    blurRadius: 0,
                    offset: const Offset(0, 4),
                  )]
                : null,
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTheme.surface))
                : Text(label,
                    style: AppTheme.display(15,
                        color: AppTheme.surface,
                        weight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlinedButton(String label, VoidCallback? onTap, {bool loading = false}) {
    final enabled = onTap != null && !loading;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled ? AppTheme.primary : AppTheme.border,
              width: 1.5,
            ),
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTheme.primary))
                : Text(label,
                    style: AppTheme.body(15,
                        color: enabled ? AppTheme.primary : AppTheme.textMuted,
                        weight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }

  Widget _buildActionRow(String label, IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: onTap == null ? AppTheme.textMuted : AppTheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: AppTheme.body(14,
                      color: onTap == null
                          ? AppTheme.textMuted
                          : AppTheme.textPrimary)),
            ),
            if (onTap == null)
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 1.5, color: AppTheme.primary)),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded,
                  size: 16, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Text(text, style: AppTheme.body(13, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'server': return Icons.dns_rounded;
      case 'user':   return Icons.person_outline_rounded;
      case 'lock':   return Icons.lock_outline_rounded;
      default:       return Icons.info_outline_rounded;
    }
  }

  String _fmt(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}
