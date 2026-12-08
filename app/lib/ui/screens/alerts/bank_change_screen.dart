import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../format.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Bank change screen: prices a bank rule change in ₹/year for the user's own
/// spend, shows the exact rule diff, and lists concrete next steps.
class BankChangeScreen extends ConsumerStatefulWidget {
  const BankChangeScreen({super.key, required this.changeId});

  final String changeId;

  @override
  ConsumerState<BankChangeScreen> createState() => _BankChangeScreenState();
}

class _BankChangeScreenState extends ConsumerState<BankChangeScreen> {
  BankChange? _change;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final data = await ref
          .read(clutchRepositoryProvider)
          .bankChange(widget.changeId);
      if (!mounted) return;
      setState(() {
        _change = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load this rule change.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final type = context.type;
    final change = _change;

    return Scaffold(
      appBar: AppBar(title: const Text('Bank rule change')),
      body: _loading
          ? const SizedBox.shrink()
          : _error != null || change == null
          ? Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Text(_error ?? 'Not found.', style: type.body),
            )
          : ListView(
              padding: const EdgeInsets.only(
                top: Space.tight,
                bottom: Space.xl,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(Radii.surface),
                      border: Border.all(
                        color: colors.hairline,
                        width: Space.hairline,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.screen),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${change.cardLabel} · Effective ${shortDate(change.effectiveOn)}',
                            style: type.caption,
                          ),
                          const SizedBox(height: Space.tight),
                          if (change.impactPaisePerYear >= 0)
                            Money(
                              -change.impactPaisePerYear,
                              role: MoneyRole.hero,
                              tone: MoneyTone.negative,
                              suffix: 'a year',
                              textAlign: TextAlign.start,
                            )
                          else
                            Money(
                              change.impactPaisePerYear.abs(),
                              role: MoneyRole.hero,
                              tone: MoneyTone.positive,
                              signed: true,
                              suffix: 'a year',
                              textAlign: TextAlign.start,
                            ),
                          const SizedBox(height: Space.item),
                          Text(change.headline, style: type.bodyStrong),
                          const SizedBox(height: Space.xs),
                          Text(change.basis, style: type.caption),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.section),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Text('What changed', style: type.section),
                ),
                const SizedBox(height: Space.tight),
                const Divider(),
                for (final diff in change.diffs) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                      vertical: Space.item,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(diff.label, style: type.body)),
                        Text(
                          '${diff.before} → ${diff.after}',
                          style: type.bodyStrong,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
                const SizedBox(height: Space.section),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                  child: Text('What you can do', style: type.section),
                ),
                const SizedBox(height: Space.tight),
                const Divider(),
                for (final action in change.actions) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.screen,
                      vertical: Space.item,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(action.title, style: type.bodyStrong),
                              const SizedBox(height: Space.xxs),
                              Text(action.caption, style: type.caption),
                            ],
                          ),
                        ),
                        if (action.savesPaisePerYear != null) ...[
                          const SizedBox(width: Space.md),
                          Money(
                            action.savesPaisePerYear!,
                            role: MoneyRole.bodyStrong,
                            tone: MoneyTone.positive,
                            signed: true,
                            suffix: '/yr',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(),
                ],
                Padding(
                  padding: const EdgeInsets.all(Space.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        checkedAgo(change.verifiedAt, now),
                        style: type.caption,
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        sourceLabel(change.sourceUrl),
                        style: type.caption.copyWith(color: colors.ink),
                      ),
                      const SizedBox(height: Space.tight),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => openBankLink(
                          context,
                          ref.read(clutchRepositoryProvider),
                          change.sourceUrl,
                        ),
                        child: const Text("Read it on the bank's site"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
