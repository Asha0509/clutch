import 'package:flutter/services.dart';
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
  String _pin = '';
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
      _pin = '';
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

  void _appendDigit(String digit) {
    if (_unlocking || _pin.length >= 6) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += digit;
      _pinError = null;
    });
  }

  void _backspace() {
    if (_unlocking || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _pinError = null;
    });
  }

  Future<void> _attemptPinUnlock() async {
    final pin = _pin.trim();
    if (pin.length < 4 || _unlocking) return;
    setState(() {
      _unlocking = true;
      _pinError = null;
    });
    try {
      final ok = await ref.read(clutchRepositoryProvider).unlockWithPin(pin);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _pin = '';
          _unlocking = false;
          _locked = false;
        });
      } else {
        HapticFeedback.vibrate();
        setState(() {
          _pin = '';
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

  Widget _buildKeypad(ClutchColors colors, ClutchType type) {
    Widget keyButton({
      required String label,
      VoidCallback? onTap,
      IconData? icon,
      String? tooltip,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(Space.xs),
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.control),
              side: BorderSide(color: colors.hairline, width: Space.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 56,
                child: Center(
                  child: icon != null
                      ? Tooltip(
                          message: tooltip ?? label,
                          child: Icon(icon, color: colors.ink),
                        )
                      : Text(label, style: type.title),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            children: [
              for (final d in row)
                keyButton(
                  label: d,
                  onTap: _unlocking ? null : () => _appendDigit(d),
                ),
            ],
          ),
        Row(
          children: [
            keyButton(
              label: 'Bio',
              icon: ClutchIcons.lock,
              tooltip: 'Use biometric / screen lock',
              onTap: _unlocking ? null : _attemptUnlock,
            ),
            keyButton(
              label: '0',
              onTap: _unlocking ? null : () => _appendDigit('0'),
            ),
            keyButton(
              label: '⌫',
              icon: ClutchIcons.arrowBack,
              tooltip: 'Backspace',
              onTap: _unlocking || _pin.isEmpty ? null : _backspace,
            ),
          ],
        ),
      ],
    );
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
                  const SizedBox(height: Space.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 6; i++) ...[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: i < _pin.length ? 14 : 12,
                          height: i < _pin.length ? 14 : 12,
                          margin: const EdgeInsets.symmetric(
                            horizontal: Space.tight,
                          ),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length
                                ? colors.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: _pinError != null
                                  ? colors.negative
                                  : colors.inkSecondary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_pinError != null) ...[
                    const SizedBox(height: Space.tight),
                    Center(
                      child: Text(
                        _pinError!,
                        style: type.caption.copyWith(color: colors.negative),
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.md),
                  _buildKeypad(colors, type),
                  const SizedBox(height: Space.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _unlocking || _pin.length < 4
                          ? null
                          : _attemptPinUnlock,
                      child: const Text('Unlock with PIN'),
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
