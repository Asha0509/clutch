import 'dart:async';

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
  bool _checkFailed = false;
  bool _locked = false;
  bool _hasUnlockedOnce = false;
  bool _hasPin = false;
  int? _pinLength;
  bool _unlocking = false;
  String? _pinError;
  Duration? _retryIn;
  Timer? _retryTimer;
  DateTime? _pausedAt;
  Future<Duration?>? _pausedBootFuture;

  bool get _covered => _checking || _locked;
  bool get _pinLockedOut => _retryIn != null && _retryIn! > Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_checkAndPrompt);
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _startRetryCountdown(Duration? wait) {
    _retryTimer?.cancel();
    if (wait == null || wait <= Duration.zero) {
      _retryIn = null;
      return;
    }
    _retryIn = wait;
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = (_retryIn ?? Duration.zero) - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        setState(() {
          _retryIn = null;
          _pinError = null;
        });
      } else {
        setState(() => _retryIn = next);
      }
    });
  }

  String _formatRetry(Duration d) {
    final totalSeconds = d.inSeconds.clamp(0, 86400);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final mm = minutes.toString().padLeft(2, '0');
      return '$hours:$mm:$ss';
    }
    return '$minutes:$ss';
  }

  @override
  Future<bool> didPopRoute() async {
    // Intercept the system back button while covered so it never pops a page
    // underneath (e.g. when AppLockGate sits in MaterialApp.router.builder).
    if (_covered) return true;
    return false;
  }

  Future<Duration?> _readSinceBoot() async {
    try {
      return await ref.read(clutchRepositoryProvider).sinceBoot();
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkBootAndMaybeRelock(
    Future<Duration?>? pausedBootFuture,
  ) async {
    final pausedBoot = pausedBootFuture == null ? null : await pausedBootFuture;
    final resumedBoot = await _readSinceBoot();
    if (!mounted) return;
    if (pausedBoot == null ||
        resumedBoot == null ||
        resumedBoot < pausedBoot ||
        resumedBoot - pausedBoot >= widget.relockAfter) {
      await _checkAndPrompt();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = ref.read(clockProvider)();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_pausedAt == null) {
        _pausedAt = now;
        _pausedBootFuture = _readSinceBoot();
      }
    } else if (state == AppLifecycleState.resumed) {
      final paused = _pausedAt;
      final pausedBootFuture = _pausedBootFuture;
      _pausedAt = null;
      _pausedBootFuture = null;
      if (paused != null) {
        final wallDiff = now.difference(paused);
        if (wallDiff.isNegative || wallDiff >= widget.relockAfter) {
          _checkAndPrompt();
        } else {
          _checkBootAndMaybeRelock(pausedBootFuture);
        }
      }
    }
  }

  Future<void> _checkAndPrompt() async {
    // Cover the screen immediately and dismiss any open keyboard before any
    // async DB read.
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_checking || _checkFailed) {
      setState(() {
        _checking = true;
        _checkFailed = false;
      });
    }
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final enabled = await repo.appLockEnabled();
      final hasPin = await repo.hasPin();
      final rawPinLength = hasPin ? await repo.pinLength() : null;
      final pinLength =
          (rawPinLength != null && rawPinLength >= 4 && rawPinLength <= 6)
          ? rawPinLength
          : null;
      final retryIn = hasPin ? await repo.pinRetryIn() : null;
      if (!mounted) return;
      if (!enabled && !hasPin) {
        _retryTimer?.cancel();
        setState(() {
          _checking = false;
          _checkFailed = false;
          _locked = false;
          _hasUnlockedOnce = true;
          _hasPin = false;
          _pinLength = null;
          _retryIn = null;
        });
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _checking = false;
        _checkFailed = false;
        _locked = true;
        _hasPin = hasPin;
        _pinLength = pinLength;
        _pin = '';
        _pinError = null;
        _startRetryCountdown(retryIn);
      });
      if (enabled) {
        await _attemptUnlock();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = true;
        _checkFailed = true;
      });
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
      if (ok) _retryTimer?.cancel();
      setState(() {
        _unlocking = false;
        _locked = !ok;
        if (ok) {
          _hasUnlockedOnce = true;
          _retryIn = null;
        }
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
    final maxLen = _pinLength ?? 6;
    if (_unlocking || _pinLockedOut || _pin.length >= maxLen) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += digit;
      _pinError = null;
    });
    if (_pinLength != null && _pin.length == _pinLength) {
      unawaited(_attemptPinUnlock());
    }
  }

  void _backspace() {
    if (_unlocking || _pinLockedOut || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _pinError = null;
    });
  }

  Future<void> _attemptPinUnlock() async {
    final pin = _pin.trim();
    if (pin.length < 4 || _unlocking || _pinLockedOut) return;
    setState(() {
      _unlocking = true;
      _pinError = null;
    });
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final ok = await repo.unlockWithPin(pin);
      if (!mounted) return;
      if (ok) {
        _retryTimer?.cancel();
        setState(() {
          _pin = '';
          _retryIn = null;
          _unlocking = false;
          _locked = false;
          _hasUnlockedOnce = true;
        });
      } else {
        HapticFeedback.vibrate();
        final retryIn = await repo.pinRetryIn();
        if (!mounted) return;
        setState(() {
          _pin = '';
          _unlocking = false;
          _startRetryCountdown(retryIn);
          _pinError = _pinLockedOut ? null : 'Incorrect PIN. Try again.';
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
                      ? Semantics(
                          label: tooltip ?? label,
                          child: Icon(
                            icon,
                            color: onTap == null
                                ? colors.inkTertiary
                                : colors.ink,
                          ),
                        )
                      : Text(
                          label,
                          style: type.title.copyWith(
                            color: onTap == null
                                ? colors.inkTertiary
                                : colors.ink,
                          ),
                        ),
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
                  onTap: _unlocking || _pinLockedOut
                      ? null
                      : () => _appendDigit(d),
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
              onTap: _unlocking || _pinLockedOut
                  ? null
                  : () => _appendDigit('0'),
            ),
            keyButton(
              label: '⌫',
              icon: ClutchIcons.arrowBack,
              tooltip: 'Backspace',
              onTap: _unlocking || _pinLockedOut || _pin.isEmpty
                  ? null
                  : _backspace,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final useDark = switch (themeMode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system => platformDark,
    };
    final activeTheme = useDark ? ClutchTheme.dark : ClutchTheme.light;

    Widget wrap(Widget content) => Theme(
      data: activeTheme,
      child: BrandSplashOverlay(child: content),
    );

    final covered = _covered;

    Widget? cover;
    if (_checking) {
      if (_checkFailed) {
        final colors = activeTheme.extension<ClutchColors>()!;
        final type = activeTheme.extension<ClutchType>()!;
        cover = Scaffold(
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
                  Text("Couldn't check app lock", style: type.title),
                  const SizedBox(height: Space.tight),
                  Text(
                    'Clutch stayed covered to protect your data.',
                    style: type.body.copyWith(color: colors.inkSecondary),
                  ),
                  const SizedBox(height: Space.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _checkAndPrompt,
                      child: const Text('Try again'),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        );
      } else {
        cover = Scaffold(
          backgroundColor: activeTheme.scaffoldBackgroundColor,
          body: const SizedBox.shrink(),
        );
      }
    } else if (_locked) {
      final colors = activeTheme.extension<ClutchColors>()!;
      final type = activeTheme.extension<ClutchType>()!;
      cover = Scaffold(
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
                  SizedBox(
                    height: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (
                          var i = 0;
                          i < (_pinLength ?? _pin.length);
                          i++
                        ) ...[
                          AnimatedContainer(
                            key: ValueKey('pin-dot-$i'),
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
                  ),
                  if (_pinLockedOut) ...[
                    const SizedBox(height: Space.tight),
                    Center(
                      child: Text(
                        'Too many tries. Try again in ${_formatRetry(_retryIn!)}',
                        style: type.caption.copyWith(color: colors.negative),
                      ),
                    ),
                  ] else if (_pinError != null) ...[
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
                  if (_pinLength == null) ...[
                    const SizedBox(height: Space.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed:
                            _unlocking || _pinLockedOut || _pin.length < 4
                            ? null
                            : _attemptPinUnlock,
                        child: const Text('Unlock with PIN'),
                      ),
                    ),
                  ],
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

    return wrap(
      Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: covered,
            child: TickerMode(
              enabled: !covered,
              child: ExcludeFocus(
                excluding: covered,
                child: _hasUnlockedOnce
                    ? widget.child
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          if (cover != null) PopScope(canPop: false, child: cover),
        ],
      ),
    );
  }
}
