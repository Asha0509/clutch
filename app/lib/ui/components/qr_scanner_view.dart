import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/clutch_theme.dart';

/// The ONLY widget in `lib/ui` allowed to import `mobile_scanner` (AGENTS.md
/// hard rule 2). On web (Chrome preview) or when [useStub] is true (widget
/// tests), renders a quiet camera placeholder so previews and tests never need
/// camera permissions or platform channels.
///
/// Supports torch toggle ([MobileScannerController.toggleTorch]) and scanning a
/// QR from a gallery image ([MobileScannerController.analyzeImage]) per SPEC §4.1.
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

class _QrScannerViewState extends State<QrScannerView> {
  MobileScannerController? _controller;
  bool _torchOn = false;
  bool _pickingImage = false;

  bool get _isStub => kIsWeb || widget.useStub;

  @override
  void initState() {
    super.initState();
    if (!_isStub) {
      _controller = MobileScannerController();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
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
        widget.onDetect(found);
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
                  widget.onDetect(raw);
                  break;
                }
              }
            },
          ),
          _buildControls(colors),
        ],
      ),
    );
  }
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
