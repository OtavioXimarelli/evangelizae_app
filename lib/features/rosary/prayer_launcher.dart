import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'rosary_prayer_screen.dart';

/// Centralized one-tap prayer entry: resumes the exact active step when a
/// session is in progress, otherwise starts the preferred devotion. Used by
/// Sanctuary and `evangelizae://pray`.
class PrayerLauncher {
  const PrayerLauncher._();

  static void launch(BuildContext context, [WidgetRef? ref]) {
    final container = ref != null
        ? null
        : ProviderScope.containerOf(context);
    PrayerSessionState session;
    MobileUxPreferences mobileUx;
    if (ref != null) {
      session = ref.read(prayerSessionProvider);
      mobileUx = ref.read(mobileUxProvider);
    } else {
      session = container!.read(prayerSessionProvider);
      mobileUx = container.read(mobileUxProvider);
    }
    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    if (!hasInProgress) {
      final preferred = mobileUx.preferredDevotion;
      if (ref != null) {
        ref.read(prayerSessionProvider.notifier).start(devotion: preferred);
      } else {
        container!.read(prayerSessionProvider.notifier).start(devotion: preferred);
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
    );
  }
}

void launchPrayer(BuildContext context, WidgetRef ref) => PrayerLauncher.launch(context, ref);

Future<void> startOrResumePrayer(BuildContext context, WidgetRef ref) async {
  PrayerLauncher.launch(context, ref);
}