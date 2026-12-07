import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../components/qr_scanner_view.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Scan screen: reads a UPI merchant QR code, resolves it via
/// [ClutchRepository.resolveScan], and opens Pay with the resolved [Merchant].
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({
    super.key,
    this.useStubCamera = false,
    this.onResolved,
    this.onSearchStore,
  });

  final bool useStubCamera;
  final ValueChanged<Merchant>? onResolved;
  final VoidCallback? onSearchStore;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  bool _resolving = false;
  String? _error;

  Future<void> _handleRawQr(String raw) async {
    if (_resolving) return;
    if (!raw.trim().toLowerCase().startsWith('upi://pay')) {
      setState(() {
        _error = "That's not a UPI payment QR code. Scan a UPI QR or search the store.";
      });
      return;
    }
    setState(() {
      _resolving = true;
      _error = null;
    });
    try {
      final repo = ref.read(clutchRepositoryProvider);
      final merchant = await repo.resolveScan(raw);
      if (!mounted) return;
      if (widget.onResolved != null) {
        widget.onResolved!(merchant);
      } else {
        context.go(Routes.pay, extra: merchant);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resolving = false;
        _error = 'Could not read that QR code. Try again or search the store.';
      });
    }
  }

  void _openSearch() {
    if (widget.onSearchStore != null) {
      widget.onSearchStore!();
      return;
    }
    context.go(Routes.stores);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final repo = ref.watch(clutchRepositoryProvider);
    final showSamples = repo.isDemo || kIsWeb || widget.useStubCamera;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan UPI QR')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.screen,
          Space.tight,
          Space.screen,
          Space.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QrScannerView(
                useStub: widget.useStubCamera,
                onDetect: _handleRawQr,
                onPickImage: () =>
                    ref.read(clutchRepositoryProvider).pickImage(),
                onNoQrInImage: () {
                  if (!mounted) return;
                  setState(() => _error = 'No QR code found in that image.');
                },
              ),
            ),
            const SizedBox(height: Space.md),
            Text(
              _resolving
                  ? 'Checking merchant…'
                  : 'Point at a merchant UPI QR code before you pay.',
              style: type.body.copyWith(color: colors.inkSecondary),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            if (showSamples) ...[
              const SizedBox(height: Space.item),
              Wrap(
                spacing: Space.tight,
                runSpacing: Space.tight,
                children: [
                  OutlinedButton(
                    onPressed: _resolving
                        ? null
                        : () => _handleRawQr(
                            'upi://pay?pa=croma.retail@hdfcbank&pn=Croma&am=24999',
                          ),
                    child: const Text('Sample: Croma QR'),
                  ),
                  OutlinedButton(
                    onPressed: _resolving
                        ? null
                        : () => _handleRawQr(
                            'upi://pay?pa=ravi.k@okaxis&pn=Ravi%20Kumar',
                          ),
                    child: const Text('Sample: Personal UPI'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: colors.background,
            border: Border(
              top: BorderSide(color: colors.hairline, width: Space.hairline),
            ),
          ),
          padding: const EdgeInsets.all(Space.md),
          child: OutlinedButton.icon(
            onPressed: _openSearch,
            icon: const Icon(ClutchIcons.search, size: Space.screen),
            label: const Text('Search store instead'),
          ),
        ),
      ),
    );
  }
}
