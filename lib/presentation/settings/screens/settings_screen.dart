import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/security_utils.dart';
import '../../../data/database/app_database.dart';

class SettingsScreen extends StatefulWidget {
  final AppDatabase db;
  const SettingsScreen({super.key, required this.db});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _userName = '';
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final name = await SecurityUtils.getUserName();
    final bio = await SecurityUtils.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _userName = name;
        _biometricEnabled = bio;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Profile Section ──
          _SectionTitle('Profile'),
          const SizedBox(height: 8),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.person_rounded,
                iconColor: AppColors.primaryIndigo,
                title: 'Display Name',
                subtitle: _userName,
                onTap: () => _editName(context),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Security Section ──
          _SectionTitle('Security'),
          const SizedBox(height: 8),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.lock_rounded,
                iconColor: AppColors.accentCoral,
                title: 'Change PIN',
                subtitle: 'Update your security PIN',
                onTap: () => _changePin(context),
              ),
              const Divider(height: 1),
              _SettingsToggle(
                icon: Icons.fingerprint_rounded,
                iconColor: AppColors.accentEmerald,
                title: 'Biometric Unlock',
                subtitle: 'Use fingerprint or face to unlock',
                value: _biometricEnabled,
                onChanged: (val) async {
                  await SecurityUtils.setBiometricEnabled(val);
                  setState(() => _biometricEnabled = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Data Section ──
          _SectionTitle('Data Backup'),
          const SizedBox(height: 8),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.upload_file_rounded,
                iconColor: AppColors.primaryIndigo,
                title: 'Export Backup',
                subtitle: 'Save a backup of your data',
                onTap: () => _exportData(context),
              ),
              const Divider(height: 1),
              _SettingsTile(
                icon: Icons.download_rounded,
                iconColor: AppColors.accentEmerald,
                title: 'Import Backup',
                subtitle: 'Restore from a previous backup file',
                onTap: () => _importData(context),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── About Section ──
          _SectionTitle('About'),
          const SizedBox(height: 8),
          _SettingsCard(
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconColor: AppColors.accentCyan,
                title: 'App Version',
                subtitle: '0.1.0',
                onTap: () {},
              ),
              const Divider(height: 1),
              _SettingsTile(
                icon: Icons.account_balance_wallet_rounded,
                iconColor: AppColors.primaryIndigo,
                title: 'FinVault',
                subtitle: 'Your finances, locked down.',
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final controller = TextEditingController(text: _userName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Enter your name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await SecurityUtils.setUserName(result);
      setState(() => _userName = result);
    }
  }

  Future<void> _changePin(BuildContext context) async {
    final currentPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final confirmPinCtrl = TextEditingController();
    String? errorMsg;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Change PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(hintText: 'Current PIN'),
                ),
                TextField(
                  controller: newPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(hintText: 'New PIN'),
                ),
                TextField(
                  controller: confirmPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(hintText: 'Confirm New PIN'),
                ),
                if (errorMsg != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(errorMsg!, style: const TextStyle(color: AppColors.accentCoral)),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textGrey)),
              ),
              TextButton(
                onPressed: () async {
                  if (newPinCtrl.text.length < 4) {
                    setState(() => errorMsg = 'PIN must be at least 4 digits');
                    return;
                  }
                  if (newPinCtrl.text != confirmPinCtrl.text) {
                    setState(() => errorMsg = 'New PINs do not match');
                    return;
                  }
                  final verified = await SecurityUtils.verifyPin(currentPinCtrl.text);
                  if (!verified) {
                    setState(() => errorMsg = 'Current PIN is incorrect');
                    return;
                  }
                  
                  await SecurityUtils.createPin(newPinCtrl.text);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('PIN changed successfully!'), backgroundColor: AppColors.accentEmerald),
                    );
                  }
                },
                child: const Text('Update', style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportData(BuildContext context) async {
    try {
      final jsonStr = await widget.db.exportBackup();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/finvault_backup.json');
      await file.writeAsString(jsonStr);
      
      if (context.mounted) {
        await Share.shareXFiles([XFile(file.path)], text: 'FinVault Backup');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: AppColors.accentCoral),
        );
      }
    }
  }

  Future<void> _importData(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final jsonStr = await file.readAsString();
        
        await widget.db.importBackup(jsonStr);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data imported successfully! Restarting app is recommended.'), backgroundColor: AppColors.accentEmerald),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: AppColors.accentCoral),
        );
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(color: AppColors.textGrey));
  }
}

class _SettingsCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;

  const _SettingsCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggle({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.primaryIndigo,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
