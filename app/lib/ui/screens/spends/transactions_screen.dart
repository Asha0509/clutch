import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// SPEC §5 Transactions:
/// Searchable list, filters (card, category, date, amount), edit category
/// (teaches the categoriser), split, mark as personal/excluded.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String? _selectedCardId;
  SpendCategory? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _categoryLabel(SpendCategory category) {
    final raw = category.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final cards = ref.watch(cardsProvider).value ?? const <UserCard>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.tight,
              Space.screen,
              Space.item,
            ),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search merchant, card or note',
                prefixIcon: Icon(ClutchIcons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All cards'),
                  selected: _selectedCardId == null,
                  onSelected: (_) => setState(() => _selectedCardId = null),
                ),
                const SizedBox(width: Space.tight),
                for (final card in cards) ...[
                  FilterChip(
                    label: Text(card.name),
                    selected: _selectedCardId == card.id,
                    onSelected: (_) => setState(
                      () => _selectedCardId = _selectedCardId == card.id
                          ? null
                          : card.id,
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                ],
                for (final cat in const [
                  SpendCategory.dining,
                  SpendCategory.grocery,
                  SpendCategory.travel,
                  SpendCategory.electronics,
                ]) ...[
                  FilterChip(
                    label: Text(_categoryLabel(cat)),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(
                      () => _selectedCategory = _selectedCategory == cat
                          ? null
                          : cat,
                    ),
                  ),
                  const SizedBox(width: Space.tight),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.item),
          const Divider(),
          Expanded(
            // TODO(issue #6): Bind to watchTransactions(query, cardId, category)
            // and allow category edit (calls setMerchantCategory), split, and
            // personal/excluded toggle once Transaction lands in clutch_contract.
            child: ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                Text('No transactions imported yet', style: type.bodyStrong),
                const SizedBox(height: Space.tight),
                Text(
                  'Confirmed payments, bank SMS transactions, and imported '
                  'statement PDFs will appear here. Tap any transaction to '
                  'correct its category, split, or exclude personal spends.',
                  style: type.body.copyWith(color: colors.inkSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
