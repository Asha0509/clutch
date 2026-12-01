import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/components.dart';
import '../../providers.dart';
import '../../theme/clutch_theme.dart';

/// Alerts screen: slow leaks (bank changes, renewal fees, due dates, caps,
/// expiring points) with direct action and dismiss support.
class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: Space.xl),
            itemCount: alerts.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final alert = alerts[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AlertRow.fromAlert(
                    alert,
                    onAction: () {
                      if (onNavigate != null) {
                        onNavigate!(alert.deepLink);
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
          );
        },
      ),
    );
  }
}
