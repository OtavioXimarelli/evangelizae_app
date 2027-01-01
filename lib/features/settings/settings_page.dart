import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../onboarding/rive_onboarding_page.dart';
import '../shared/chapel_page_scaffold.dart';
import 'info_pages.dart';
import 'widgets/widget_palette_preview.dart';

/// Settings tab: reading comfort (with live preview), theme, prayer window,
/// optional name, internal & OS daily reminder, feather-light haptics (off by
/// default), native JSON file backup (save/share/restore), offline readiness,
/// complete local-data deletion, and mission/privacy/open-source/feedback —
/// all 100% in-app, zero browser redirects.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _nameController;
  late final Future<String> _appVersionFuture;
  bool _osReminderDenied = false;
  bool _canPinWidgets = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: ref.read(preferencesProvider).firstName,
    );
    _appVersionFuture = ref.read(mobileUxPlatformProvider).getAppVersion();
    _loadCanPinWidgets();
  }

  Future<void> _loadCanPinWidgets() async {
    final supported = await ref.read(mobileUxPlatformProvider).canPinWidgets();
    if (!mounted) return;
    setState(() => _canPinWidgets = supported);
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
    if (enabled) {
      final accepted = await showNotificationPrePromptSheet(context);
      if (!accepted || !mounted) return;
    }
    final success = await ref.read(mobileUxProvider.notifier).toggleOsReminder(
          enabled: enabled,
          reminderTime: reminderTime,
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        );
    if (!mounted) return;
    if (enabled && !success) {
      setState(() => _osReminderDenied = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileOsReminderDenied)),
      );
    } else if (!enabled || success) {
      setState(() => _osReminderDenied = false);
    }
  }

  /// Opens the native backup bottom sheet: pure OS file/share APIs, no
  /// clipboard dump, no browser download dialog.
  Future<void> _openBackupSheet() {
    final l10n = AppLocalizations.of(context);
    return showChapelSheet<void>(
      context: context,
      title: l10n.mobileExportSheetTitle,
      subtitle: l10n.mobileExportSheetBody,
      keyboardAware: false,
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
    final step1 = await showChapelConfirm(
      context: context,
      title: l10n.settingsClear,
      body: l10n.settingsClearStep1List,
      confirmLabel: l10n.settingsClearStep1Continue,
      cancelLabel: l10n.commonCancel,
      isDestructive: true,
    );
    if (step1 != true || !mounted) return;

    final step2 = await showChapelSheet<bool>(
      context: context,
      title: l10n.settingsClearStep2Title,
      subtitle: l10n.settingsClearStep2Body,
      keyboardAware: true,
      builder: (_) => const _ConfirmEraseSheet(),
    );
    if (step2 != true || !mounted) return;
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
      scrollController: widget.scrollController,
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

          // 1. Perfil
          ChapelEyebrow(l10n.settingsSectionProfile, header: true),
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
                  semanticLabel: l10n.onboardingWindowLabel,
                  options: [
                    ChapelOption(value: PrayerWindow.morning, label: l10n.onboardingMorning),
                    ChapelOption(value: PrayerWindow.afternoon, label: l10n.onboardingAfternoon),
                    ChapelOption(value: PrayerWindow.evening, label: l10n.onboardingEvening),
                  ],
                  selected: preferences.prayerWindow,
                  onSelected: notifier.setPrayerWindow,
                ),
                const SizedBox(height: 20),
                Text(l10n.mobileOnboardingFamiliarityLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<PrayerFamiliarity>(
                  semanticLabel: l10n.mobileOnboardingFamiliarityLabel,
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
                Text(l10n.mobileOnboardingDevotionLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<DevotionType>(
                  semanticLabel: l10n.mobileOnboardingDevotionLabel,
                  options: [
                    ChapelOption(value: DevotionType.rosario, label: l10n.rosaryDevotionRosario),
                    ChapelOption(value: DevotionType.saoJose, label: l10n.rosaryDevotionSaoJose),
                    ChapelOption(value: DevotionType.lagrimas, label: l10n.rosaryDevotionLagrimas),
                  ],
                  selected: mobileUx.preferredDevotion,
                  onSelected: (d) =>
                      ref.read(mobileUxProvider.notifier).setPreferredDevotion(d),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // 2. Oração
          ChapelEyebrow(l10n.settingsSectionPrayer, header: true),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  hint: l10n.mobileHapticsHint,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.mobileHapticsLabel, style: textTheme.titleMedium),
                      subtitle: Text(l10n.mobileHapticsHint, style: textTheme.bodySmall),
                      value: mobileUx.hapticsEnabled,
                      onChanged: (value) => ref.read(mobileUxProvider.notifier).setHapticsEnabled(value),
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  hint: l10n.settingsTimeHint,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.settingsReminderEnabled, style: textTheme.titleMedium),
                      subtitle: Text(l10n.settingsTimeHint, style: textTheme.bodySmall),
                      value: preferences.reminderEnabled,
                      onChanged: notifier.setReminderEnabled,
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  hint: l10n.mobileOsReminderHint,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.mobileOsReminderEnabled, style: textTheme.titleMedium),
                      subtitle: Text(l10n.mobileOsReminderHint, style: textTheme.bodySmall),
                      value: mobileUx.osReminderEnabled,
                      onChanged: (value) => _toggleOsReminder(value, preferences.reminderTime),
                    ),
                  ),
                ),
                if (_osReminderDenied && !mobileUx.osReminderEnabled) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.paper,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.danger),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.mobileOsReminderDeniedInline,
                          style: textTheme.bodySmall?.copyWith(color: tokens.danger),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: tokens.ink,
                            side: BorderSide(color: tokens.rule),
                          ),
                          icon: const Icon(Icons.notifications_outlined, size: 18),
                          onPressed: () =>
                              ref.read(mobileUxPlatformProvider).openNotificationSettings(),
                          label: Text(l10n.mobileOsReminderOpenSettings),
                        ),
                      ],
                    ),
                  ),
                ],
                if (preferences.reminderEnabled || mobileUx.osReminderEnabled)
                  ListTile(
                    minTileHeight: 56,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingsTimeLabel, style: textTheme.bodyMedium),
                    trailing: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(72, 48)),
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
                  semanticLabel: l10n.settingsReaderLabel,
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
              ],
            ),
          ),

          const SizedBox(height: 28),

          // 3. Aparência
          ChapelEyebrow(l10n.settingsSectionAppearance, header: true),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.settingsThemeLabel, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                ChapelOptionGroup<ThemePreference>(
                  semanticLabel: l10n.settingsThemeLabel,
                  options: [
                    ChapelOption(value: ThemePreference.system, label: l10n.settingsThemeSystem),
                    ChapelOption(value: ThemePreference.light, label: l10n.settingsThemeLight),
                    ChapelOption(value: ThemePreference.dark, label: l10n.settingsThemeDark),
                  ],
                  selected: preferences.theme,
                  onSelected: notifier.setTheme,
                ),
                const SizedBox(height: 20),
                Text(l10n.mobileSettingsWidgetPaletteLabel, style: textTheme.titleMedium),
                const SizedBox(height: 8),
                ChapelOptionGroup<WidgetPalette>(
                  semanticLabel: l10n.mobileSettingsWidgetPaletteLabel,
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
                const SizedBox(height: 14),
                const WidgetPalettePreview(),
                if (_canPinWidgets) ...[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => showPinWidgetSheet(
                      context: context,
                      onPin: (kind) async {
                        final requested =
                            await ref.read(mobileUxPlatformProvider).requestPinWidget(kind);
                        if (!context.mounted) return requested;
                        if (!requested) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Seu launcher não permitiu adicionar o widget automaticamente.',
                              ),
                            ),
                          );
                        }
                        return requested;
                      },
                    ),
                    icon: const Icon(Icons.widgets_outlined, size: 18),
                    label: const Text('Adicionar widget à tela inicial'),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 28),

          // 4. Dados
          ChapelEyebrow(l10n.settingsSectionData, header: true),
          const SizedBox(height: 12),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: ChapelSecondaryButton(
                    label: l10n.settingsExport,
                    icon: Icons.save_outlined,
                    onPressed: _openBackupSheet,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: ChapelSecondaryButton(
                    label: l10n.mobileImportAction,
                    icon: Icons.restore_outlined,
                    onPressed: _importBackup,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: ChapelRuleOrnament(),
                ),
                Text(
                  l10n.mobileSettingsOfflineTitle,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.mobileSettingsLiturgyWeeklyStatus(
                    syncState.cachedWindowDays,
                    syncState.windowDays,
                  ),
                  style: textTheme.bodyMedium,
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
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: ChapelSecondaryButton(
                    label: syncState.isSyncing
                        ? l10n.mobileSettingsLiturgySyncing
                        : l10n.mobileSettingsLiturgySyncAction,
                    icon: Icons.sync_rounded,
                    onPressed: syncState.isSyncing ? null : _syncWeeklyLiturgy,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: ChapelRuleOrnament(),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: ChapelSecondaryButton(
                    label: l10n.settingsClear,
                    destructive: true,
                    onPressed: _confirmDeleteAll,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // 5. Sobre
          ChapelEyebrow(l10n.settingsSectionAbout, header: true),
          const SizedBox(height: 12),
          ChapelPanel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                Semantics(
                  button: true,
                  label: l10n.navigationAbout,
                  child: ListTile(
                    minTileHeight: 56,
                    title: Text(l10n.navigationAbout),
                    trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (context) => const AboutPage()),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  button: true,
                  label: l10n.settingsPrivacyLink,
                  child: ListTile(
                    minTileHeight: 56,
                    title: Text(l10n.settingsPrivacyLink),
                    trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (context) => const PrivacyPage()),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  button: true,
                  label: l10n.navigationSource,
                  child: ListTile(
                    minTileHeight: 56,
                    title: Text(l10n.navigationSource),
                    trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (context) => const OpenSourcePage()),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  button: true,
                  label: l10n.settingsFeedback,
                  child: ListTile(
                    minTileHeight: 56,
                    title: Text(l10n.settingsFeedback),
                    trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                    onTap: () => showNativeFeedbackSheet(context),
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  button: true,
                  label: l10n.mobileSettingsReopenWelcome,
                  child: ListTile(
                    minTileHeight: 56,
                    title: Text(l10n.mobileSettingsReopenWelcome),
                    trailing: Icon(Icons.chevron_right, color: tokens.mutedInk),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) =>
                            const RiveOnboardingPage(isPreviewFromSettings: true),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Semantics(
                  button: true,
                  label: l10n.onboardingRedoAction,
                  child: ListTile(
                    minTileHeight: 56,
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
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<String>(
            future: _appVersionFuture,
            builder: (context, snapshot) {
              final version = snapshot.data;
              if (version == null || version.isEmpty) {
                return const SizedBox.shrink();
              }
              return Center(
                child: Text(
                  l10n.settingsAppVersionLabel(version),
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ConfirmEraseSheet extends StatefulWidget {
  const _ConfirmEraseSheet();

  @override
  State<_ConfirmEraseSheet> createState() => _ConfirmEraseSheetState();
}

class _ConfirmEraseSheetState extends State<_ConfirmEraseSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final matches =
        _controller.text.trim().toUpperCase() == l10n.settingsClearConfirmKeyword.toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          autofocus: false,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: l10n.settingsClearStep2Hint,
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
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: tokens.danger,
            foregroundColor: tokens.paper,
          ),
          onPressed: matches ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.settingsClearAction),
        ),
        const SizedBox(height: 10),
        ChapelSecondaryButton(
          label: l10n.commonCancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
    );
  }
}
