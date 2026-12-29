import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _working = false;

  Future<void> _backup() async {
    setState(() => _working = true);
    try {
      final file = await widget.state.repository.createBackupFile();
      await SharePlus.instance.share(
        ShareParams(
          text: 'Shortcore local backup. Keep this file somewhere safe.',
          files: [XFile(file.path, mimeType: 'application/json')],
        ),
      );
    } catch (error) {
      _showMessage('Could not create backup: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restore() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
      allowMultiple: false,
    );
    if (selection == null || selection.files.isEmpty) return;
    final backupFile = selection.files.single;
    final bytes =
        backupFile.bytes ??
        (backupFile.path == null
            ? null
            : await File(backupFile.path!).readAsBytes());
    if (bytes == null) {
      _showMessage('The selected backup file could not be read.');
      return;
    }
    if (!mounted) return;

    final mode = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore backup'),
        content: const Text(
          'Choose whether to replace the reports already on this device or add the backup alongside them. Replacing removes existing records and evidence.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Add alongside'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace existing'),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) return;

    setState(() => _working = true);
    try {
      final count = await widget.state.repository.restoreBackup(
        bytes,
        replaceExisting: mode,
      );
      await widget.state.load();
      _showMessage('Restored $count ${count == 1 ? 'report' : 'reports'}.');
    } catch (error) {
      _showMessage('Backup was not restored: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _clearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all local data?'),
        content: const Text(
          'This permanently removes all reports and attached photos from this device. Export a backup first if you may need them later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _working = true);
    try {
      await widget.state.repository.deleteAll();
      await widget.state.load();
      _showMessage('All local reports and photos have been deleted.');
    } catch (error) {
      _showMessage('Could not delete local data: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your preferences and on-device data.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        _SettingsCard(
          title: 'Preferences',
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(Icons.straighten_rounded),
              title: const Text('Preferred measurement unit'),
              subtitle: const Text('Used as the default in new reports'),
              trailing: DropdownButton<String>(
                value: widget.state.preferredUnit,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'g', child: Text('g')),
                  DropdownMenuItem(value: 'kg', child: Text('kg')),
                ],
                onChanged: _working
                    ? null
                    : (unit) {
                        if (unit != null) widget.state.setPreferredUnit(unit);
                      },
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        _SettingsCard(
          title: 'Backup and restore',
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(Icons.backup_outlined),
              title: const Text('Create local backup'),
              subtitle: const Text('Reports and attached photos in one file'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _working ? null : _backup,
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(Icons.restore_rounded),
              title: const Text('Restore from backup'),
              subtitle: const Text('Select a Shortcore JSON backup'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _working ? null : _restore,
            ),
            if (_working) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
          ],
        ),
        const SizedBox(height: 13),
        _SettingsCard(
          title: 'Local data',
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(Icons.folder_copy_outlined),
              title: const Text('Reports on this device'),
              subtitle: Text('${widget.state.reports.length} saved'),
              trailing: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.teal,
              ),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(
                Icons.delete_outline_rounded,
                danger: true,
              ),
              title: const Text('Delete all local data'),
              subtitle: const Text('Remove reports and photo evidence'),
              onTap: _working ? null : _clearData,
            ),
          ],
        ),
        const SizedBox(height: 13),
        _SettingsCard(
          title: 'About Shortcore',
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const _SettingsIcon(Icons.info_outline_rounded),
              title: const Text('Shortcore'),
              subtitle: const Text('Version 1.0.0 · Customer record keeping'),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 5),
              child: Text(
                'Shortcore stores reports on this device. A suspected discrepancy is a customer record, not an official determination.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          ...children,
        ],
      ),
    ),
  );
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon(this.icon, {this.danger = false});

  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: danger ? const Color(0xFFFFECEA) : const Color(0xFFE6F7F4),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, size: 20, color: danger ? AppColors.red : AppColors.teal),
  );
}
