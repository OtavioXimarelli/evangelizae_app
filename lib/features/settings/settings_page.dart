import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../shared/chapel_page_scaffold.dart';

/// Phase-0 Settings tab: the honest shell. The real screen (Phase 3)
/// carries reading comfort, theme, prayer window, JSON export, and total
/// local-data deletion — all tested in CI.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChapelPageScaffold(
      eyebrow: l10n.settingsEyebrow,
      title: l10n.settingsTitle,
      body: Text(l10n.settingsSubtitle, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
