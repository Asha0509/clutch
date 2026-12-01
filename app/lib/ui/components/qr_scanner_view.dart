import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/clutch_theme.dart';

/// The ONLY widget in `lib/ui` allowed to import `mobile_scanner` (AGENTS.md
/// hard rule 2). On web (Chrome preview) or when [useStub] is true (widget
/// tests), renders a quiet camera placeholder so previews and tests never need
/// camera permissions or platform channels.
class QrScannerView extends StatelessWidget {
  const QrScannerView({
    super.key,
    required this.onDetect,
    this.useStub = false,
  });

  final ValueChanged<String> onDetect;
  final bool useStub;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;

    if (kIsWeb || useStub) {
      return Container(
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.surface),
          border: Border.all(color: colors.hairline, width: Space.hairline),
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
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.surface),
      child: MobileScanner(
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            final raw = barcode.rawValue;
            if (raw != null && raw.isNotEmpty) {
              onDetect(raw);
              break;
            }
          }
        },
      ),
    );
  }
}
