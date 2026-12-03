import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme/clutch_theme.dart';
import 'brand_logo.dart';

/// Wraps the app root so nothing is shown until [ClutchRepository.unlock] or
/// [ClutchRepository.unlockWithPin] succeeds whenever
/// [ClutchRepository.appLockEnabled] or [ClutchRepository.hasPin] is true —
/// on cold start and whenever the app returns from the background after
/// [relockAfter].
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
  final TextEditingController _pinController = TextEditingController();
  bool _checking = true;
  bool _locked = false;
  bool _hasPin = false;
  bool _unlocking = false;
  String? _pinError;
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
    _pinController.dispose();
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
    final hasPin = await repo.hasPin();
    if (!mounted) return;
    if (!enabled && !hasPin) {
      setState(() {
        _checking = false;
        _locked = false;
        _hasPin = false;
      });
      return;
    }
    setState(() {
      _checking = false;
      _locked = true;
      _hasPin = hasPin;
      _pinError = null;
    });
    if (enabled) {
      await _attemptUnlock();
    }
  }

  Future<void> _attemptUnlock() async {
    if (_unlocking) return;
    setState(() {
      _unlocking = true;
      _pinError = null;
    });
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

  Future<void> _attemptPinUnlock() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty || _unlocking) return;
    setState(() {
      _unlocking = true;
      _pinError = null;
    });
    try {
      final ok = await ref.read(clutchRepositoryProvider).unlockWithPin(pin);
      if (!mounted) return;
      if (ok) {
        _pinController.clear();
        setState(() {
          _unlocking = false;
          _locked = false;
        });
      } else {
        setState(() {
          _unlocking = false;
          _pinError = 'Incorrect PIN. Try again.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _unlocking = false;
        _pinError = 'Could not verify PIN. Try again.';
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
                const ClutchBrandWordmark(height: 36),
                const SizedBox(height: Space.lg),
                Text('Clutch is locked', style: type.title),
                const SizedBox(height: Space.tight),
                Text(
                  _hasPin
                      ? 'Enter your Clutch PIN or use your phone screen lock.'
                      : 'Unlock with your fingerprint, face, or screen lock to view your cards and spend.',
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
                if (_hasPin) ...[
                  const SizedBox(height: Space.md),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Clutch PIN',
                      counterText: '',
                      errorText: _pinError,
                    ),
                    onSubmitted: (_) => _attemptPinUnlock(),
                  ),
                  const SizedBox(height: Space.tight),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _unlocking ? null : _attemptPinUnlock,
                      child: const Text('Unlock with PIN'),
                    ),
                  ),
                  const SizedBox(height: Space.tight),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _unlocking ? null : _attemptUnlock,
                      child: const Text('Use biometric / screen lock'),
                    ),
                  ),
                ] else ...[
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
                ],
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
