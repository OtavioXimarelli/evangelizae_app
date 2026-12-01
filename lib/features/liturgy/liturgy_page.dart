import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../shared/chapel_page_scaffold.dart';

/// Phase-0 Liturgy tab: the honest shell. The real screen (Phase 3) loads
/// from the same `evangelizae-v1` API with source, date, freshness, and
/// failure states — cache is always marked as cache, failures as failures.
class LiturgyPage extends StatelessWidget {
  const LiturgyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChapelPageScaffold(
      eyebrow: l10n.liturgyEyebrow,
      title: l10n.liturgyTitle,
      body: Text(l10n.liturgySubtitle, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
