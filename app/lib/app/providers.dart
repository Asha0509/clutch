import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../data/real_repository.dart';
import '../data/platform/notifications.dart';

/// App-level services. The UI never reads these: it reads
/// `clutchRepositoryProvider` (ui/providers.dart), which main.dart overrides
/// with [realRepositoryProvider]'s value.
final databaseProvider = Provider<ClutchDb>(
  (ref) => throw UnimplementedError('Overridden in bootstrap'),
);

final realRepositoryProvider = Provider<RealClutchRepository>(
  (ref) => throw UnimplementedError('Overridden in bootstrap'),
);

final notifierProvider = Provider<AlertNotifier>((ref) => AlertNotifier());
