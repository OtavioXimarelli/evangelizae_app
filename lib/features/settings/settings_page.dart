import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../onboarding/welcome_page.dart';
import '../shared/chapel_page_scaffold.dart';
import 'info_pages.dart';

/// Settings tab: reading comfort (with live preview), theme, prayer window,
/// optional name, internal & OS daily reminder, feather-light haptics (off by
/// default), native JSON file backup (save/share/restore), offline readiness,
/// complete local-data deletion, and mission/privacy/open-source/feedback —
/// all 100% in-app, zero browser redirects.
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

  /// Opens the native backup bottom sheet: pure OS file/share APIs, no
  /// clipboard dump, no browser download dialog.
  Future<void> _openBackupSheet() {
    final tokens = ChapelTokens.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: tokens.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _BackupSheet(rootContext: context),
    );
  }

  /// Native OS Document Picker restore (`ACTION_OPEN_DOCUMENT` on Android /
  /// `UIDocumentPickerViewController` on iOS) with schema validation.
  Future<void> _importBackup() async {
    final l10n = AppLocalizations.of(context);
    final raw = await ref.read(mobileUxPlatformProvider).pickJsonImport();
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    try {
      ref.read(dataOwnershipProvider).restoreFromJson(raw);
      _nameController.text = ref.read(preferencesProvider).firstName;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileImportSuccess)),
      );
    } on FormatException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileImportInvalid)),
      );
    }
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
    try {
      await ref.read(dataOwnershipProvider).deleteAll();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileSettingsClearErrorSnack)),
      );
      return;
    }
    _nameController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsClearDone)),
    );
  }

  String _formatSyncTimestamp(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final parts = getDatePartsInTimeZone(parsed);
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(parts.day)}/${two(parts.month)}/${parts.year} ${two(parts.hour)}:${two(parts.minute)}';
  }

  Future<void> _syncWeeklyLiturgy() async {
    final l10n = AppLocalizations.of(context);
    final written = await ref.read(liturgySyncProvider.notifier).syncNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          written > 0
              ? l10n.mobileSettingsLiturgySyncSuccess(written)
              : l10n.mobileSettingsLiturgySyncFailed,
        ),
      ),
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
    final syncState = ref.watch(liturgySyncProvider);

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

          // Personalization & Widgets
          ChapelEyebrow(l10n.mobileSettingsPersonalizationTitle),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.mobileOnboardingDevotionLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<DevotionType>(
                  options: [
                    ChapelOption(value: DevotionType.rosario, label: l10n.rosaryDevotionRosario),
                    ChapelOption(value: DevotionType.saoJose, label: l10n.rosaryDevotionSaoJose),
                    ChapelOption(value: DevotionType.lagrimas, label: l10n.rosaryDevotionLagrimas),
                  ],
                  selected: mobileUx.preferredDevotion,
                  onSelected: (d) =>
                      ref.read(mobileUxProvider.notifier).setPreferredDevotion(d),
                ),
                const SizedBox(height: 20),
                Text(l10n.mobileOnboardingFamiliarityLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<PrayerFamiliarity>(
                  options: [
                    ChapelOption(
                      value: PrayerFamiliarity.beginner,
                      label: l10n.mobileOnboardingFamiliarityBeginnerTitle,
                    ),
                    ChapelOption(
                      value: PrayerFamiliarity.returning,
                      label: l10n.mobileOnboardingFamiliarityReturningTitle,
                    ),
                    ChapelOption(
                      value: PrayerFamiliarity.regular,
                      label: l10n.mobileOnboardingFamiliarityRegularTitle,
                    ),
                  ],
                  selected: mobileUx.familiarity == PrayerFamiliarity.unset
                      ? PrayerFamiliarity.beginner
                      : mobileUx.familiarity,
                  onSelected: (f) => ref.read(mobileUxProvider.notifier).setFamiliarity(f),
                ),
                const SizedBox(height: 20),
                Text(l10n.mobileSettingsWidgetPaletteLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<WidgetPalette>(
                  options: [
                    ChapelOption(
                      value: WidgetPalette.chapelGreen,
                      label: l10n.mobileSettingsWidgetPaletteChapelGreen,
                    ),
                    ChapelOption(
                      value: WidgetPalette.warmPaper,
                      label: l10n.mobileSettingsWidgetPaletteWarmPaper,
                    ),
                    ChapelOption(
                      value: WidgetPalette.systemAuto,
                      label: l10n.mobileSettingsWidgetPaletteAuto,
                    ),
                  ],
                  selected: mobileUx.widgetPalette,
                  onSelected: (p) => ref.read(mobileUxProvider.notifier).setWidgetPalette(p),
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
                  icon: Icons.save_outlined,
                  onPressed: _openBackupSheet,
                ),
                const SizedBox(height: 12),
                ChapelSecondaryButton(
                  label: l10n.mobileImportAction,
                  icon: Icons.restore_outlined,
                  onPressed: _importBackup,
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

          // Offline readiness — what keeps working with no connection.
          ChapelEyebrow(l10n.mobileSettingsOfflineTitle),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.mobileSettingsLiturgyWeeklyStatus(
                    syncState.cachedWindowDays,
                    syncState.windowDays,
                  ),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  syncState.lastSyncAt != null
                      ? l10n.mobileSettingsLiturgyLastSync(
                          _formatSyncTimestamp(syncState.lastSyncAt!),
                        )
                      : l10n.mobileSettingsLiturgyNeverSynced,
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.mobileSettingsLiturgySyncHint,
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 16),
                ChapelSecondaryButton(
                  label: syncState.isSyncing
                      ? l10n.mobileSettingsLiturgySyncing
                      : l10n.mobileSettingsLiturgySyncAction,
                  icon: Icons.sync_rounded,
                  onPressed: syncState.isSyncing ? null : _syncWeeklyLiturgy,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Institutional, source, feedback & onboarding links — all in-app.
          ChapelPanel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  title: Text(l10n.mobileSettingsReopenWelcome),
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
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (context) => const OpenSourcePage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(l10n.settingsFeedback),
                  trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                  onTap: () => showNativeFeedbackSheet(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Native backup bottom sheet: hands the full JSON export to pure OS file
/// and share APIs (`ACTION_CREATE_DOCUMENT` / `UIDocumentPickerViewController`
/// and `FileProvider` + `ACTION_SEND` / `UIActivityViewController`). No
/// clipboard writes, no browser "download" dialog.
class _BackupSheet extends ConsumerWidget {
  const _BackupSheet({required this.rootContext});

  /// The Settings tab's context, used to surface the post-action snackbar
  /// after the sheet has already popped.
  final BuildContext rootContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final json = ref.read(dataOwnershipProvider).exportJson();
    final dateKey = getDateKeyInTimeZone(ref.read(clockProvider)());
    final filename = 'evangelizae-dados-$dateKey.json';

    Future<void> save() async {
      final saved = await ref.read(mobileUxPlatformProvider).saveJsonExport(
            filename: filename,
            content: json,
          );
      if (!context.mounted) return;
      Navigator.of(context).pop();
      if (saved && rootContext.mounted) {
        ScaffoldMessenger.of(rootContext).showSnackBar(
          SnackBar(content: Text(l10n.mobileExportSavedSnack)),
        );
      }
    }

    Future<void> share() async {
      await ref.read(mobileUxPlatformProvider).shareJsonExport(
            filename: filename,
            content: json,
          );
      if (context.mounted) Navigator.of(context).pop();
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.rule,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(l10n.mobileExportSheetTitle, style: textTheme.headlineMedium)),
              IconButton(
                tooltip: l10n.commonClose,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: tokens.mutedInk),
              ),
            ],
          ),
          Text(
            l10n.mobileExportSheetBody,
            style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 20),
          ChapelPrimaryButton(
            label: l10n.mobileExportSaveFile,
            icon: Icons.save_outlined,
            onPressed: save,
          ),
          const SizedBox(height: 12),
          ChapelSecondaryButton(
            label: l10n.mobileExportShareAction,
            icon: Icons.ios_share_outlined,
            onPressed: share,
          ),
        ],
      ),
    );
  }
}
