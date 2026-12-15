import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../platform/mobile_ux_platform.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../shared/chapel_page_scaffold.dart';

const String publicRepositoryIdentifier = 'github.com/OtavioXimarelli/evangelizae_app';

/// Mission / institutional page ("A missão").
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isOnboarded = ref.watch(preferencesProvider.select((p) => p.onboardedAt != null));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationAbout)),
      body: ChapelPageScaffold(
        eyebrow: l10n.aboutEyebrow,
        title: l10n.aboutTitle,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: EvangelizaeMark(
                size: 56,
                semanticLabel: l10n.brandAriaLabel,
              ),
            ),
            const SizedBox(height: 20),
            Text(l10n.aboutIntro, style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk)),
            const SizedBox(height: 16),
            Text(
              '${l10n.aboutMottoTruth} · ${l10n.aboutMottoCommunion} · ${l10n.aboutMottoMission}',
              style: textTheme.labelSmall?.copyWith(color: tokens.seasonAccent),
            ),
            const SizedBox(height: 24),
            _InfoSection(title: l10n.aboutTruthTitle, body: l10n.aboutTruthBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutSilenceTitle, body: l10n.aboutSilenceBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutCommunionTitle, body: l10n.aboutCommunionBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutGiftTitle, body: l10n.aboutGiftBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutRoadmapTitle, body: l10n.aboutRoadmapBody),
            if (!isOnboarded) ...[
              const SizedBox(height: 28),
              ChapelPrimaryButton(
                label: l10n.aboutAction,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (routeContext) => OnboardingPage(
                        onFinished: () {
                          if (Navigator.of(routeContext).canPop()) {
                            Navigator.of(routeContext).pop();
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Native mobile privacy posture page ("Privacidade"), free of browser/cookie jargon.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationPrivacy)),
      body: ChapelPageScaffold(
        eyebrow: l10n.privacyEyebrow,
        title: l10n.privacyTitle,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.privacyIntro, style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk)),
            const SizedBox(height: 24),
            _InfoSection(title: l10n.privacyLocalTitle, body: l10n.mobilePrivacyLocalBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.privacyLiturgyTitle, body: l10n.privacyLiturgyBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.privacyTelemetryTitle, body: l10n.privacyTelemetryBody),
          ],
        ),
      ),
    );
  }
}

/// In-app Open Source & Local Architecture screen (replaces browser redirect).
class OpenSourcePage extends ConsumerStatefulWidget {
  const OpenSourcePage({super.key});

  @override
  ConsumerState<OpenSourcePage> createState() => _OpenSourcePageState();
}

class _OpenSourcePageState extends ConsumerState<OpenSourcePage> {
  String _version = '1.0.0+1';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final v = await ref.read(mobileUxPlatformProvider).getAppVersion();
    if (mounted) {
      setState(() => _version = v);
    }
  }

  Future<void> _shareProjectInfo(AppLocalizations l10n) async {
    await ref.read(mobileUxPlatformProvider).shareText(
          subject: 'Evangelizae — ${l10n.navigationSource}',
          text: 'Evangelizae ($_version) — $publicRepositoryIdentifier',
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationSource)),
      body: ChapelPageScaffold(
        eyebrow: l10n.mobileOpenSourceEyebrow,
        title: l10n.mobileOpenSourceTitle,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.mobileOpenSourceBody,
              style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
            ),
            const SizedBox(height: 20),
            _InfoSection(
              title: l10n.mobileOpenSourceArchitectureTitle,
              body: l10n.mobileOpenSourceArchitectureBody,
            ),
            const SizedBox(height: 12),
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.mobileOpenSourceVersionLabel, style: textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(_version, style: textTheme.titleMedium),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  Text(l10n.mobileOpenSourceRepoLabel, style: textTheme.bodySmall),
                  const SizedBox(height: 2),
                  SelectableText(
                    publicRepositoryIdentifier,
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ChapelSecondaryButton(
              label: l10n.mobileOpenSourceShareAction,
              icon: Icons.ios_share_outlined,
              onPressed: () => _shareProjectInfo(l10n),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a 100% native feedback composer bottom sheet that hands off to the
/// OS Mail / Share Sheet without opening any browser or requiring an account.
Future<void> showNativeFeedbackSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    title: l10n.mobileFeedbackSheetTitle,
    subtitle: l10n.mobileFeedbackSheetSubtitle,
    builder: (context) => const _NativeFeedbackSheet(),
  );
}

class _NativeFeedbackSheet extends ConsumerStatefulWidget {
  const _NativeFeedbackSheet();

  @override
  ConsumerState<_NativeFeedbackSheet> createState() => _NativeFeedbackSheetState();
}

class _NativeFeedbackSheetState extends ConsumerState<_NativeFeedbackSheet> {
  int _topicIndex = 0;
  final _controller = TextEditingController();
  DeviceDiagnostics? _diagnostics;
  bool _includeDiagnostics = true;

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    final diag = await ref.read(mobileUxPlatformProvider).getDeviceDiagnostics();
    if (mounted) {
      setState(() => _diagnostics = diag);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations l10n) async {
    final topic = switch (_topicIndex) {
      0 => l10n.mobileFeedbackTopicSuggestion,
      1 => l10n.mobileFeedbackTopicContent,
      _ => l10n.mobileFeedbackTopicBug,
    };
    final platform = ref.read(mobileUxPlatformProvider);
    final rawMessage = _controller.text.trim();
    String body;
    if (_includeDiagnostics) {
      final diag = _diagnostics ?? await platform.getDeviceDiagnostics();
      final diagFooter =
          '— Evangelizae (${diag.appVersion})\n${diag.osVersion} · ${diag.deviceModel}';
      body = rawMessage.isEmpty ? diagFooter : '$rawMessage\n\n$diagFooter';
    } else {
      body = rawMessage.isEmpty ? 'Evangelizae' : rawMessage;
    }

    final sent = await platform.sendNativeFeedback(
      subject: '[Evangelizae · $topic]',
      body: body,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    if (sent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileFeedbackSentSnack)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final diagnostics = _diagnostics;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.mobileFeedbackTopicLabel, style: textTheme.titleMedium),
        const SizedBox(height: 10),
        ChapelOptionGroup<int>(
          options: [
            ChapelOption(value: 0, label: l10n.mobileFeedbackTopicSuggestion),
            ChapelOption(value: 1, label: l10n.mobileFeedbackTopicContent),
            ChapelOption(value: 2, label: l10n.mobileFeedbackTopicBug),
          ],
          selected: _topicIndex,
          onSelected: (value) => setState(() => _topicIndex = value),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          minLines: 3,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: l10n.mobileFeedbackMessagePlaceholder,
            filled: true,
            fillColor: tokens.paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: tokens.rule),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: tokens.rule),
            ),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _includeDiagnostics,
          onChanged: (value) => setState(() => _includeDiagnostics = value ?? false),
          title: Text(l10n.mobileFeedbackIncludeDiagnostics, style: textTheme.bodyMedium),
          subtitle: diagnostics == null
              ? null
              : Text(
                  l10n.mobileFeedbackDiagnosticsPreview(
                    diagnostics.appVersion,
                    diagnostics.osVersion,
                    diagnostics.deviceModel,
                  ),
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
        ),
        const SizedBox(height: 12),
        ChapelPrimaryButton(
          label: l10n.mobileFeedbackSendAction,
          icon: Icons.mail_outline_rounded,
          onPressed: () => _submit(l10n),
        ),
      ],
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: textTheme.titleMedium)),
          const SizedBox(height: 6),
          Text(body, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
