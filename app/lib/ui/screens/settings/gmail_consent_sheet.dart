import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Opens the Gmail consent sheet (Settings → Data sources & Onboarding).
/// Returns true if [ClutchRepository.connectGmail] succeeded, false otherwise.
Future<bool> showGmailConsentSheet(BuildContext context, WidgetRef ref) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _GmailConsentSheet(),
  );
  return result == true;
}

class _GmailConsentSheet extends ConsumerStatefulWidget {
  const _GmailConsentSheet();

  @override
  ConsumerState<_GmailConsentSheet> createState() => _GmailConsentSheetState();
}

class _GmailConsentSheetState extends ConsumerState<_GmailConsentSheet> {
  bool _connecting = false;
  String? _error;

  Future<void> _connect() async {
    if (_connecting) return;
    setState(() {
      _connecting = true;
      _error = null;
    });
    var ok = false;
    try {
      ok = await ref.read(clutchRepositoryProvider).connectGmail();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      ref.invalidate(dataSourcesProvider);
      ref.invalidate(smallPaymentsNoticeProvider);
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _connecting = false;
      _error = "Couldn't connect Gmail. During the beta, only testers added by the Clutch team can connect it.";
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          Space.xs,
          Space.screen,
          Space.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Read bank emails from Gmail', style: type.title),
                ),
                IconButton(
                  onPressed: _connecting
                      ? null
                      : () => Navigator.of(context).maybePop(false),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            if (_connecting) ...[
              const SizedBox(height: Space.lg),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: Space.md),
              Center(
                child: Text(
                  'Reading your bank emails…',
                  style: type.bodyStrong,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Space.xs),
              Center(
                child: Text(
                  'This can take a minute — Clutch reads up to 180 days of bank emails on your phone.',
                  style: type.caption,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: Space.lg),
            ] else ...[
              const SizedBox(height: Space.xs),
              Text(
                'From 1 January, banks may stop sending SMS for payments of ₹500 or less, but they still email you. '
                "Clutch reads only emails from your banks' own addresses, on your phone, to record payments and statements. "
                'Google\'s screen will say "read your email": that is the only permission Google offers for reading email text. '
                "Nothing is sent to us, and the email text isn't kept. You can disconnect any time.",
                style: type.body.copyWith(color: colors.inkSecondary),
              ),
              if (_error != null) ...[
                const SizedBox(height: Space.md),
                Text(
                  _error!,
                  style: type.caption.copyWith(color: colors.negative),
                ),
              ],
              const SizedBox(height: Space.lg),
              FilledButton(onPressed: _connect, child: const Text('Continue')),
              const SizedBox(height: Space.xs),
              Text(
                "Google will warn that the app isn't verified yet. Tap Continue there.",
                style: type.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.tight),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(false),
                child: const Text('Not now'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
