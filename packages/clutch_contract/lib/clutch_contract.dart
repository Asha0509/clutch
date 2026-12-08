/// The contract between the Clutch UI (Antigravity) and the engine/data layer (Claude Code).
///
/// Rules: money is always `int` paise. Changes here are additive only, unless a
/// `contract` GitHub issue agrees otherwise.
library;

export 'src/catalogue.dart';
export 'src/feed.dart';
export 'src/ledger.dart';
export 'src/models.dart';
export 'src/money.dart';
export 'src/repository.dart';
export 'src/fake_repository.dart';
