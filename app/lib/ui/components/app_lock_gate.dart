import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme/clutch_theme.dart';

/// Wraps the app root so nothing is shown until [ClutchRepository.unlock]
/// succeeds whenever [ClutchRepository.appLockEnabled] is true — on cold start
/// and whenever the app returns from the background after [relockAfter].
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
    this.relockAfter = const Duration(seconds: 30),
  });

  final Widget child;
  final Duration relockAfter;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _checking = true;
  bool _locked = false;
  bool _unlocking = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_checkAndPrompt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = ref.read(clockProvider)();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pausedAt ??= now;
    } else if (state == AppLifecycleState.resumed) {
      final paused = _pausedAt;
      _pausedAt = null;
      if (paused != null && now.difference(paused) >= widget.relockAfter) {
        _checkAndPrompt();
      }
    }
  }

  Future<void> _checkAndPrompt() async {
    final repo = ref.read(clutchRepositoryProvider);
    final enabled = await repo.appLockEnabled();
    if (!mounted) return;
    if (!enabled) {
      setState(() {
        _checking = false;
        _locked = false;
      });
      return;
    }
    setState(() {
      _checking = false;
      _locked = true;
    });
    await _attemptUnlock();
  }

  Future<void> _attemptUnlock() async {
    if (_unlocking) return;
    setState(() => _unlocking = true);
    try {
      final ok = await ref.read(clutchRepositoryProvider).unlock();
      if (!mounted) return;
      setState(() {
        _unlocking = false;
        _locked = !ok;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _unlocking = false;
        _locked = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        backgroundColor: context.colors.background,
        body: const SizedBox.shrink(),
      );
    }
    if (_locked) {
      final colors = context.colors;
      final type = context.type;
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Space.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text('Clutch is locked', style: type.title),
                const SizedBox(height: Space.tight),
                Text(
                  'Unlock with your fingerprint, face, or screen lock to view your cards and spend.',
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
                const SizedBox(height: Space.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _unlocking ? null : _attemptUnlock,
                    child: _unlocking
                        ? SizedBox(
                            width: Space.screen,
                            height: Space.screen,
                            child: CircularProgressIndicator(
                              strokeWidth: Space.xxs,
                              color: colors.onPrimary,
                            ),
                          )
                        : const Text('Unlock Clutch'),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }
    return widget.child;
  }
}
