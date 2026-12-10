import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Alerts screen: slow leaks (bank changes, renewal fees, due dates, caps,
/// expiring points, autopays) with topic filter chips, direct action, and
/// dismiss support.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  static const _limitFilterKey = 'card_limit';
  String? _selectedFilter;

  String _filterKey(ClutchAlert alert) =>
      alert.id.startsWith('limit-') ? _limitFilterKey : alert.kind.name;

  String _filterLabel(String key) {
    if (key == _limitFilterKey) return 'Card limit';
    return _kindLabel(AlertKind.values.byName(key));
  }

  String _kindLabel(AlertKind kind) => switch (kind) {
    AlertKind.dueDate => 'Bill due',
    AlertKind.renewalFee => 'Renewal fee',
    AlertKind.milestoneClose => 'Milestone',
    AlertKind.pointsExpiring => 'Use it soon',
    AlertKind.bankChange => 'Policy change',
    AlertKind.capNearlyUsed => 'Caps',
  };

  @override
  Widget build(BuildContext context) {
    final alertsAsync = ref.watch(alertsProvider);
    final type = context.type;

    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: alertsAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(Space.screen),
          child: Text('Could not load alerts.', style: type.body),
        ),
        data: (alerts) {
          if (alerts.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: Text(
                'Nothing needs your attention right now.',
                style: type.body,
              ),
            );
          }

          final presentFilters = <String>{
            for (final a in alerts) _filterKey(a),
          };
          final filtered = _selectedFilter == null
              ? alerts
              : alerts.where((a) => _filterKey(a) == _selectedFilter).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (presentFilters.length > 1) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    Space.tight,
                    Space.screen,
                    Space.item,
                  ),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _selectedFilter == null,
                        onSelected: (_) =>
                            setState(() => _selectedFilter = null),
                      ),
                      const SizedBox(width: Space.tight),
                      for (final key in presentFilters) ...[
                        ChoiceChip(
                          label: Text(_filterLabel(key)),
                          selected: _selectedFilter == key,
                          onSelected: (_) => setState(
                            () => _selectedFilter = _selectedFilter == key
                                ? null
                                : key,
                          ),
                        ),
                        const SizedBox(width: Space.tight),
                      ],
                    ],
                  ),
                ),
                const Divider(),
              ],
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: Space.xl),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final alert = filtered[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AlertRow.fromAlert(
                          alert,
                          onAction: () {
                            if (widget.onNavigate != null) {
                              widget.onNavigate!(alert.deepLink);
                            } else {
                              context.push(alert.deepLink);
                            }
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Space.screen + Space.md,
                            0,
                            Space.screen,
                            Space.tight,
                          ),
                          child: TextButton(
                            onPressed: () => ref
                                .read(clutchRepositoryProvider)
                                .dismissAlert(alert.id),
                            child: const Text('Dismiss'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
