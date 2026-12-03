import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/clutch_theme.dart';

/// The ONLY widget in `lib/ui` allowed to import `mobile_scanner` (AGENTS.md
/// hard rule 2). On web (Chrome preview) or when [useStub] is true (widget
/// tests), renders a quiet camera placeholder so previews and tests never need
/// camera permissions or platform channels.
///
/// Supports torch toggle ([MobileScannerController.toggleTorch]), scanning a
/// QR from a gallery image ([MobileScannerController.analyzeImage]), and a
/// clean corner-bracket viewfinder reticle with haptic lock-on.
class QrScannerView extends StatefulWidget {
  const QrScannerView({
    super.key,
    required this.onDetect,
    this.onPickImage,
    this.onNoQrInImage,
    this.useStub = false,
  });

  final ValueChanged<String> onDetect;
  final Future<String?> Function()? onPickImage;
  final VoidCallback? onNoQrInImage;
  final bool useStub;

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MobileScannerController? _controller;
  AnimationController? _sweepController;
  bool _torchOn = false;
  bool _pickingImage = false;
  bool _emitted = false;

  bool get _isStub => kIsWeb || widget.useStub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_isStub) {
      _controller = MobileScannerController();
      _sweepController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2200),
      )..repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant QrScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _emitted = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _emitted = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sweepController?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    HapticFeedback.selectionClick();
    final controller = _controller;
    if (controller == null) {
      setState(() => _torchOn = !_torchOn);
      return;
    }
    try {
      await controller.toggleTorch();
      if (!mounted) return;
      setState(() => _torchOn = !_torchOn);
    } catch (_) {
      // Device has no torch or camera not ready.
    }
  }

  void _emitDetected(String raw) {
    if (_emitted) return;
    _emitted = true;
    HapticFeedback.mediumImpact();
    widget.onDetect(raw);
  }

  Future<void> _scanFromGallery() async {
    if (_pickingImage || widget.onPickImage == null) return;
    setState(() => _pickingImage = true);
    try {
      final path = await widget.onPickImage!();
      if (!mounted || path == null || path.isEmpty) return;
      final controller = _controller;
      if (controller == null) return;
      final capture = await controller.analyzeImage(path);
      if (!mounted) return;
      String? found;
      if (capture != null) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null && raw.isNotEmpty) {
            found = raw;
            break;
          }
        }
      }
      if (found != null) {
        _emitDetected(found);
      } else {
        widget.onNoQrInImage?.call();
      }
    } catch (_) {
      if (mounted) widget.onNoQrInImage?.call();
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Widget _buildControls(ClutchColors colors) {
    return Positioned(
      left: Space.md,
      right: Space.md,
      bottom: Space.md,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ScannerPillButton(
            icon: _torchOn
                ? ClutchIcons.flashlightOff
                : ClutchIcons.flashlightOn,
            label: _torchOn ? 'Torch on' : 'Torch',
            onPressed: _toggleTorch,
          ),
          if (widget.onPickImage != null) ...[
            const SizedBox(width: Space.item),
            _ScannerPillButton(
              icon: ClutchIcons.photoLibrary,
              label: 'Gallery',
              onPressed: _pickingImage ? null : _scanFromGallery,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    if (_isStub) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(Radii.surface),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(Radii.surface),
                border: Border.all(
                  color: colors.hairline,
                  width: Space.hairline,
                ),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ClutchIcons.qrCodeScanner,
                    size: Space.xl,
                    color: colors.inkSecondary,
                  ),
                  const SizedBox(height: Space.item),
                  Text(
                    'Camera preview runs on Android',
                    style: type.bodyStrong,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    'Use a sample QR below or search for a store.',
                    style: type.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            _buildControls(colors),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.surface),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw != null && raw.isNotEmpty) {
                  _emitDetected(raw);
                  break;
                }
              }
            },
          ),
          if (_sweepController != null)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _sweepController!,
                builder: (context, _) => CustomPaint(
                  painter: _ScannerReticlePainter(
                    progress: _sweepController!.value,
                    accent: colors.brandOrange,
                    frameColor: colors.onBrandOrange,
                  ),
                ),
              ),
            ),
          _buildControls(colors),
        ],
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  const _ScannerReticlePainter({
    required this.progress,
    required this.accent,
    required this.frameColor,
  });

  final double progress;
  final Color accent;
  final Color frameColor;

  @override
  void paint(Canvas canvas, Size size) {
    final boxSide = (size.shortestSide * 0.62).clamp(160.0, 260.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: boxSide,
      height: boxSide,
    );
    const corner = 24.0;
    const radius = 14.0;

    final cornerPaint = Paint()
      ..color = frameColor.withValues(alpha: 0.9)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw four rounded corner brackets.
    final path = Path()
      // Top-left
      ..moveTo(rect.left, rect.top + corner)
      ..lineTo(rect.left, rect.top + radius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + radius, rect.top)
      ..lineTo(rect.left + corner, rect.top)
      // Top-right
      ..moveTo(rect.right - corner, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + radius)
      ..lineTo(rect.right, rect.top + corner)
      // Bottom-right
      ..moveTo(rect.right, rect.bottom - corner)
      ..lineTo(rect.right, rect.bottom - radius)
      ..quadraticBezierTo(
        rect.right,
        rect.bottom,
        rect.right - radius,
        rect.bottom,
      )
      ..lineTo(rect.right - corner, rect.bottom)
      // Bottom-left
      ..moveTo(rect.left + corner, rect.bottom)
      ..lineTo(rect.left + radius, rect.bottom)
      ..quadraticBezierTo(
        rect.left,
        rect.bottom,
        rect.left,
        rect.bottom - radius,
      )
      ..lineTo(rect.left, rect.bottom - corner);

    canvas.drawPath(path, cornerPaint);

    // Subtle animated scan sweep line inside the reticle.
    final y = rect.top + 14 + (rect.height - 28) * progress;
    final sweepPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accent.withValues(alpha: 0),
          accent.withValues(alpha: 0.85),
          accent.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(rect.left + 8, y - 1, rect.width - 16, 2))
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(rect.left + 10, y),
      Offset(rect.right - 10, y),
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerReticlePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _ScannerPillButton extends StatelessWidget {
  const _ScannerPillButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.surface.withValues(alpha: 0.92),
        foregroundColor: colors.ink,
        minimumSize: const Size(Space.touch, Space.touch),
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
      ),
      icon: Icon(icon, size: Space.screen),
      label: Text(label),
    );
  }
}
