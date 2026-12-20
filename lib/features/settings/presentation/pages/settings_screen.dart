import 'package:flutter/material.dart';

import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AppStore _store = AppStore.instance;

  bool get _waterReminders => _store.preferences['waterReminders'] ?? true;
  bool get _medicineReminders =>
      _store.preferences['medicineReminders'] ?? true;
  bool get _sound => _store.preferences['sound'] ?? true;
  bool get _vibration => _store.preferences['vibration'] ?? false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          title:
              const AppText(AppStrings.settings, style: AppTypography.subtitle),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            const _SectionHeading('GENTLE REMINDERS'),
            _PreferenceToggle(
              title: 'Water moments',
              subtitle: 'Soft prompts to pause and hydrate',
              value: _waterReminders,
              onChanged: (value) =>
                  _store.setPreference('waterReminders', value),
            ),
            _PreferenceToggle(
              title: 'Medication schedule',
              subtitle: 'Stay close to your daily care plan',
              value: _medicineReminders,
              onChanged: (value) =>
                  _store.setPreference('medicineReminders', value),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionHeading('HOW YOU’RE REMINDED'),
            _PreferenceToggle(
              title: 'Sound',
              subtitle: 'A quiet sound with each reminder',
              value: _sound,
              onChanged: (value) => _store.setPreference('sound', value),
            ),
            _PreferenceToggle(
              title: 'Vibration',
              subtitle: 'A gentle vibration',
              value: _vibration,
              onChanged: (value) => _store.setPreference('vibration', value),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _SectionHeading('ABOUT'),
            const _AboutTile(
              icon: Icons.lock_outline_rounded,
              title: 'Privacy',
            ),
            const _AboutTile(
              icon: Icons.article_outlined,
              title: 'Terms of use',
            ),
          ],
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppText(label, style: AppTypography.sectionLabel),
      );
}

class _PreferenceToggle extends StatelessWidget {
  const _PreferenceToggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: AppColors.mauve,
        title: AppText(
          title,
          style: AppTypography.cardTitle.copyWith(fontSize: 12),
        ),
        subtitle: AppText(subtitle, style: AppTypography.caption),
        value: value,
        onChanged: onChanged,
      );
}

class _AboutTile extends StatelessWidget {
  const _AboutTile({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.mauve),
        title: AppText(
          title,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.ink,
            fontSize: 13,
          ),
        ),
      );
}
