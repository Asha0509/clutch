import 'package:clutch_contract/clutch_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/clutch_theme.dart';

/// Opens [AddAccountSheet] as a Material 3 modal bottom sheet.
Future<BankAccount?> showAddAccountSheet(
  BuildContext context, {
  required Future<void> Function(BankAccount account) onSave,
}) {
  return showModalBottomSheet<BankAccount>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => AddAccountSheet(onSave: onSave),
  );
}

/// Adds a [BankAccount] (UPI from account, debit card, net banking).
/// Never asks for an account number.
class AddAccountSheet extends StatefulWidget {
  const AddAccountSheet({super.key, required this.onSave});

  final Future<void> Function(BankAccount account) onSave;

  @override
  State<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends State<AddAccountSheet> {
  static const _banks = [
    'HDFC',
    'SBI',
    'ICICI',
    'Axis',
    'Kotak',
    'IDFC FIRST',
    'AU',
    'Other',
  ];

  String _bank = 'HDFC';
  final TextEditingController _label = TextEditingController(
    text: 'HDFC Savings',
  );
  final TextEditingController _accountLast4 = TextEditingController();
  final TextEditingController _debitLast4 = TextEditingController();
  CardNetwork _debitNetwork = CardNetwork.visa;
  bool _upiEnabled = true;
  bool _hasDebitCard = true;
  bool _saving = false;
  String? _error;

  String? _cleanLast4(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    return digits.length <= 4 ? digits : digits.substring(digits.length - 4);
  }

  Future<void> _submit() async {
    final text = _label.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Enter a short label, such as "HDFC Savings".');
      return;
    }
    final acctLast4 = _cleanLast4(_accountLast4.text);
    final debLast4 = _hasDebitCard ? _cleanLast4(_debitLast4.text) : null;
    if (acctLast4 != null && acctLast4.length != 4) {
      setState(() => _error = 'Account last 4 must be 4 digits or left blank.');
      return;
    }
    if (debLast4 != null && debLast4.length != 4) {
      setState(
        () => _error = 'Debit card last 4 must be 4 digits or left blank.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final account = BankAccount(
      id: 'acct-${_bank.toLowerCase().replaceAll(' ', '-')}-${text.hashCode}',
      bank: _bank,
      label: text,
      hasDebitCard: _hasDebitCard,
      upiEnabled: _upiEnabled,
      accountLast4: acctLast4,
      debitLast4: debLast4,
      debitNetwork: _hasDebitCard ? _debitNetwork : null,
    );
    try {
      await widget.onSave(account);
      if (!mounted) return;
      Navigator.of(context).pop(account);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save this account. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _accountLast4.dispose();
    _debitLast4.dispose();
    super.dispose();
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
          MediaQuery.of(context).viewInsets.bottom + Space.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Add bank account', style: type.title)),
                IconButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  icon: const Icon(ClutchIcons.close),
                ),
              ],
            ),
            Text(
              'Used for UPI from bank account, debit card, and net banking comparisons.',
              style: type.caption,
            ),
            const SizedBox(height: Space.md),
            DropdownButtonFormField<String>(
              initialValue: _bank,
              decoration: const InputDecoration(labelText: 'Bank'),
              items: [
                for (final b in _banks)
                  DropdownMenuItem(value: b, child: Text(b)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _bank = v;
                  _label.text = '$v Savings';
                });
              },
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _label,
              decoration: const InputDecoration(
                labelText: 'Account label',
                hintText: 'HDFC Savings',
              ),
            ),
            const SizedBox(height: Space.item),
            TextField(
              controller: _accountLast4,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Account last 4 digits (optional)',
                hintText: '1234 · matches bank SMS only',
                counterText: '',
              ),
            ),
            const SizedBox(height: Space.item),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('UPI enabled'),
              value: _upiEnabled,
              onChanged: (v) => setState(() => _upiEnabled = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Has debit card'),
              value: _hasDebitCard,
              onChanged: (v) => setState(() => _hasDebitCard = v),
            ),
            if (_hasDebitCard) ...[
              const SizedBox(height: Space.tight),
              TextField(
                controller: _debitLast4,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Debit card last 4 digits (optional)',
                  hintText: '5678',
                  counterText: '',
                ),
              ),
              const SizedBox(height: Space.tight),
              Wrap(
                spacing: Space.tight,
                children: [
                  for (final n in const [
                    CardNetwork.visa,
                    CardNetwork.mastercard,
                    CardNetwork.rupay,
                  ])
                    ChoiceChip(
                      label: Text(
                        n == CardNetwork.rupay
                            ? 'RuPay'
                            : n.name[0].toUpperCase() + n.name.substring(1),
                      ),
                      selected: _debitNetwork == n,
                      onSelected: (_) => setState(() => _debitNetwork = n),
                    ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.tight),
              Text(
                _error!,
                style: type.caption.copyWith(color: colors.negative),
              ),
            ],
            const SizedBox(height: Space.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Save account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
