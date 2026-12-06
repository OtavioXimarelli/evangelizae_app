import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../onboarding/welcome_page.dart';
import '../shared/chapel_page_scaffold.dart';
import 'info_pages.dart';

const String sourceRepositoryUrl = 'https://github.com/OtavioXimarelli/evangelizae_app';
const String betaFeedbackUrl = 'https://github.com/OtavioXimarelli/evangelizae_app/issues/new';

/// Settings tab: reading comfort (with live preview), theme, prayer window,
/// optional name, internal & OS daily reminder, feather-light haptics (off by
/// default), native JSON file export, complete local-data deletion, and
/// mission/privacy/open-source/feedback links.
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
    final dateKey = getDateKeyInTimeZone(ref.read(clockProvider)());
    final filename = 'evangelizae-dados-$dateKey.json';
    Clipboard.setData(ClipboardData(text: json)).ignore();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsExport),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.settingsExportSuccess, style: Theme.of(dialogContext).textTheme.bodyMedium),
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
                      style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonClose),
          ),
          FilledButton.icon(
            onPressed: () async {
              await ref.read(mobileUxPlatformProvider).saveJsonExport(
                    filename: filename,
                    content: json,
                  );
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
            },
            icon: const Icon(Icons.download_outlined, size: 18),
            label: Text(l10n.mobileExportSaveFile),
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
    final scale = readerScaleFactor(preferences.readerScale);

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
                ChapelOptionGroup<PrayerWindow>(
                  options: [
                    ChapelOption(value: PrayerWindow.morning, label: l10n.onboardingMorning),
                    ChapelOption(value: PrayerWindow.afternoon, label: l10n.onboardingAfternoon),
                    ChapelOption(value: PrayerWindow.evening, label: l10n.onboardingEvening),
                  ],
                  selected: preferences.prayerWindow,
                  onSelected: notifier.setPrayerWindow,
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
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: ChapelRuleOrnament(),
                ),
                Text(l10n.settingsReaderLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                ChapelOptionGroup<ReaderScale>(
                  options: [
                    ChapelOption(value: ReaderScale.normal, label: l10n.settingsReaderNormal),
                    ChapelOption(value: ReaderScale.large, label: l10n.settingsReaderLarge),
                    ChapelOption(value: ReaderScale.xl, label: l10n.settingsReaderXl),
                  ],
                  selected: preferences.readerScale,
                  onSelected: notifier.setReaderScale,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.rule),
                  ),
                  child: Text(
                    RosaryPrayers.hailMaryPt,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(
                      fontFamily: 'Source Serif 4',
                      fontSize: 17.5 * scale,
                      height: 1.65,
                      color: tokens.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.settingsThemeLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                ChapelOptionGroup<ThemePreference>(
                  options: [
                    ChapelOption(value: ThemePreference.system, label: l10n.settingsThemeSystem),
                    ChapelOption(value: ThemePreference.light, label: l10n.settingsThemeLight),
                    ChapelOption(value: ThemePreference.dark, label: l10n.settingsThemeDark),
                  ],
                  selected: preferences.theme,
                  onSelected: notifier.setTheme,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: ChapelRuleOrnament(),
                ),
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
                ChapelSecondaryButton(
                  label: l10n.settingsExport,
                  onPressed: _exportJson,
                ),
                const SizedBox(height: 12),
                ChapelSecondaryButton(
                  label: l10n.settingsClear,
                  destructive: true,
                  onPressed: _confirmDeleteAll,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Institutional, source, feedback & onboarding links
          ChapelPanel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  title: Text(l10n.settingsPublicHome),
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const WelcomePage(isPreviewFromSettings: true),
                    ),
                  ),
                ),
                const Divider(height: 1),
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
                      builder: (routeContext) => OnboardingPage(
                        isRedoFromSettings: true,
                        onFinished: () => Navigator.of(routeContext).pop(),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.navigationSource),
                  trailing: Icon(Icons.open_in_new, size: 18, color: tokens.mutedInk),
                  onTap: () => ref.read(mobileUxPlatformProvider).openExternalUrl(sourceRepositoryUrl),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.settingsFeedback),
                  trailing: Icon(Icons.open_in_new, size: 18, color: tokens.mutedInk),
                  onTap: () => ref.read(mobileUxPlatformProvider).openExternalUrl(betaFeedbackUrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
