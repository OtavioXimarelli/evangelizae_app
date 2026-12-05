import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../shared/chapel_page_scaffold.dart';
import 'info_pages.dart';

/// Settings tab: reading comfort, theme, prayer window, optional name,
/// internal & OS daily reminder, feather-light haptics (off by default),
/// JSON export, complete local-data deletion, and mission/privacy pages.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: ref.read(preferencesProvider).firstName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime(String current) async {
    final l10n = AppLocalizations.of(context);
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 7,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    final formatted = '$hh:$mm';
    ref.read(preferencesProvider.notifier).setReminderTime(formatted);
    await ref.read(mobileUxProvider.notifier).rescheduleIfEnabled(
          reminderTime: formatted,
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        );
  }

  Future<void> _toggleOsReminder(bool enabled, String reminderTime) async {
    final l10n = AppLocalizations.of(context);
    final success = await ref.read(mobileUxProvider.notifier).toggleOsReminder(
          enabled: enabled,
          reminderTime: reminderTime,
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        );
    if (enabled && !success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileOsReminderDenied)),
      );
    }
  }

  Future<void> _exportJson() async {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final json = ref.read(dataOwnershipProvider).exportJson();
    Clipboard.setData(ClipboardData(text: json)).ignore();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsExport),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.settingsExportSuccess, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.paperDeep,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      json,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAll() async {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsClear),
        content: Text(l10n.settingsClearConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: tokens.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsClear),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(dataOwnershipProvider).deleteAll();
    _nameController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsClearDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final mobileUx = ref.watch(mobileUxProvider);
    final notifier = ref.read(preferencesProvider.notifier);

    return ChapelPageScaffold(
      eyebrow: l10n.settingsEyebrow,
      title: l10n.settingsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.settingsSubtitle,
            style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 28),

          // Routine & reading
          ChapelEyebrow(l10n.settingsProfileTitle),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.settingsNameLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: notifier.setFirstName,
                  decoration: InputDecoration(
                    hintText: l10n.onboardingNamePlaceholder,
                    filled: true,
                    fillColor: tokens.paper,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: tokens.rule),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: tokens.rule),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.onboardingWindowLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<PrayerWindow>(
                  segments: [
                    ButtonSegment(value: PrayerWindow.morning, label: Text(l10n.onboardingMorning)),
                    ButtonSegment(value: PrayerWindow.afternoon, label: Text(l10n.onboardingAfternoon)),
                    ButtonSegment(value: PrayerWindow.evening, label: Text(l10n.onboardingEvening)),
                  ],
                  selected: {preferences.prayerWindow},
                  onSelectionChanged: (selection) => notifier.setPrayerWindow(selection.first),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsReminderEnabled, style: textTheme.titleMedium),
                  subtitle: Text(l10n.settingsTimeHint, style: textTheme.bodySmall),
                  value: preferences.reminderEnabled,
                  onChanged: notifier.setReminderEnabled,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mobileOsReminderEnabled, style: textTheme.titleMedium),
                  subtitle: Text(l10n.mobileOsReminderHint, style: textTheme.bodySmall),
                  value: mobileUx.osReminderEnabled,
                  onChanged: (value) => _toggleOsReminder(value, preferences.reminderTime),
                ),
                if (preferences.reminderEnabled || mobileUx.osReminderEnabled)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingsTimeLabel, style: textTheme.bodyMedium),
                    trailing: OutlinedButton(
                      onPressed: () => _pickReminderTime(preferences.reminderTime),
                      child: Text(preferences.reminderTime),
                    ),
                  ),
                const Divider(height: 28),
                Text(l10n.settingsReaderLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<ReaderScale>(
                  segments: [
                    ButtonSegment(value: ReaderScale.normal, label: Text(l10n.settingsReaderNormal)),
                    ButtonSegment(value: ReaderScale.large, label: Text(l10n.settingsReaderLarge)),
                    ButtonSegment(value: ReaderScale.xl, label: Text(l10n.settingsReaderXl)),
                  ],
                  selected: {preferences.readerScale},
                  onSelectionChanged: (selection) => notifier.setReaderScale(selection.first),
                ),
                const SizedBox(height: 20),
                Text(l10n.settingsThemeLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<ThemePreference>(
                  segments: [
                    ButtonSegment(value: ThemePreference.system, label: Text(l10n.settingsThemeSystem)),
                    ButtonSegment(value: ThemePreference.light, label: Text(l10n.settingsThemeLight)),
                    ButtonSegment(value: ThemePreference.dark, label: Text(l10n.settingsThemeDark)),
                  ],
                  selected: {preferences.theme},
                  onSelectionChanged: (selection) => notifier.setTheme(selection.first),
                ),
                const Divider(height: 28),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mobileHapticsLabel, style: textTheme.titleMedium),
                  subtitle: Text(l10n.mobileHapticsHint, style: textTheme.bodySmall),
                  value: mobileUx.hapticsEnabled,
                  onChanged: (value) => ref.read(mobileUxProvider.notifier).setHapticsEnabled(value),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Data ownership
          ChapelEyebrow(l10n.settingsDataTitle),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton(
                  onPressed: _exportJson,
                  child: Text(l10n.settingsExport),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.danger,
                    side: BorderSide(color: tokens.danger.withValues(alpha: 0.5)),
                  ),
                  onPressed: _confirmDeleteAll,
                  child: Text(l10n.settingsClear),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Institutional & onboarding links
          ChapelPanel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  title: Text(l10n.navigationAbout),
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (context) => const AboutPage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.settingsPrivacyLink),
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (context) => const PrivacyPage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.onboardingRedoAction),
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => OnboardingPage(
                        onFinished: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
