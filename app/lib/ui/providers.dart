import 'package:clutch_contract/clutch_contract.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The repository the UI reads from.
///
/// TODO(issue #1): replace with the provider from lib/app/providers.dart once
/// Claude Code adds it. Until then the UI defaults to fake data, and the real
/// app must override this provider in its ProviderScope.
final clutchRepositoryProvider = Provider<ClutchRepository>(
  (ref) => FakeClutchRepository(),
);

/// "Now", injectable so previews and goldens show stable relative times
/// ("Checked 2h ago") against the fake data's clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The user's cards, for labels such as "your default card".
final cardsProvider = StreamProvider<List<UserCard>>(
  (ref) => ref.watch(clutchRepositoryProvider).watchCards(),
);

/// Catalogue version and fetch time, for "Checked …" captions.
final catalogueInfoProvider =
    FutureProvider<({String version, DateTime fetchedAt})>(
      (ref) => ref.watch(clutchRepositoryProvider).catalogueInfo(),
    );
