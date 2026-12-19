import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

part 'db.g.dart';

/// The user's cards. No card number, CVV or PIN: only the last 4 digits.
class Cards extends Table {
  TextColumn get id => text()();
  TextColumn get catalogueCardId => text()();
  TextColumn get bank => text()();
  TextColumn get name => text()();
  TextColumn get last4 => text()();
  TextColumn get network => text()();
  IntColumn get billingDay => integer()();
  IntColumn get dueDay => integer()();
  IntColumn get anniversaryMonth => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get paysInFull => boolean().withDefault(const Constant(true))();
  BoolColumn get upiLinked => boolean().withDefault(const Constant(false))();
  IntColumn get pointsBalance => integer().nullable()();

  /// Comma-separated [CardCondition] ids the holder switched off.
  TextColumn get conditionsOff => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// v10: what the user said they had already spent on a card in a period.
class SpendStarts extends Table {
  TextColumn get cardId => text()();

  /// [MilestonePeriod] name.
  TextColumn get period => text()();
  DateTimeColumn get periodStart => dateTime()();
  IntColumn get amountPaise => integer()();
  DateTimeColumn get asOf => dateTime()();

  @override
  Set<Column> get primaryKey => {cardId, period};
}

/// Bank accounts used for UPI, debit card or net banking. No account number.
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get bank => text()();
  TextColumn get label => text()();
  BoolColumn get hasDebitCard => boolean().withDefault(const Constant(true))();
  BoolColumn get upiEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  // v5: last 4 digits only, to match "A/c XX1234" and debit-card SMS.
  TextColumn get accountLast4 => text().nullable()();
  TextColumn get debitLast4 => text().nullable()();
  TextColumn get debitNetwork => text().nullable()();

  // v7: the debit card's catalogue entry.
  TextColumn get debitCatalogueId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Bank SMS already read (sha-256 of sender, time and text). Raw text is
/// never stored.
class SmsSeen extends Table {
  TextColumn get hash => text()();

  @override
  Set<Column> get primaryKey => {hash};
}

/// Money SMS nothing could read, redacted (digits masked), for the
/// shareable "unparsed" report.
class UnparsedSms extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sender => text()();
  TextColumn get redacted => text()();
  DateTimeColumn get at => dateTime()();
}

/// E-mandates / standing instructions, from mandate SMS. Id: method|payee.
@DataClassName('AutopayRow')
class Autopays extends Table {
  TextColumn get id => text()();
  TextColumn get payee => text()();
  TextColumn get methodId => text()();
  IntColumn get maxAmountPaise => integer().nullable()();
  TextColumn get cadence => text().nullable()();
  DateTimeColumn get registeredOn => dateTime().nullable()();
  DateTimeColumn get lastDebitOn => dateTime().nullable()();
  DateTimeColumn get nextDebitOn => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Payments Clutch started, waiting for the bank SMS (SPEC §4.1).
@DataClassName('PendingPaymentRow')
class PendingPayments extends Table {
  TextColumn get id => text()();
  TextColumn get merchantName => text()();
  TextColumn get category => text()();
  TextColumn get upiId => text().nullable()();
  TextColumn get mcc => text().nullable()();
  BoolColumn get isPerson => boolean().withDefault(const Constant(false))();
  IntColumn get amountPaise => integer()();
  TextColumn get channel => text()();
  BoolColumn get isInternational =>
      boolean().withDefault(const Constant(false))();
  TextColumn get suggestedMethodId => text()();
  DateTimeColumn get startedAt => dateTime()();

  /// "Did you pay?" already notified.
  BoolColumn get notified => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Confirmed payments, with what Clutch suggested at the time.
class Payments extends Table {
  TextColumn get id => text()();
  DateTimeColumn get at => dateTime()();
  IntColumn get amountPaise => integer()();
  TextColumn get merchantName => text()();
  TextColumn get upiId => text().nullable()();
  TextColumn get mcc => text().nullable()();
  TextColumn get category => text()();
  RealColumn get confidence => real().withDefault(const Constant(1.0))();
  BoolColumn get isPerson => boolean().withDefault(const Constant(false))();
  TextColumn get channel => text()();
  BoolColumn get isInternational =>
      boolean().withDefault(const Constant(false))();
  TextColumn get methodId => text()();
  TextColumn get offerId => text().nullable()();

  /// Values at confirm time, so savings never change when the catalogue does.
  IntColumn get usedValuePaise => integer()();
  IntColumn get bestValuePaise => integer()();
  IntColumn get defaultValuePaise => integer()();
  IntColumn get rewardsPaise => integer()();
  IntColumn get extraDays => integer().withDefault(const Constant(0))();

  // v3 (SPEC transactions): every money movement, not only Clutch payments.
  TextColumn get direction => text().withDefault(const Constant('spend'))();
  TextColumn get source => text().withDefault(const Constant('clutch'))();
  TextColumn get rawMerchant => text().nullable()();
  TextColumn get last4 => text().nullable()();
  TextColumn get refNo => text().nullable()();
  BoolColumn get excluded => boolean().withDefault(const Constant(false))();
  TextColumn get splitOf => text().nullable()();
  TextColumn get note => text().nullable()();

  /// v11: personal, work or savings.
  TextColumn get tag => text().withDefault(const Constant('personal'))();

  /// v13: a question is open about it (see [PaymentQuestions]).
  BoolColumn get needsCheck => boolean().withDefault(const Constant(false))();

  /// v13: a refund's purchase.
  TextColumn get refundOf => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// v13: what Clutch asks about payments it wasn't sure of. Deleted when
/// answered; the answer lives on the payments and in per-payee settings.
@DataClassName('PaymentQuestionRow')
class PaymentQuestions extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get paymentId => text()();

  /// whatIsPayee: the payee key. refundFor: candidate purchase ids, comma
  /// separated. cardBill: the card's label.
  TextColumn get data => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Card statements (from SMS or PDF).
@DataClassName('StatementRow')
class Statements extends Table {
  TextColumn get cardId => text()();
  DateTimeColumn get statementDate => dateTime()();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get totalDuePaise => integer()();
  IntColumn get minDuePaise => integer().nullable()();
  IntColumn get pointsBalance => integer().nullable()();
  DateTimeColumn get paidOn => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {cardId, statementDate};
}

/// "I used it" check-ins for card benefits (id = `cardId:benefitId`).
class BenefitUses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get benefitId => text()();
  DateTimeColumn get at => dateTime()();
}

/// Every suggestion shown, for pilot stats (checks a week, follow rate).
class Suggestions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get at => dateTime()();
  TextColumn get bestMethodId => text()();
  IntColumn get bestValuePaise => integer()();
  IntColumn get defaultValuePaise => integer()();
}

/// "Ask once, remember for that payee": key is the UPI ID or the lower-cased name.
class MerchantOverrides extends Table {
  TextColumn get payeeKey => text()();
  TextColumn get category => text()();

  @override
  Set<Column> get primaryKey => {payeeKey};
}

/// The catalogue in use and the one before it (for pricing changes).
class CatalogueCache extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get json => text()();
  TextColumn get previousJson => text().nullable()();
  TextColumn get etag => text().nullable()();
  TextColumn get version => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  DateTimeColumn get lastCheckAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Alerts already notified or dismissed.
class SeenAlerts extends Table {
  TextColumn get id => text()();
  BoolColumn get dismissed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small key/value preferences (e.g. app lock on/off).
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Cards,
    Accounts,
    Payments,
    Suggestions,
    MerchantOverrides,
    CatalogueCache,
    SeenAlerts,
    Settings,
    Statements,
    BenefitUses,
    SmsSeen,
    UnparsedSms,
    PendingPayments,
    Autopays,
    SpendStarts,
    PaymentQuestions,
  ],
)
class ClutchDb extends _$ClutchDb {
  ClutchDb(super.e, {this.encrypted = false});

  /// Opened by [open] (encrypted file), not an in-memory test database.
  final bool encrypted;

  static String _newKey() {
    final r = Random.secure();
    return List.generate(
      32,
      (_) => r.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Delete-all (SPEC §8): re-encrypts the now-empty database under a fresh
  /// key. The old key is kept as `db_key_prev` until the swap is done, so a
  /// crash in between still opens (see [open]).
  Future<void> rotateKey() async {
    if (!encrypted) return;
    const store = FlutterSecureStorage();
    final old = await store.read(key: 'db_key');
    final next = _newKey();
    if (old != null) await store.write(key: 'db_key_prev', value: old);
    await store.write(key: 'db_key', value: next);
    await customStatement("PRAGMA rekey = '$next'");
    await store.delete(key: 'db_key_prev');
  }

  /// The app's database, encrypted (SQLite3MultipleCiphers) with a random key
  /// kept in Android Keystore-backed storage. A database from before
  /// encryption is encrypted in place on first open.
  static Future<ClutchDb> open() async {
    const store = FlutterSecureStorage();
    var key = await store.read(key: 'db_key');
    if (key == null) {
      key = _newKey();
      await store.write(key: 'db_key', value: key);
    }
    final prev = await store.read(key: 'db_key_prev');
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/clutch.sqlite';
    final plain = await _isPlaintext(path);
    final k = key;
    return ClutchDb(
      driftDatabase(
        name: 'clutch',
        native: DriftNativeOptions(
          databasePath: () async => path,
          setup: (db) {
            // The app and a background job each open the file: wait for the
            // other's write instead of failing with "database is locked".
            db.execute('PRAGMA busy_timeout = 5000');
            if (plain) {
              db.execute("PRAGMA rekey = '$k'");
              return;
            }
            db.execute("PRAGMA key = '$k'");
            try {
              db.select('SELECT count(*) FROM sqlite_master');
            } on Object {
              // A key rotation was cut short: open with the old key, finish it.
              if (prev == null) rethrow;
              db.execute("PRAGMA key = '$prev'");
              db.select('SELECT count(*) FROM sqlite_master');
              db.execute("PRAGMA rekey = '$k'");
            }
          },
        ),
      ),
      encrypted: true,
    );
  }

  static Future<bool> _isPlaintext(String path) async {
    final f = File(path);
    if (!await f.exists()) return false;
    final head = await f.openRead(0, 15).expand((b) => b).toList();
    return String.fromCharCodes(head) == 'SQLite format 3';
  }

  @override
  int get schemaVersion => 14;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(settings);
      if (from < 3) {
        for (final c in [
          payments.direction,
          payments.source,
          payments.rawMerchant,
          payments.last4,
          payments.refNo,
          payments.excluded,
          payments.splitOf,
          payments.note,
        ]) {
          await m.addColumn(payments, c);
        }
        await m.createTable(statements);
      }
      if (from < 4) await m.createTable(benefitUses);
      if (from < 5) {
        for (final c in [
          accounts.accountLast4,
          accounts.debitLast4,
          accounts.debitNetwork,
        ]) {
          await m.addColumn(accounts, c);
        }
        await m.createTable(smsSeen);
        await m.createTable(unparsedSms);
      }
      if (from < 6) await m.createTable(pendingPayments);
      if (from < 7) await m.addColumn(accounts, accounts.debitCatalogueId);
      if (from < 8) await m.createTable(autopays);
      if (from < 9) await m.addColumn(cards, cards.conditionsOff);
      if (from < 10) await m.createTable(spendStarts);
      if (from < 11) {
        await m.addColumn(payments, payments.tag);
        // 0.1.7 and older saved card data without checking a signature. Start
        // again from the copy inside the app; the signed one is fetched next.
        await m.database.customStatement('DELETE FROM catalogue_cache');
      }
      if (from < 12) {
        // Before 0.2.1 a statement's bill-payment line could be saved as a
        // refund and lower spending. Keep only credits that say what they are.
        await m.database.customStatement('''
          DELETE FROM payments
          WHERE source = 'statement' AND direction = 'refund'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%refund%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%revers%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%cashback%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%cash back%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%chargeback%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%surcharge%waiver%'
            AND lower(coalesce(raw_merchant, merchant_name)) NOT LIKE '%returned%'
        ''');
      }
      if (from < 13) {
        await m.addColumn(payments, payments.needsCheck);
        await m.addColumn(payments, payments.refundOf);
        await m.createTable(paymentQuestions);
      }
      if (from < 14) {
        // 0.2.4 read "debited … to OJAS SOFTECH under UPI Reference" as the
        // payee "Ojas Softech Under": trim it from saved payments.
        await customStatement('''
          UPDATE payments
          SET merchant_name = rtrim(substr(merchant_name, 1, length(merchant_name) - 6))
          WHERE lower(merchant_name) LIKE '% under'
        ''');
        await customStatement('''
          UPDATE OR IGNORE payment_questions
          SET data = substr(data, 1, length(data) - 6),
              id = 'payee:' || substr(data, 1, length(data) - 6)
          WHERE kind = 'whatIsPayee' AND data LIKE '% under'
        ''');
      }
    },
  );
}
