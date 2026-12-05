import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the quiet prayer options sheet (`rosaryOptionsTitle`): immersive
/// system-bar hiding, optional Do Not Disturb system settings shortcut, and
/// the feather-light haptics toggle (off by default).
Future<void> showRosaryOptionsSheet({
  required BuildContext context,
  required bool immersiveChrome,
  required ValueChanged<bool> onImmersiveChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ChapelTokens.of(context).paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _RosaryOptionsSheet(
      initialImmersive: immersiveChrome,
      onImmersiveChanged: onImmersiveChanged,
    ),
  );
}

class _RosaryOptionsSheet extends ConsumerStatefulWidget {
  const _RosaryOptionsSheet({
    required this.initialImmersive,
    required this.onImmersiveChanged,
  });

  final bool initialImmersive;
  final ValueChanged<bool> onImmersiveChanged;

  @override
  ConsumerState<_RosaryOptionsSheet> createState() => _RosaryOptionsSheetState();
}

class _RosaryOptionsSheetState extends ConsumerState<_RosaryOptionsSheet> {
  late bool _immersive = widget.initialImmersive;
  bool _canOpenDnd = false;
  bool _dndActive = false;

  @override
  void initState() {
    super.initState();
    _loadDndState();
  }

  Future<void> _loadDndState() async {
    final platform = ref.read(mobileUxPlatformProvider);
    final canOpen = await platform.canOpenDndSettings();
    final active = canOpen ? await platform.isDndActive() : false;
    if (!mounted) return;
    setState(() {
      _canOpenDnd = canOpen;
      _dndActive = active;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mobileUx = ref.watch(mobileUxProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.rosaryOptionsTitle, style: textTheme.titleLarge)),
              IconButton(
                tooltip: l10n.commonClose,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: tokens.mutedInk),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ChapelPanel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mobileImmersiveLabel, style: textTheme.titleMedium),
                  value: _immersive,
                  onChanged: (value) {
                    setState(() => _immersive = value);
                    widget.onImmersiveChanged(value);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.mobileHapticsLabel, style: textTheme.titleMedium),
                  subtitle: Text(l10n.mobileHapticsHint, style: textTheme.bodySmall),
                  value: mobileUx.hapticsEnabled,
                  onChanged: (value) => ref.read(mobileUxProvider.notifier).setHapticsEnabled(value),
                ),
                if (_canOpenDnd) ...[
                  const Divider(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _dndActive
                        ? Row(
                            children: [
                              Icon(Icons.notifications_off_outlined, size: 18, color: tokens.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.mobileFocusActiveBadge,
                                  style: textTheme.bodyMedium?.copyWith(color: tokens.success),
                                ),
                              ),
                            ],
                          )
                        : OutlinedButton(
                            onPressed: () async {
                              await ref.read(mobileUxPlatformProvider).openDndSettings();
                              await _loadDndState();
                            },
                            child: Text(l10n.mobileFocusOpenSettings),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
