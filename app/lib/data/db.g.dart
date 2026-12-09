// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $CardsTable extends Cards with TableInfo<$CardsTable, Card> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catalogueCardIdMeta = const VerificationMeta(
    'catalogueCardId',
  );
  @override
  late final GeneratedColumn<String> catalogueCardId = GeneratedColumn<String>(
    'catalogue_card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankMeta = const VerificationMeta('bank');
  @override
  late final GeneratedColumn<String> bank = GeneratedColumn<String>(
    'bank',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _networkMeta = const VerificationMeta(
    'network',
  );
  @override
  late final GeneratedColumn<String> network = GeneratedColumn<String>(
    'network',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billingDayMeta = const VerificationMeta(
    'billingDay',
  );
  @override
  late final GeneratedColumn<int> billingDay = GeneratedColumn<int>(
    'billing_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _anniversaryMonthMeta = const VerificationMeta(
    'anniversaryMonth',
  );
  @override
  late final GeneratedColumn<int> anniversaryMonth = GeneratedColumn<int>(
    'anniversary_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _paysInFullMeta = const VerificationMeta(
    'paysInFull',
  );
  @override
  late final GeneratedColumn<bool> paysInFull = GeneratedColumn<bool>(
    'pays_in_full',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pays_in_full" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _upiLinkedMeta = const VerificationMeta(
    'upiLinked',
  );
  @override
  late final GeneratedColumn<bool> upiLinked = GeneratedColumn<bool>(
    'upi_linked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("upi_linked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pointsBalanceMeta = const VerificationMeta(
    'pointsBalance',
  );
  @override
  late final GeneratedColumn<int> pointsBalance = GeneratedColumn<int>(
    'points_balance',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conditionsOffMeta = const VerificationMeta(
    'conditionsOff',
  );
  @override
  late final GeneratedColumn<String> conditionsOff = GeneratedColumn<String>(
    'conditions_off',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    catalogueCardId,
    bank,
    name,
    last4,
    network,
    billingDay,
    dueDay,
    anniversaryMonth,
    isDefault,
    paysInFull,
    upiLinked,
    pointsBalance,
    conditionsOff,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<Card> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('catalogue_card_id')) {
      context.handle(
        _catalogueCardIdMeta,
        catalogueCardId.isAcceptableOrUnknown(
          data['catalogue_card_id']!,
          _catalogueCardIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_catalogueCardIdMeta);
    }
    if (data.containsKey('bank')) {
      context.handle(
        _bankMeta,
        bank.isAcceptableOrUnknown(data['bank']!, _bankMeta),
      );
    } else if (isInserting) {
      context.missing(_bankMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    } else if (isInserting) {
      context.missing(_last4Meta);
    }
    if (data.containsKey('network')) {
      context.handle(
        _networkMeta,
        network.isAcceptableOrUnknown(data['network']!, _networkMeta),
      );
    } else if (isInserting) {
      context.missing(_networkMeta);
    }
    if (data.containsKey('billing_day')) {
      context.handle(
        _billingDayMeta,
        billingDay.isAcceptableOrUnknown(data['billing_day']!, _billingDayMeta),
      );
    } else if (isInserting) {
      context.missing(_billingDayMeta);
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDayMeta);
    }
    if (data.containsKey('anniversary_month')) {
      context.handle(
        _anniversaryMonthMeta,
        anniversaryMonth.isAcceptableOrUnknown(
          data['anniversary_month']!,
          _anniversaryMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_anniversaryMonthMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('pays_in_full')) {
      context.handle(
        _paysInFullMeta,
        paysInFull.isAcceptableOrUnknown(
          data['pays_in_full']!,
          _paysInFullMeta,
        ),
      );
    }
    if (data.containsKey('upi_linked')) {
      context.handle(
        _upiLinkedMeta,
        upiLinked.isAcceptableOrUnknown(data['upi_linked']!, _upiLinkedMeta),
      );
    }
    if (data.containsKey('points_balance')) {
      context.handle(
        _pointsBalanceMeta,
        pointsBalance.isAcceptableOrUnknown(
          data['points_balance']!,
          _pointsBalanceMeta,
        ),
      );
    }
    if (data.containsKey('conditions_off')) {
      context.handle(
        _conditionsOffMeta,
        conditionsOff.isAcceptableOrUnknown(
          data['conditions_off']!,
          _conditionsOffMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Card map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Card(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      catalogueCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalogue_card_id'],
      )!,
      bank: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      )!,
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}network'],
      )!,
      billingDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}billing_day'],
      )!,
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      )!,
      anniversaryMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anniversary_month'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      paysInFull: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pays_in_full'],
      )!,
      upiLinked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}upi_linked'],
      )!,
      pointsBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}points_balance'],
      ),
      conditionsOff: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conditions_off'],
      )!,
    );
  }

  @override
  $CardsTable createAlias(String alias) {
    return $CardsTable(attachedDatabase, alias);
  }
}

class Card extends DataClass implements Insertable<Card> {
  final String id;
  final String catalogueCardId;
  final String bank;
  final String name;
  final String last4;
  final String network;
  final int billingDay;
  final int dueDay;
  final int anniversaryMonth;
  final bool isDefault;
  final bool paysInFull;
  final bool upiLinked;
  final int? pointsBalance;

  /// Comma-separated [CardCondition] ids the holder switched off.
  final String conditionsOff;
  const Card({
    required this.id,
    required this.catalogueCardId,
    required this.bank,
    required this.name,
    required this.last4,
    required this.network,
    required this.billingDay,
    required this.dueDay,
    required this.anniversaryMonth,
    required this.isDefault,
    required this.paysInFull,
    required this.upiLinked,
    this.pointsBalance,
    required this.conditionsOff,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['catalogue_card_id'] = Variable<String>(catalogueCardId);
    map['bank'] = Variable<String>(bank);
    map['name'] = Variable<String>(name);
    map['last4'] = Variable<String>(last4);
    map['network'] = Variable<String>(network);
    map['billing_day'] = Variable<int>(billingDay);
    map['due_day'] = Variable<int>(dueDay);
    map['anniversary_month'] = Variable<int>(anniversaryMonth);
    map['is_default'] = Variable<bool>(isDefault);
    map['pays_in_full'] = Variable<bool>(paysInFull);
    map['upi_linked'] = Variable<bool>(upiLinked);
    if (!nullToAbsent || pointsBalance != null) {
      map['points_balance'] = Variable<int>(pointsBalance);
    }
    map['conditions_off'] = Variable<String>(conditionsOff);
    return map;
  }

  CardsCompanion toCompanion(bool nullToAbsent) {
    return CardsCompanion(
      id: Value(id),
      catalogueCardId: Value(catalogueCardId),
      bank: Value(bank),
      name: Value(name),
      last4: Value(last4),
      network: Value(network),
      billingDay: Value(billingDay),
      dueDay: Value(dueDay),
      anniversaryMonth: Value(anniversaryMonth),
      isDefault: Value(isDefault),
      paysInFull: Value(paysInFull),
      upiLinked: Value(upiLinked),
      pointsBalance: pointsBalance == null && nullToAbsent
          ? const Value.absent()
          : Value(pointsBalance),
      conditionsOff: Value(conditionsOff),
    );
  }

  factory Card.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Card(
      id: serializer.fromJson<String>(json['id']),
      catalogueCardId: serializer.fromJson<String>(json['catalogueCardId']),
      bank: serializer.fromJson<String>(json['bank']),
      name: serializer.fromJson<String>(json['name']),
      last4: serializer.fromJson<String>(json['last4']),
      network: serializer.fromJson<String>(json['network']),
      billingDay: serializer.fromJson<int>(json['billingDay']),
      dueDay: serializer.fromJson<int>(json['dueDay']),
      anniversaryMonth: serializer.fromJson<int>(json['anniversaryMonth']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      paysInFull: serializer.fromJson<bool>(json['paysInFull']),
      upiLinked: serializer.fromJson<bool>(json['upiLinked']),
      pointsBalance: serializer.fromJson<int?>(json['pointsBalance']),
      conditionsOff: serializer.fromJson<String>(json['conditionsOff']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'catalogueCardId': serializer.toJson<String>(catalogueCardId),
      'bank': serializer.toJson<String>(bank),
      'name': serializer.toJson<String>(name),
      'last4': serializer.toJson<String>(last4),
      'network': serializer.toJson<String>(network),
      'billingDay': serializer.toJson<int>(billingDay),
      'dueDay': serializer.toJson<int>(dueDay),
      'anniversaryMonth': serializer.toJson<int>(anniversaryMonth),
      'isDefault': serializer.toJson<bool>(isDefault),
      'paysInFull': serializer.toJson<bool>(paysInFull),
      'upiLinked': serializer.toJson<bool>(upiLinked),
      'pointsBalance': serializer.toJson<int?>(pointsBalance),
      'conditionsOff': serializer.toJson<String>(conditionsOff),
    };
  }

  Card copyWith({
    String? id,
    String? catalogueCardId,
    String? bank,
    String? name,
    String? last4,
    String? network,
    int? billingDay,
    int? dueDay,
    int? anniversaryMonth,
    bool? isDefault,
    bool? paysInFull,
    bool? upiLinked,
    Value<int?> pointsBalance = const Value.absent(),
    String? conditionsOff,
  }) => Card(
    id: id ?? this.id,
    catalogueCardId: catalogueCardId ?? this.catalogueCardId,
    bank: bank ?? this.bank,
    name: name ?? this.name,
    last4: last4 ?? this.last4,
    network: network ?? this.network,
    billingDay: billingDay ?? this.billingDay,
    dueDay: dueDay ?? this.dueDay,
    anniversaryMonth: anniversaryMonth ?? this.anniversaryMonth,
    isDefault: isDefault ?? this.isDefault,
    paysInFull: paysInFull ?? this.paysInFull,
    upiLinked: upiLinked ?? this.upiLinked,
    pointsBalance: pointsBalance.present
        ? pointsBalance.value
        : this.pointsBalance,
    conditionsOff: conditionsOff ?? this.conditionsOff,
  );
  Card copyWithCompanion(CardsCompanion data) {
    return Card(
      id: data.id.present ? data.id.value : this.id,
      catalogueCardId: data.catalogueCardId.present
          ? data.catalogueCardId.value
          : this.catalogueCardId,
      bank: data.bank.present ? data.bank.value : this.bank,
      name: data.name.present ? data.name.value : this.name,
      last4: data.last4.present ? data.last4.value : this.last4,
      network: data.network.present ? data.network.value : this.network,
      billingDay: data.billingDay.present
          ? data.billingDay.value
          : this.billingDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      anniversaryMonth: data.anniversaryMonth.present
          ? data.anniversaryMonth.value
          : this.anniversaryMonth,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      paysInFull: data.paysInFull.present
          ? data.paysInFull.value
          : this.paysInFull,
      upiLinked: data.upiLinked.present ? data.upiLinked.value : this.upiLinked,
      pointsBalance: data.pointsBalance.present
          ? data.pointsBalance.value
          : this.pointsBalance,
      conditionsOff: data.conditionsOff.present
          ? data.conditionsOff.value
          : this.conditionsOff,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Card(')
          ..write('id: $id, ')
          ..write('catalogueCardId: $catalogueCardId, ')
          ..write('bank: $bank, ')
          ..write('name: $name, ')
          ..write('last4: $last4, ')
          ..write('network: $network, ')
          ..write('billingDay: $billingDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('anniversaryMonth: $anniversaryMonth, ')
          ..write('isDefault: $isDefault, ')
          ..write('paysInFull: $paysInFull, ')
          ..write('upiLinked: $upiLinked, ')
          ..write('pointsBalance: $pointsBalance, ')
          ..write('conditionsOff: $conditionsOff')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    catalogueCardId,
    bank,
    name,
    last4,
    network,
    billingDay,
    dueDay,
    anniversaryMonth,
    isDefault,
    paysInFull,
    upiLinked,
    pointsBalance,
    conditionsOff,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Card &&
          other.id == this.id &&
          other.catalogueCardId == this.catalogueCardId &&
          other.bank == this.bank &&
          other.name == this.name &&
          other.last4 == this.last4 &&
          other.network == this.network &&
          other.billingDay == this.billingDay &&
          other.dueDay == this.dueDay &&
          other.anniversaryMonth == this.anniversaryMonth &&
          other.isDefault == this.isDefault &&
          other.paysInFull == this.paysInFull &&
          other.upiLinked == this.upiLinked &&
          other.pointsBalance == this.pointsBalance &&
          other.conditionsOff == this.conditionsOff);
}

class CardsCompanion extends UpdateCompanion<Card> {
  final Value<String> id;
  final Value<String> catalogueCardId;
  final Value<String> bank;
  final Value<String> name;
  final Value<String> last4;
  final Value<String> network;
  final Value<int> billingDay;
  final Value<int> dueDay;
  final Value<int> anniversaryMonth;
  final Value<bool> isDefault;
  final Value<bool> paysInFull;
  final Value<bool> upiLinked;
  final Value<int?> pointsBalance;
  final Value<String> conditionsOff;
  final Value<int> rowid;
  const CardsCompanion({
    this.id = const Value.absent(),
    this.catalogueCardId = const Value.absent(),
    this.bank = const Value.absent(),
    this.name = const Value.absent(),
    this.last4 = const Value.absent(),
    this.network = const Value.absent(),
    this.billingDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.anniversaryMonth = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.paysInFull = const Value.absent(),
    this.upiLinked = const Value.absent(),
    this.pointsBalance = const Value.absent(),
    this.conditionsOff = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CardsCompanion.insert({
    required String id,
    required String catalogueCardId,
    required String bank,
    required String name,
    required String last4,
    required String network,
    required int billingDay,
    required int dueDay,
    required int anniversaryMonth,
    this.isDefault = const Value.absent(),
    this.paysInFull = const Value.absent(),
    this.upiLinked = const Value.absent(),
    this.pointsBalance = const Value.absent(),
    this.conditionsOff = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       catalogueCardId = Value(catalogueCardId),
       bank = Value(bank),
       name = Value(name),
       last4 = Value(last4),
       network = Value(network),
       billingDay = Value(billingDay),
       dueDay = Value(dueDay),
       anniversaryMonth = Value(anniversaryMonth);
  static Insertable<Card> custom({
    Expression<String>? id,
    Expression<String>? catalogueCardId,
    Expression<String>? bank,
    Expression<String>? name,
    Expression<String>? last4,
    Expression<String>? network,
    Expression<int>? billingDay,
    Expression<int>? dueDay,
    Expression<int>? anniversaryMonth,
    Expression<bool>? isDefault,
    Expression<bool>? paysInFull,
    Expression<bool>? upiLinked,
    Expression<int>? pointsBalance,
    Expression<String>? conditionsOff,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (catalogueCardId != null) 'catalogue_card_id': catalogueCardId,
      if (bank != null) 'bank': bank,
      if (name != null) 'name': name,
      if (last4 != null) 'last4': last4,
      if (network != null) 'network': network,
      if (billingDay != null) 'billing_day': billingDay,
      if (dueDay != null) 'due_day': dueDay,
      if (anniversaryMonth != null) 'anniversary_month': anniversaryMonth,
      if (isDefault != null) 'is_default': isDefault,
      if (paysInFull != null) 'pays_in_full': paysInFull,
      if (upiLinked != null) 'upi_linked': upiLinked,
      if (pointsBalance != null) 'points_balance': pointsBalance,
      if (conditionsOff != null) 'conditions_off': conditionsOff,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CardsCompanion copyWith({
    Value<String>? id,
    Value<String>? catalogueCardId,
    Value<String>? bank,
    Value<String>? name,
    Value<String>? last4,
    Value<String>? network,
    Value<int>? billingDay,
    Value<int>? dueDay,
    Value<int>? anniversaryMonth,
    Value<bool>? isDefault,
    Value<bool>? paysInFull,
    Value<bool>? upiLinked,
    Value<int?>? pointsBalance,
    Value<String>? conditionsOff,
    Value<int>? rowid,
  }) {
    return CardsCompanion(
      id: id ?? this.id,
      catalogueCardId: catalogueCardId ?? this.catalogueCardId,
      bank: bank ?? this.bank,
      name: name ?? this.name,
      last4: last4 ?? this.last4,
      network: network ?? this.network,
      billingDay: billingDay ?? this.billingDay,
      dueDay: dueDay ?? this.dueDay,
      anniversaryMonth: anniversaryMonth ?? this.anniversaryMonth,
      isDefault: isDefault ?? this.isDefault,
      paysInFull: paysInFull ?? this.paysInFull,
      upiLinked: upiLinked ?? this.upiLinked,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      conditionsOff: conditionsOff ?? this.conditionsOff,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (catalogueCardId.present) {
      map['catalogue_card_id'] = Variable<String>(catalogueCardId.value);
    }
    if (bank.present) {
      map['bank'] = Variable<String>(bank.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(network.value);
    }
    if (billingDay.present) {
      map['billing_day'] = Variable<int>(billingDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (anniversaryMonth.present) {
      map['anniversary_month'] = Variable<int>(anniversaryMonth.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (paysInFull.present) {
      map['pays_in_full'] = Variable<bool>(paysInFull.value);
    }
    if (upiLinked.present) {
      map['upi_linked'] = Variable<bool>(upiLinked.value);
    }
    if (pointsBalance.present) {
      map['points_balance'] = Variable<int>(pointsBalance.value);
    }
    if (conditionsOff.present) {
      map['conditions_off'] = Variable<String>(conditionsOff.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsCompanion(')
          ..write('id: $id, ')
          ..write('catalogueCardId: $catalogueCardId, ')
          ..write('bank: $bank, ')
          ..write('name: $name, ')
          ..write('last4: $last4, ')
          ..write('network: $network, ')
          ..write('billingDay: $billingDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('anniversaryMonth: $anniversaryMonth, ')
          ..write('isDefault: $isDefault, ')
          ..write('paysInFull: $paysInFull, ')
          ..write('upiLinked: $upiLinked, ')
          ..write('pointsBalance: $pointsBalance, ')
          ..write('conditionsOff: $conditionsOff, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankMeta = const VerificationMeta('bank');
  @override
  late final GeneratedColumn<String> bank = GeneratedColumn<String>(
    'bank',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasDebitCardMeta = const VerificationMeta(
    'hasDebitCard',
  );
  @override
  late final GeneratedColumn<bool> hasDebitCard = GeneratedColumn<bool>(
    'has_debit_card',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_debit_card" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _upiEnabledMeta = const VerificationMeta(
    'upiEnabled',
  );
  @override
  late final GeneratedColumn<bool> upiEnabled = GeneratedColumn<bool>(
    'upi_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("upi_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _accountLast4Meta = const VerificationMeta(
    'accountLast4',
  );
  @override
  late final GeneratedColumn<String> accountLast4 = GeneratedColumn<String>(
    'account_last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _debitLast4Meta = const VerificationMeta(
    'debitLast4',
  );
  @override
  late final GeneratedColumn<String> debitLast4 = GeneratedColumn<String>(
    'debit_last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _debitNetworkMeta = const VerificationMeta(
    'debitNetwork',
  );
  @override
  late final GeneratedColumn<String> debitNetwork = GeneratedColumn<String>(
    'debit_network',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _debitCatalogueIdMeta = const VerificationMeta(
    'debitCatalogueId',
  );
  @override
  late final GeneratedColumn<String> debitCatalogueId = GeneratedColumn<String>(
    'debit_catalogue_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bank,
    label,
    hasDebitCard,
    upiEnabled,
    isDefault,
    accountLast4,
    debitLast4,
    debitNetwork,
    debitCatalogueId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bank')) {
      context.handle(
        _bankMeta,
        bank.isAcceptableOrUnknown(data['bank']!, _bankMeta),
      );
    } else if (isInserting) {
      context.missing(_bankMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('has_debit_card')) {
      context.handle(
        _hasDebitCardMeta,
        hasDebitCard.isAcceptableOrUnknown(
          data['has_debit_card']!,
          _hasDebitCardMeta,
        ),
      );
    }
    if (data.containsKey('upi_enabled')) {
      context.handle(
        _upiEnabledMeta,
        upiEnabled.isAcceptableOrUnknown(data['upi_enabled']!, _upiEnabledMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('account_last4')) {
      context.handle(
        _accountLast4Meta,
        accountLast4.isAcceptableOrUnknown(
          data['account_last4']!,
          _accountLast4Meta,
        ),
      );
    }
    if (data.containsKey('debit_last4')) {
      context.handle(
        _debitLast4Meta,
        debitLast4.isAcceptableOrUnknown(data['debit_last4']!, _debitLast4Meta),
      );
    }
    if (data.containsKey('debit_network')) {
      context.handle(
        _debitNetworkMeta,
        debitNetwork.isAcceptableOrUnknown(
          data['debit_network']!,
          _debitNetworkMeta,
        ),
      );
    }
    if (data.containsKey('debit_catalogue_id')) {
      context.handle(
        _debitCatalogueIdMeta,
        debitCatalogueId.isAcceptableOrUnknown(
          data['debit_catalogue_id']!,
          _debitCatalogueIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bank: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      hasDebitCard: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_debit_card'],
      )!,
      upiEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}upi_enabled'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      accountLast4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_last4'],
      ),
      debitLast4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debit_last4'],
      ),
      debitNetwork: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debit_network'],
      ),
      debitCatalogueId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debit_catalogue_id'],
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String bank;
  final String label;
  final bool hasDebitCard;
  final bool upiEnabled;
  final bool isDefault;
  final String? accountLast4;
  final String? debitLast4;
  final String? debitNetwork;
  final String? debitCatalogueId;
  const Account({
    required this.id,
    required this.bank,
    required this.label,
    required this.hasDebitCard,
    required this.upiEnabled,
    required this.isDefault,
    this.accountLast4,
    this.debitLast4,
    this.debitNetwork,
    this.debitCatalogueId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bank'] = Variable<String>(bank);
    map['label'] = Variable<String>(label);
    map['has_debit_card'] = Variable<bool>(hasDebitCard);
    map['upi_enabled'] = Variable<bool>(upiEnabled);
    map['is_default'] = Variable<bool>(isDefault);
    if (!nullToAbsent || accountLast4 != null) {
      map['account_last4'] = Variable<String>(accountLast4);
    }
    if (!nullToAbsent || debitLast4 != null) {
      map['debit_last4'] = Variable<String>(debitLast4);
    }
    if (!nullToAbsent || debitNetwork != null) {
      map['debit_network'] = Variable<String>(debitNetwork);
    }
    if (!nullToAbsent || debitCatalogueId != null) {
      map['debit_catalogue_id'] = Variable<String>(debitCatalogueId);
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      bank: Value(bank),
      label: Value(label),
      hasDebitCard: Value(hasDebitCard),
      upiEnabled: Value(upiEnabled),
      isDefault: Value(isDefault),
      accountLast4: accountLast4 == null && nullToAbsent
          ? const Value.absent()
          : Value(accountLast4),
      debitLast4: debitLast4 == null && nullToAbsent
          ? const Value.absent()
          : Value(debitLast4),
      debitNetwork: debitNetwork == null && nullToAbsent
          ? const Value.absent()
          : Value(debitNetwork),
      debitCatalogueId: debitCatalogueId == null && nullToAbsent
          ? const Value.absent()
          : Value(debitCatalogueId),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      bank: serializer.fromJson<String>(json['bank']),
      label: serializer.fromJson<String>(json['label']),
      hasDebitCard: serializer.fromJson<bool>(json['hasDebitCard']),
      upiEnabled: serializer.fromJson<bool>(json['upiEnabled']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      accountLast4: serializer.fromJson<String?>(json['accountLast4']),
      debitLast4: serializer.fromJson<String?>(json['debitLast4']),
      debitNetwork: serializer.fromJson<String?>(json['debitNetwork']),
      debitCatalogueId: serializer.fromJson<String?>(json['debitCatalogueId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bank': serializer.toJson<String>(bank),
      'label': serializer.toJson<String>(label),
      'hasDebitCard': serializer.toJson<bool>(hasDebitCard),
      'upiEnabled': serializer.toJson<bool>(upiEnabled),
      'isDefault': serializer.toJson<bool>(isDefault),
      'accountLast4': serializer.toJson<String?>(accountLast4),
      'debitLast4': serializer.toJson<String?>(debitLast4),
      'debitNetwork': serializer.toJson<String?>(debitNetwork),
      'debitCatalogueId': serializer.toJson<String?>(debitCatalogueId),
    };
  }

  Account copyWith({
    String? id,
    String? bank,
    String? label,
    bool? hasDebitCard,
    bool? upiEnabled,
    bool? isDefault,
    Value<String?> accountLast4 = const Value.absent(),
    Value<String?> debitLast4 = const Value.absent(),
    Value<String?> debitNetwork = const Value.absent(),
    Value<String?> debitCatalogueId = const Value.absent(),
  }) => Account(
    id: id ?? this.id,
    bank: bank ?? this.bank,
    label: label ?? this.label,
    hasDebitCard: hasDebitCard ?? this.hasDebitCard,
    upiEnabled: upiEnabled ?? this.upiEnabled,
    isDefault: isDefault ?? this.isDefault,
    accountLast4: accountLast4.present ? accountLast4.value : this.accountLast4,
    debitLast4: debitLast4.present ? debitLast4.value : this.debitLast4,
    debitNetwork: debitNetwork.present ? debitNetwork.value : this.debitNetwork,
    debitCatalogueId: debitCatalogueId.present
        ? debitCatalogueId.value
        : this.debitCatalogueId,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      bank: data.bank.present ? data.bank.value : this.bank,
      label: data.label.present ? data.label.value : this.label,
      hasDebitCard: data.hasDebitCard.present
          ? data.hasDebitCard.value
          : this.hasDebitCard,
      upiEnabled: data.upiEnabled.present
          ? data.upiEnabled.value
          : this.upiEnabled,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      accountLast4: data.accountLast4.present
          ? data.accountLast4.value
          : this.accountLast4,
      debitLast4: data.debitLast4.present
          ? data.debitLast4.value
          : this.debitLast4,
      debitNetwork: data.debitNetwork.present
          ? data.debitNetwork.value
          : this.debitNetwork,
      debitCatalogueId: data.debitCatalogueId.present
          ? data.debitCatalogueId.value
          : this.debitCatalogueId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('bank: $bank, ')
          ..write('label: $label, ')
          ..write('hasDebitCard: $hasDebitCard, ')
          ..write('upiEnabled: $upiEnabled, ')
          ..write('isDefault: $isDefault, ')
          ..write('accountLast4: $accountLast4, ')
          ..write('debitLast4: $debitLast4, ')
          ..write('debitNetwork: $debitNetwork, ')
          ..write('debitCatalogueId: $debitCatalogueId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bank,
    label,
    hasDebitCard,
    upiEnabled,
    isDefault,
    accountLast4,
    debitLast4,
    debitNetwork,
    debitCatalogueId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.bank == this.bank &&
          other.label == this.label &&
          other.hasDebitCard == this.hasDebitCard &&
          other.upiEnabled == this.upiEnabled &&
          other.isDefault == this.isDefault &&
          other.accountLast4 == this.accountLast4 &&
          other.debitLast4 == this.debitLast4 &&
          other.debitNetwork == this.debitNetwork &&
          other.debitCatalogueId == this.debitCatalogueId);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> bank;
  final Value<String> label;
  final Value<bool> hasDebitCard;
  final Value<bool> upiEnabled;
  final Value<bool> isDefault;
  final Value<String?> accountLast4;
  final Value<String?> debitLast4;
  final Value<String?> debitNetwork;
  final Value<String?> debitCatalogueId;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.bank = const Value.absent(),
    this.label = const Value.absent(),
    this.hasDebitCard = const Value.absent(),
    this.upiEnabled = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.accountLast4 = const Value.absent(),
    this.debitLast4 = const Value.absent(),
    this.debitNetwork = const Value.absent(),
    this.debitCatalogueId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String bank,
    required String label,
    this.hasDebitCard = const Value.absent(),
    this.upiEnabled = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.accountLast4 = const Value.absent(),
    this.debitLast4 = const Value.absent(),
    this.debitNetwork = const Value.absent(),
    this.debitCatalogueId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bank = Value(bank),
       label = Value(label);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? bank,
    Expression<String>? label,
    Expression<bool>? hasDebitCard,
    Expression<bool>? upiEnabled,
    Expression<bool>? isDefault,
    Expression<String>? accountLast4,
    Expression<String>? debitLast4,
    Expression<String>? debitNetwork,
    Expression<String>? debitCatalogueId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bank != null) 'bank': bank,
      if (label != null) 'label': label,
      if (hasDebitCard != null) 'has_debit_card': hasDebitCard,
      if (upiEnabled != null) 'upi_enabled': upiEnabled,
      if (isDefault != null) 'is_default': isDefault,
      if (accountLast4 != null) 'account_last4': accountLast4,
      if (debitLast4 != null) 'debit_last4': debitLast4,
      if (debitNetwork != null) 'debit_network': debitNetwork,
      if (debitCatalogueId != null) 'debit_catalogue_id': debitCatalogueId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? bank,
    Value<String>? label,
    Value<bool>? hasDebitCard,
    Value<bool>? upiEnabled,
    Value<bool>? isDefault,
    Value<String?>? accountLast4,
    Value<String?>? debitLast4,
    Value<String?>? debitNetwork,
    Value<String?>? debitCatalogueId,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      bank: bank ?? this.bank,
      label: label ?? this.label,
      hasDebitCard: hasDebitCard ?? this.hasDebitCard,
      upiEnabled: upiEnabled ?? this.upiEnabled,
      isDefault: isDefault ?? this.isDefault,
      accountLast4: accountLast4 ?? this.accountLast4,
      debitLast4: debitLast4 ?? this.debitLast4,
      debitNetwork: debitNetwork ?? this.debitNetwork,
      debitCatalogueId: debitCatalogueId ?? this.debitCatalogueId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bank.present) {
      map['bank'] = Variable<String>(bank.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (hasDebitCard.present) {
      map['has_debit_card'] = Variable<bool>(hasDebitCard.value);
    }
    if (upiEnabled.present) {
      map['upi_enabled'] = Variable<bool>(upiEnabled.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (accountLast4.present) {
      map['account_last4'] = Variable<String>(accountLast4.value);
    }
    if (debitLast4.present) {
      map['debit_last4'] = Variable<String>(debitLast4.value);
    }
    if (debitNetwork.present) {
      map['debit_network'] = Variable<String>(debitNetwork.value);
    }
    if (debitCatalogueId.present) {
      map['debit_catalogue_id'] = Variable<String>(debitCatalogueId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('bank: $bank, ')
          ..write('label: $label, ')
          ..write('hasDebitCard: $hasDebitCard, ')
          ..write('upiEnabled: $upiEnabled, ')
          ..write('isDefault: $isDefault, ')
          ..write('accountLast4: $accountLast4, ')
          ..write('debitLast4: $debitLast4, ')
          ..write('debitNetwork: $debitNetwork, ')
          ..write('debitCatalogueId: $debitCatalogueId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentsTable extends Payments with TableInfo<$PaymentsTable, Payment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantNameMeta = const VerificationMeta(
    'merchantName',
  );
  @override
  late final GeneratedColumn<String> merchantName = GeneratedColumn<String>(
    'merchant_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mccMeta = const VerificationMeta('mcc');
  @override
  late final GeneratedColumn<String> mcc = GeneratedColumn<String>(
    'mcc',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _isPersonMeta = const VerificationMeta(
    'isPerson',
  );
  @override
  late final GeneratedColumn<bool> isPerson = GeneratedColumn<bool>(
    'is_person',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_person" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isInternationalMeta = const VerificationMeta(
    'isInternational',
  );
  @override
  late final GeneratedColumn<bool> isInternational = GeneratedColumn<bool>(
    'is_international',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_international" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _methodIdMeta = const VerificationMeta(
    'methodId',
  );
  @override
  late final GeneratedColumn<String> methodId = GeneratedColumn<String>(
    'method_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offerIdMeta = const VerificationMeta(
    'offerId',
  );
  @override
  late final GeneratedColumn<String> offerId = GeneratedColumn<String>(
    'offer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usedValuePaiseMeta = const VerificationMeta(
    'usedValuePaise',
  );
  @override
  late final GeneratedColumn<int> usedValuePaise = GeneratedColumn<int>(
    'used_value_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bestValuePaiseMeta = const VerificationMeta(
    'bestValuePaise',
  );
  @override
  late final GeneratedColumn<int> bestValuePaise = GeneratedColumn<int>(
    'best_value_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultValuePaiseMeta = const VerificationMeta(
    'defaultValuePaise',
  );
  @override
  late final GeneratedColumn<int> defaultValuePaise = GeneratedColumn<int>(
    'default_value_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rewardsPaiseMeta = const VerificationMeta(
    'rewardsPaise',
  );
  @override
  late final GeneratedColumn<int> rewardsPaise = GeneratedColumn<int>(
    'rewards_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extraDaysMeta = const VerificationMeta(
    'extraDays',
  );
  @override
  late final GeneratedColumn<int> extraDays = GeneratedColumn<int>(
    'extra_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('spend'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('clutch'),
  );
  static const VerificationMeta _rawMerchantMeta = const VerificationMeta(
    'rawMerchant',
  );
  @override
  late final GeneratedColumn<String> rawMerchant = GeneratedColumn<String>(
    'raw_merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _refNoMeta = const VerificationMeta('refNo');
  @override
  late final GeneratedColumn<String> refNo = GeneratedColumn<String>(
    'ref_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _excludedMeta = const VerificationMeta(
    'excluded',
  );
  @override
  late final GeneratedColumn<bool> excluded = GeneratedColumn<bool>(
    'excluded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("excluded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _splitOfMeta = const VerificationMeta(
    'splitOf',
  );
  @override
  late final GeneratedColumn<String> splitOf = GeneratedColumn<String>(
    'split_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _needsCheckMeta = const VerificationMeta(
    'needsCheck',
  );
  @override
  late final GeneratedColumn<bool> needsCheck = GeneratedColumn<bool>(
    'needs_check',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_check" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _refundOfMeta = const VerificationMeta(
    'refundOf',
  );
  @override
  late final GeneratedColumn<String> refundOf = GeneratedColumn<String>(
    'refund_of',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    at,
    amountPaise,
    merchantName,
    upiId,
    mcc,
    category,
    confidence,
    isPerson,
    channel,
    isInternational,
    methodId,
    offerId,
    usedValuePaise,
    bestValuePaise,
    defaultValuePaise,
    rewardsPaise,
    extraDays,
    direction,
    source,
    rawMerchant,
    last4,
    refNo,
    excluded,
    splitOf,
    note,
    tag,
    needsCheck,
    refundOf,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Payment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('merchant_name')) {
      context.handle(
        _merchantNameMeta,
        merchantName.isAcceptableOrUnknown(
          data['merchant_name']!,
          _merchantNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_merchantNameMeta);
    }
    if (data.containsKey('upi_id')) {
      context.handle(
        _upiIdMeta,
        upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta),
      );
    }
    if (data.containsKey('mcc')) {
      context.handle(
        _mccMeta,
        mcc.isAcceptableOrUnknown(data['mcc']!, _mccMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('is_person')) {
      context.handle(
        _isPersonMeta,
        isPerson.isAcceptableOrUnknown(data['is_person']!, _isPersonMeta),
      );
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('is_international')) {
      context.handle(
        _isInternationalMeta,
        isInternational.isAcceptableOrUnknown(
          data['is_international']!,
          _isInternationalMeta,
        ),
      );
    }
    if (data.containsKey('method_id')) {
      context.handle(
        _methodIdMeta,
        methodId.isAcceptableOrUnknown(data['method_id']!, _methodIdMeta),
      );
    } else if (isInserting) {
      context.missing(_methodIdMeta);
    }
    if (data.containsKey('offer_id')) {
      context.handle(
        _offerIdMeta,
        offerId.isAcceptableOrUnknown(data['offer_id']!, _offerIdMeta),
      );
    }
    if (data.containsKey('used_value_paise')) {
      context.handle(
        _usedValuePaiseMeta,
        usedValuePaise.isAcceptableOrUnknown(
          data['used_value_paise']!,
          _usedValuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_usedValuePaiseMeta);
    }
    if (data.containsKey('best_value_paise')) {
      context.handle(
        _bestValuePaiseMeta,
        bestValuePaise.isAcceptableOrUnknown(
          data['best_value_paise']!,
          _bestValuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bestValuePaiseMeta);
    }
    if (data.containsKey('default_value_paise')) {
      context.handle(
        _defaultValuePaiseMeta,
        defaultValuePaise.isAcceptableOrUnknown(
          data['default_value_paise']!,
          _defaultValuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultValuePaiseMeta);
    }
    if (data.containsKey('rewards_paise')) {
      context.handle(
        _rewardsPaiseMeta,
        rewardsPaise.isAcceptableOrUnknown(
          data['rewards_paise']!,
          _rewardsPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rewardsPaiseMeta);
    }
    if (data.containsKey('extra_days')) {
      context.handle(
        _extraDaysMeta,
        extraDays.isAcceptableOrUnknown(data['extra_days']!, _extraDaysMeta),
      );
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('raw_merchant')) {
      context.handle(
        _rawMerchantMeta,
        rawMerchant.isAcceptableOrUnknown(
          data['raw_merchant']!,
          _rawMerchantMeta,
        ),
      );
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    }
    if (data.containsKey('ref_no')) {
      context.handle(
        _refNoMeta,
        refNo.isAcceptableOrUnknown(data['ref_no']!, _refNoMeta),
      );
    }
    if (data.containsKey('excluded')) {
      context.handle(
        _excludedMeta,
        excluded.isAcceptableOrUnknown(data['excluded']!, _excludedMeta),
      );
    }
    if (data.containsKey('split_of')) {
      context.handle(
        _splitOfMeta,
        splitOf.isAcceptableOrUnknown(data['split_of']!, _splitOfMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    }
    if (data.containsKey('needs_check')) {
      context.handle(
        _needsCheckMeta,
        needsCheck.isAcceptableOrUnknown(data['needs_check']!, _needsCheckMeta),
      );
    }
    if (data.containsKey('refund_of')) {
      context.handle(
        _refundOfMeta,
        refundOf.isAcceptableOrUnknown(data['refund_of']!, _refundOfMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Payment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Payment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      merchantName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_name'],
      )!,
      upiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upi_id'],
      ),
      mcc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mcc'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      isPerson: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_person'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      isInternational: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_international'],
      )!,
      methodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method_id'],
      )!,
      offerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offer_id'],
      ),
      usedValuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}used_value_paise'],
      )!,
      bestValuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}best_value_paise'],
      )!,
      defaultValuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_value_paise'],
      )!,
      rewardsPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rewards_paise'],
      )!,
      extraDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}extra_days'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      rawMerchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_merchant'],
      ),
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      ),
      refNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ref_no'],
      ),
      excluded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}excluded'],
      )!,
      splitOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}split_of'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
      needsCheck: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_check'],
      )!,
      refundOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}refund_of'],
      ),
    );
  }

  @override
  $PaymentsTable createAlias(String alias) {
    return $PaymentsTable(attachedDatabase, alias);
  }
}

class Payment extends DataClass implements Insertable<Payment> {
  final String id;
  final DateTime at;
  final int amountPaise;
  final String merchantName;
  final String? upiId;
  final String? mcc;
  final String category;
  final double confidence;
  final bool isPerson;
  final String channel;
  final bool isInternational;
  final String methodId;
  final String? offerId;

  /// Values at confirm time, so savings never change when the catalogue does.
  final int usedValuePaise;
  final int bestValuePaise;
  final int defaultValuePaise;
  final int rewardsPaise;
  final int extraDays;
  final String direction;
  final String source;
  final String? rawMerchant;
  final String? last4;
  final String? refNo;
  final bool excluded;
  final String? splitOf;
  final String? note;

  /// v11: personal, work or savings.
  final String tag;

  /// v13: a question is open about it (see [PaymentQuestions]).
  final bool needsCheck;

  /// v13: a refund's purchase.
  final String? refundOf;
  const Payment({
    required this.id,
    required this.at,
    required this.amountPaise,
    required this.merchantName,
    this.upiId,
    this.mcc,
    required this.category,
    required this.confidence,
    required this.isPerson,
    required this.channel,
    required this.isInternational,
    required this.methodId,
    this.offerId,
    required this.usedValuePaise,
    required this.bestValuePaise,
    required this.defaultValuePaise,
    required this.rewardsPaise,
    required this.extraDays,
    required this.direction,
    required this.source,
    this.rawMerchant,
    this.last4,
    this.refNo,
    required this.excluded,
    this.splitOf,
    this.note,
    required this.tag,
    required this.needsCheck,
    this.refundOf,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['at'] = Variable<DateTime>(at);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['merchant_name'] = Variable<String>(merchantName);
    if (!nullToAbsent || upiId != null) {
      map['upi_id'] = Variable<String>(upiId);
    }
    if (!nullToAbsent || mcc != null) {
      map['mcc'] = Variable<String>(mcc);
    }
    map['category'] = Variable<String>(category);
    map['confidence'] = Variable<double>(confidence);
    map['is_person'] = Variable<bool>(isPerson);
    map['channel'] = Variable<String>(channel);
    map['is_international'] = Variable<bool>(isInternational);
    map['method_id'] = Variable<String>(methodId);
    if (!nullToAbsent || offerId != null) {
      map['offer_id'] = Variable<String>(offerId);
    }
    map['used_value_paise'] = Variable<int>(usedValuePaise);
    map['best_value_paise'] = Variable<int>(bestValuePaise);
    map['default_value_paise'] = Variable<int>(defaultValuePaise);
    map['rewards_paise'] = Variable<int>(rewardsPaise);
    map['extra_days'] = Variable<int>(extraDays);
    map['direction'] = Variable<String>(direction);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || rawMerchant != null) {
      map['raw_merchant'] = Variable<String>(rawMerchant);
    }
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    if (!nullToAbsent || refNo != null) {
      map['ref_no'] = Variable<String>(refNo);
    }
    map['excluded'] = Variable<bool>(excluded);
    if (!nullToAbsent || splitOf != null) {
      map['split_of'] = Variable<String>(splitOf);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['tag'] = Variable<String>(tag);
    map['needs_check'] = Variable<bool>(needsCheck);
    if (!nullToAbsent || refundOf != null) {
      map['refund_of'] = Variable<String>(refundOf);
    }
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      at: Value(at),
      amountPaise: Value(amountPaise),
      merchantName: Value(merchantName),
      upiId: upiId == null && nullToAbsent
          ? const Value.absent()
          : Value(upiId),
      mcc: mcc == null && nullToAbsent ? const Value.absent() : Value(mcc),
      category: Value(category),
      confidence: Value(confidence),
      isPerson: Value(isPerson),
      channel: Value(channel),
      isInternational: Value(isInternational),
      methodId: Value(methodId),
      offerId: offerId == null && nullToAbsent
          ? const Value.absent()
          : Value(offerId),
      usedValuePaise: Value(usedValuePaise),
      bestValuePaise: Value(bestValuePaise),
      defaultValuePaise: Value(defaultValuePaise),
      rewardsPaise: Value(rewardsPaise),
      extraDays: Value(extraDays),
      direction: Value(direction),
      source: Value(source),
      rawMerchant: rawMerchant == null && nullToAbsent
          ? const Value.absent()
          : Value(rawMerchant),
      last4: last4 == null && nullToAbsent
          ? const Value.absent()
          : Value(last4),
      refNo: refNo == null && nullToAbsent
          ? const Value.absent()
          : Value(refNo),
      excluded: Value(excluded),
      splitOf: splitOf == null && nullToAbsent
          ? const Value.absent()
          : Value(splitOf),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      tag: Value(tag),
      needsCheck: Value(needsCheck),
      refundOf: refundOf == null && nullToAbsent
          ? const Value.absent()
          : Value(refundOf),
    );
  }

  factory Payment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Payment(
      id: serializer.fromJson<String>(json['id']),
      at: serializer.fromJson<DateTime>(json['at']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      merchantName: serializer.fromJson<String>(json['merchantName']),
      upiId: serializer.fromJson<String?>(json['upiId']),
      mcc: serializer.fromJson<String?>(json['mcc']),
      category: serializer.fromJson<String>(json['category']),
      confidence: serializer.fromJson<double>(json['confidence']),
      isPerson: serializer.fromJson<bool>(json['isPerson']),
      channel: serializer.fromJson<String>(json['channel']),
      isInternational: serializer.fromJson<bool>(json['isInternational']),
      methodId: serializer.fromJson<String>(json['methodId']),
      offerId: serializer.fromJson<String?>(json['offerId']),
      usedValuePaise: serializer.fromJson<int>(json['usedValuePaise']),
      bestValuePaise: serializer.fromJson<int>(json['bestValuePaise']),
      defaultValuePaise: serializer.fromJson<int>(json['defaultValuePaise']),
      rewardsPaise: serializer.fromJson<int>(json['rewardsPaise']),
      extraDays: serializer.fromJson<int>(json['extraDays']),
      direction: serializer.fromJson<String>(json['direction']),
      source: serializer.fromJson<String>(json['source']),
      rawMerchant: serializer.fromJson<String?>(json['rawMerchant']),
      last4: serializer.fromJson<String?>(json['last4']),
      refNo: serializer.fromJson<String?>(json['refNo']),
      excluded: serializer.fromJson<bool>(json['excluded']),
      splitOf: serializer.fromJson<String?>(json['splitOf']),
      note: serializer.fromJson<String?>(json['note']),
      tag: serializer.fromJson<String>(json['tag']),
      needsCheck: serializer.fromJson<bool>(json['needsCheck']),
      refundOf: serializer.fromJson<String?>(json['refundOf']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'at': serializer.toJson<DateTime>(at),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'merchantName': serializer.toJson<String>(merchantName),
      'upiId': serializer.toJson<String?>(upiId),
      'mcc': serializer.toJson<String?>(mcc),
      'category': serializer.toJson<String>(category),
      'confidence': serializer.toJson<double>(confidence),
      'isPerson': serializer.toJson<bool>(isPerson),
      'channel': serializer.toJson<String>(channel),
      'isInternational': serializer.toJson<bool>(isInternational),
      'methodId': serializer.toJson<String>(methodId),
      'offerId': serializer.toJson<String?>(offerId),
      'usedValuePaise': serializer.toJson<int>(usedValuePaise),
      'bestValuePaise': serializer.toJson<int>(bestValuePaise),
      'defaultValuePaise': serializer.toJson<int>(defaultValuePaise),
      'rewardsPaise': serializer.toJson<int>(rewardsPaise),
      'extraDays': serializer.toJson<int>(extraDays),
      'direction': serializer.toJson<String>(direction),
      'source': serializer.toJson<String>(source),
      'rawMerchant': serializer.toJson<String?>(rawMerchant),
      'last4': serializer.toJson<String?>(last4),
      'refNo': serializer.toJson<String?>(refNo),
      'excluded': serializer.toJson<bool>(excluded),
      'splitOf': serializer.toJson<String?>(splitOf),
      'note': serializer.toJson<String?>(note),
      'tag': serializer.toJson<String>(tag),
      'needsCheck': serializer.toJson<bool>(needsCheck),
      'refundOf': serializer.toJson<String?>(refundOf),
    };
  }

  Payment copyWith({
    String? id,
    DateTime? at,
    int? amountPaise,
    String? merchantName,
    Value<String?> upiId = const Value.absent(),
    Value<String?> mcc = const Value.absent(),
    String? category,
    double? confidence,
    bool? isPerson,
    String? channel,
    bool? isInternational,
    String? methodId,
    Value<String?> offerId = const Value.absent(),
    int? usedValuePaise,
    int? bestValuePaise,
    int? defaultValuePaise,
    int? rewardsPaise,
    int? extraDays,
    String? direction,
    String? source,
    Value<String?> rawMerchant = const Value.absent(),
    Value<String?> last4 = const Value.absent(),
    Value<String?> refNo = const Value.absent(),
    bool? excluded,
    Value<String?> splitOf = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? tag,
    bool? needsCheck,
    Value<String?> refundOf = const Value.absent(),
  }) => Payment(
    id: id ?? this.id,
    at: at ?? this.at,
    amountPaise: amountPaise ?? this.amountPaise,
    merchantName: merchantName ?? this.merchantName,
    upiId: upiId.present ? upiId.value : this.upiId,
    mcc: mcc.present ? mcc.value : this.mcc,
    category: category ?? this.category,
    confidence: confidence ?? this.confidence,
    isPerson: isPerson ?? this.isPerson,
    channel: channel ?? this.channel,
    isInternational: isInternational ?? this.isInternational,
    methodId: methodId ?? this.methodId,
    offerId: offerId.present ? offerId.value : this.offerId,
    usedValuePaise: usedValuePaise ?? this.usedValuePaise,
    bestValuePaise: bestValuePaise ?? this.bestValuePaise,
    defaultValuePaise: defaultValuePaise ?? this.defaultValuePaise,
    rewardsPaise: rewardsPaise ?? this.rewardsPaise,
    extraDays: extraDays ?? this.extraDays,
    direction: direction ?? this.direction,
    source: source ?? this.source,
    rawMerchant: rawMerchant.present ? rawMerchant.value : this.rawMerchant,
    last4: last4.present ? last4.value : this.last4,
    refNo: refNo.present ? refNo.value : this.refNo,
    excluded: excluded ?? this.excluded,
    splitOf: splitOf.present ? splitOf.value : this.splitOf,
    note: note.present ? note.value : this.note,
    tag: tag ?? this.tag,
    needsCheck: needsCheck ?? this.needsCheck,
    refundOf: refundOf.present ? refundOf.value : this.refundOf,
  );
  Payment copyWithCompanion(PaymentsCompanion data) {
    return Payment(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      merchantName: data.merchantName.present
          ? data.merchantName.value
          : this.merchantName,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      mcc: data.mcc.present ? data.mcc.value : this.mcc,
      category: data.category.present ? data.category.value : this.category,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      isPerson: data.isPerson.present ? data.isPerson.value : this.isPerson,
      channel: data.channel.present ? data.channel.value : this.channel,
      isInternational: data.isInternational.present
          ? data.isInternational.value
          : this.isInternational,
      methodId: data.methodId.present ? data.methodId.value : this.methodId,
      offerId: data.offerId.present ? data.offerId.value : this.offerId,
      usedValuePaise: data.usedValuePaise.present
          ? data.usedValuePaise.value
          : this.usedValuePaise,
      bestValuePaise: data.bestValuePaise.present
          ? data.bestValuePaise.value
          : this.bestValuePaise,
      defaultValuePaise: data.defaultValuePaise.present
          ? data.defaultValuePaise.value
          : this.defaultValuePaise,
      rewardsPaise: data.rewardsPaise.present
          ? data.rewardsPaise.value
          : this.rewardsPaise,
      extraDays: data.extraDays.present ? data.extraDays.value : this.extraDays,
      direction: data.direction.present ? data.direction.value : this.direction,
      source: data.source.present ? data.source.value : this.source,
      rawMerchant: data.rawMerchant.present
          ? data.rawMerchant.value
          : this.rawMerchant,
      last4: data.last4.present ? data.last4.value : this.last4,
      refNo: data.refNo.present ? data.refNo.value : this.refNo,
      excluded: data.excluded.present ? data.excluded.value : this.excluded,
      splitOf: data.splitOf.present ? data.splitOf.value : this.splitOf,
      note: data.note.present ? data.note.value : this.note,
      tag: data.tag.present ? data.tag.value : this.tag,
      needsCheck: data.needsCheck.present
          ? data.needsCheck.value
          : this.needsCheck,
      refundOf: data.refundOf.present ? data.refundOf.value : this.refundOf,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Payment(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('merchantName: $merchantName, ')
          ..write('upiId: $upiId, ')
          ..write('mcc: $mcc, ')
          ..write('category: $category, ')
          ..write('confidence: $confidence, ')
          ..write('isPerson: $isPerson, ')
          ..write('channel: $channel, ')
          ..write('isInternational: $isInternational, ')
          ..write('methodId: $methodId, ')
          ..write('offerId: $offerId, ')
          ..write('usedValuePaise: $usedValuePaise, ')
          ..write('bestValuePaise: $bestValuePaise, ')
          ..write('defaultValuePaise: $defaultValuePaise, ')
          ..write('rewardsPaise: $rewardsPaise, ')
          ..write('extraDays: $extraDays, ')
          ..write('direction: $direction, ')
          ..write('source: $source, ')
          ..write('rawMerchant: $rawMerchant, ')
          ..write('last4: $last4, ')
          ..write('refNo: $refNo, ')
          ..write('excluded: $excluded, ')
          ..write('splitOf: $splitOf, ')
          ..write('note: $note, ')
          ..write('tag: $tag, ')
          ..write('needsCheck: $needsCheck, ')
          ..write('refundOf: $refundOf')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    at,
    amountPaise,
    merchantName,
    upiId,
    mcc,
    category,
    confidence,
    isPerson,
    channel,
    isInternational,
    methodId,
    offerId,
    usedValuePaise,
    bestValuePaise,
    defaultValuePaise,
    rewardsPaise,
    extraDays,
    direction,
    source,
    rawMerchant,
    last4,
    refNo,
    excluded,
    splitOf,
    note,
    tag,
    needsCheck,
    refundOf,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Payment &&
          other.id == this.id &&
          other.at == this.at &&
          other.amountPaise == this.amountPaise &&
          other.merchantName == this.merchantName &&
          other.upiId == this.upiId &&
          other.mcc == this.mcc &&
          other.category == this.category &&
          other.confidence == this.confidence &&
          other.isPerson == this.isPerson &&
          other.channel == this.channel &&
          other.isInternational == this.isInternational &&
          other.methodId == this.methodId &&
          other.offerId == this.offerId &&
          other.usedValuePaise == this.usedValuePaise &&
          other.bestValuePaise == this.bestValuePaise &&
          other.defaultValuePaise == this.defaultValuePaise &&
          other.rewardsPaise == this.rewardsPaise &&
          other.extraDays == this.extraDays &&
          other.direction == this.direction &&
          other.source == this.source &&
          other.rawMerchant == this.rawMerchant &&
          other.last4 == this.last4 &&
          other.refNo == this.refNo &&
          other.excluded == this.excluded &&
          other.splitOf == this.splitOf &&
          other.note == this.note &&
          other.tag == this.tag &&
          other.needsCheck == this.needsCheck &&
          other.refundOf == this.refundOf);
}

class PaymentsCompanion extends UpdateCompanion<Payment> {
  final Value<String> id;
  final Value<DateTime> at;
  final Value<int> amountPaise;
  final Value<String> merchantName;
  final Value<String?> upiId;
  final Value<String?> mcc;
  final Value<String> category;
  final Value<double> confidence;
  final Value<bool> isPerson;
  final Value<String> channel;
  final Value<bool> isInternational;
  final Value<String> methodId;
  final Value<String?> offerId;
  final Value<int> usedValuePaise;
  final Value<int> bestValuePaise;
  final Value<int> defaultValuePaise;
  final Value<int> rewardsPaise;
  final Value<int> extraDays;
  final Value<String> direction;
  final Value<String> source;
  final Value<String?> rawMerchant;
  final Value<String?> last4;
  final Value<String?> refNo;
  final Value<bool> excluded;
  final Value<String?> splitOf;
  final Value<String?> note;
  final Value<String> tag;
  final Value<bool> needsCheck;
  final Value<String?> refundOf;
  final Value<int> rowid;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.merchantName = const Value.absent(),
    this.upiId = const Value.absent(),
    this.mcc = const Value.absent(),
    this.category = const Value.absent(),
    this.confidence = const Value.absent(),
    this.isPerson = const Value.absent(),
    this.channel = const Value.absent(),
    this.isInternational = const Value.absent(),
    this.methodId = const Value.absent(),
    this.offerId = const Value.absent(),
    this.usedValuePaise = const Value.absent(),
    this.bestValuePaise = const Value.absent(),
    this.defaultValuePaise = const Value.absent(),
    this.rewardsPaise = const Value.absent(),
    this.extraDays = const Value.absent(),
    this.direction = const Value.absent(),
    this.source = const Value.absent(),
    this.rawMerchant = const Value.absent(),
    this.last4 = const Value.absent(),
    this.refNo = const Value.absent(),
    this.excluded = const Value.absent(),
    this.splitOf = const Value.absent(),
    this.note = const Value.absent(),
    this.tag = const Value.absent(),
    this.needsCheck = const Value.absent(),
    this.refundOf = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentsCompanion.insert({
    required String id,
    required DateTime at,
    required int amountPaise,
    required String merchantName,
    this.upiId = const Value.absent(),
    this.mcc = const Value.absent(),
    required String category,
    this.confidence = const Value.absent(),
    this.isPerson = const Value.absent(),
    required String channel,
    this.isInternational = const Value.absent(),
    required String methodId,
    this.offerId = const Value.absent(),
    required int usedValuePaise,
    required int bestValuePaise,
    required int defaultValuePaise,
    required int rewardsPaise,
    this.extraDays = const Value.absent(),
    this.direction = const Value.absent(),
    this.source = const Value.absent(),
    this.rawMerchant = const Value.absent(),
    this.last4 = const Value.absent(),
    this.refNo = const Value.absent(),
    this.excluded = const Value.absent(),
    this.splitOf = const Value.absent(),
    this.note = const Value.absent(),
    this.tag = const Value.absent(),
    this.needsCheck = const Value.absent(),
    this.refundOf = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       at = Value(at),
       amountPaise = Value(amountPaise),
       merchantName = Value(merchantName),
       category = Value(category),
       channel = Value(channel),
       methodId = Value(methodId),
       usedValuePaise = Value(usedValuePaise),
       bestValuePaise = Value(bestValuePaise),
       defaultValuePaise = Value(defaultValuePaise),
       rewardsPaise = Value(rewardsPaise);
  static Insertable<Payment> custom({
    Expression<String>? id,
    Expression<DateTime>? at,
    Expression<int>? amountPaise,
    Expression<String>? merchantName,
    Expression<String>? upiId,
    Expression<String>? mcc,
    Expression<String>? category,
    Expression<double>? confidence,
    Expression<bool>? isPerson,
    Expression<String>? channel,
    Expression<bool>? isInternational,
    Expression<String>? methodId,
    Expression<String>? offerId,
    Expression<int>? usedValuePaise,
    Expression<int>? bestValuePaise,
    Expression<int>? defaultValuePaise,
    Expression<int>? rewardsPaise,
    Expression<int>? extraDays,
    Expression<String>? direction,
    Expression<String>? source,
    Expression<String>? rawMerchant,
    Expression<String>? last4,
    Expression<String>? refNo,
    Expression<bool>? excluded,
    Expression<String>? splitOf,
    Expression<String>? note,
    Expression<String>? tag,
    Expression<bool>? needsCheck,
    Expression<String>? refundOf,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (merchantName != null) 'merchant_name': merchantName,
      if (upiId != null) 'upi_id': upiId,
      if (mcc != null) 'mcc': mcc,
      if (category != null) 'category': category,
      if (confidence != null) 'confidence': confidence,
      if (isPerson != null) 'is_person': isPerson,
      if (channel != null) 'channel': channel,
      if (isInternational != null) 'is_international': isInternational,
      if (methodId != null) 'method_id': methodId,
      if (offerId != null) 'offer_id': offerId,
      if (usedValuePaise != null) 'used_value_paise': usedValuePaise,
      if (bestValuePaise != null) 'best_value_paise': bestValuePaise,
      if (defaultValuePaise != null) 'default_value_paise': defaultValuePaise,
      if (rewardsPaise != null) 'rewards_paise': rewardsPaise,
      if (extraDays != null) 'extra_days': extraDays,
      if (direction != null) 'direction': direction,
      if (source != null) 'source': source,
      if (rawMerchant != null) 'raw_merchant': rawMerchant,
      if (last4 != null) 'last4': last4,
      if (refNo != null) 'ref_no': refNo,
      if (excluded != null) 'excluded': excluded,
      if (splitOf != null) 'split_of': splitOf,
      if (note != null) 'note': note,
      if (tag != null) 'tag': tag,
      if (needsCheck != null) 'needs_check': needsCheck,
      if (refundOf != null) 'refund_of': refundOf,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? at,
    Value<int>? amountPaise,
    Value<String>? merchantName,
    Value<String?>? upiId,
    Value<String?>? mcc,
    Value<String>? category,
    Value<double>? confidence,
    Value<bool>? isPerson,
    Value<String>? channel,
    Value<bool>? isInternational,
    Value<String>? methodId,
    Value<String?>? offerId,
    Value<int>? usedValuePaise,
    Value<int>? bestValuePaise,
    Value<int>? defaultValuePaise,
    Value<int>? rewardsPaise,
    Value<int>? extraDays,
    Value<String>? direction,
    Value<String>? source,
    Value<String?>? rawMerchant,
    Value<String?>? last4,
    Value<String?>? refNo,
    Value<bool>? excluded,
    Value<String?>? splitOf,
    Value<String?>? note,
    Value<String>? tag,
    Value<bool>? needsCheck,
    Value<String?>? refundOf,
    Value<int>? rowid,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      amountPaise: amountPaise ?? this.amountPaise,
      merchantName: merchantName ?? this.merchantName,
      upiId: upiId ?? this.upiId,
      mcc: mcc ?? this.mcc,
      category: category ?? this.category,
      confidence: confidence ?? this.confidence,
      isPerson: isPerson ?? this.isPerson,
      channel: channel ?? this.channel,
      isInternational: isInternational ?? this.isInternational,
      methodId: methodId ?? this.methodId,
      offerId: offerId ?? this.offerId,
      usedValuePaise: usedValuePaise ?? this.usedValuePaise,
      bestValuePaise: bestValuePaise ?? this.bestValuePaise,
      defaultValuePaise: defaultValuePaise ?? this.defaultValuePaise,
      rewardsPaise: rewardsPaise ?? this.rewardsPaise,
      extraDays: extraDays ?? this.extraDays,
      direction: direction ?? this.direction,
      source: source ?? this.source,
      rawMerchant: rawMerchant ?? this.rawMerchant,
      last4: last4 ?? this.last4,
      refNo: refNo ?? this.refNo,
      excluded: excluded ?? this.excluded,
      splitOf: splitOf ?? this.splitOf,
      note: note ?? this.note,
      tag: tag ?? this.tag,
      needsCheck: needsCheck ?? this.needsCheck,
      refundOf: refundOf ?? this.refundOf,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (merchantName.present) {
      map['merchant_name'] = Variable<String>(merchantName.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (mcc.present) {
      map['mcc'] = Variable<String>(mcc.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (isPerson.present) {
      map['is_person'] = Variable<bool>(isPerson.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (isInternational.present) {
      map['is_international'] = Variable<bool>(isInternational.value);
    }
    if (methodId.present) {
      map['method_id'] = Variable<String>(methodId.value);
    }
    if (offerId.present) {
      map['offer_id'] = Variable<String>(offerId.value);
    }
    if (usedValuePaise.present) {
      map['used_value_paise'] = Variable<int>(usedValuePaise.value);
    }
    if (bestValuePaise.present) {
      map['best_value_paise'] = Variable<int>(bestValuePaise.value);
    }
    if (defaultValuePaise.present) {
      map['default_value_paise'] = Variable<int>(defaultValuePaise.value);
    }
    if (rewardsPaise.present) {
      map['rewards_paise'] = Variable<int>(rewardsPaise.value);
    }
    if (extraDays.present) {
      map['extra_days'] = Variable<int>(extraDays.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rawMerchant.present) {
      map['raw_merchant'] = Variable<String>(rawMerchant.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (refNo.present) {
      map['ref_no'] = Variable<String>(refNo.value);
    }
    if (excluded.present) {
      map['excluded'] = Variable<bool>(excluded.value);
    }
    if (splitOf.present) {
      map['split_of'] = Variable<String>(splitOf.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (needsCheck.present) {
      map['needs_check'] = Variable<bool>(needsCheck.value);
    }
    if (refundOf.present) {
      map['refund_of'] = Variable<String>(refundOf.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('merchantName: $merchantName, ')
          ..write('upiId: $upiId, ')
          ..write('mcc: $mcc, ')
          ..write('category: $category, ')
          ..write('confidence: $confidence, ')
          ..write('isPerson: $isPerson, ')
          ..write('channel: $channel, ')
          ..write('isInternational: $isInternational, ')
          ..write('methodId: $methodId, ')
          ..write('offerId: $offerId, ')
          ..write('usedValuePaise: $usedValuePaise, ')
          ..write('bestValuePaise: $bestValuePaise, ')
          ..write('defaultValuePaise: $defaultValuePaise, ')
          ..write('rewardsPaise: $rewardsPaise, ')
          ..write('extraDays: $extraDays, ')
          ..write('direction: $direction, ')
          ..write('source: $source, ')
          ..write('rawMerchant: $rawMerchant, ')
          ..write('last4: $last4, ')
          ..write('refNo: $refNo, ')
          ..write('excluded: $excluded, ')
          ..write('splitOf: $splitOf, ')
          ..write('note: $note, ')
          ..write('tag: $tag, ')
          ..write('needsCheck: $needsCheck, ')
          ..write('refundOf: $refundOf, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SuggestionsTable extends Suggestions
    with TableInfo<$SuggestionsTable, Suggestion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SuggestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bestMethodIdMeta = const VerificationMeta(
    'bestMethodId',
  );
  @override
  late final GeneratedColumn<String> bestMethodId = GeneratedColumn<String>(
    'best_method_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bestValuePaiseMeta = const VerificationMeta(
    'bestValuePaise',
  );
  @override
  late final GeneratedColumn<int> bestValuePaise = GeneratedColumn<int>(
    'best_value_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultValuePaiseMeta = const VerificationMeta(
    'defaultValuePaise',
  );
  @override
  late final GeneratedColumn<int> defaultValuePaise = GeneratedColumn<int>(
    'default_value_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    at,
    bestMethodId,
    bestValuePaise,
    defaultValuePaise,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suggestions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Suggestion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('best_method_id')) {
      context.handle(
        _bestMethodIdMeta,
        bestMethodId.isAcceptableOrUnknown(
          data['best_method_id']!,
          _bestMethodIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bestMethodIdMeta);
    }
    if (data.containsKey('best_value_paise')) {
      context.handle(
        _bestValuePaiseMeta,
        bestValuePaise.isAcceptableOrUnknown(
          data['best_value_paise']!,
          _bestValuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bestValuePaiseMeta);
    }
    if (data.containsKey('default_value_paise')) {
      context.handle(
        _defaultValuePaiseMeta,
        defaultValuePaise.isAcceptableOrUnknown(
          data['default_value_paise']!,
          _defaultValuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultValuePaiseMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Suggestion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Suggestion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      bestMethodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}best_method_id'],
      )!,
      bestValuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}best_value_paise'],
      )!,
      defaultValuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_value_paise'],
      )!,
    );
  }

  @override
  $SuggestionsTable createAlias(String alias) {
    return $SuggestionsTable(attachedDatabase, alias);
  }
}

class Suggestion extends DataClass implements Insertable<Suggestion> {
  final int id;
  final DateTime at;
  final String bestMethodId;
  final int bestValuePaise;
  final int defaultValuePaise;
  const Suggestion({
    required this.id,
    required this.at,
    required this.bestMethodId,
    required this.bestValuePaise,
    required this.defaultValuePaise,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<DateTime>(at);
    map['best_method_id'] = Variable<String>(bestMethodId);
    map['best_value_paise'] = Variable<int>(bestValuePaise);
    map['default_value_paise'] = Variable<int>(defaultValuePaise);
    return map;
  }

  SuggestionsCompanion toCompanion(bool nullToAbsent) {
    return SuggestionsCompanion(
      id: Value(id),
      at: Value(at),
      bestMethodId: Value(bestMethodId),
      bestValuePaise: Value(bestValuePaise),
      defaultValuePaise: Value(defaultValuePaise),
    );
  }

  factory Suggestion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Suggestion(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<DateTime>(json['at']),
      bestMethodId: serializer.fromJson<String>(json['bestMethodId']),
      bestValuePaise: serializer.fromJson<int>(json['bestValuePaise']),
      defaultValuePaise: serializer.fromJson<int>(json['defaultValuePaise']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<DateTime>(at),
      'bestMethodId': serializer.toJson<String>(bestMethodId),
      'bestValuePaise': serializer.toJson<int>(bestValuePaise),
      'defaultValuePaise': serializer.toJson<int>(defaultValuePaise),
    };
  }

  Suggestion copyWith({
    int? id,
    DateTime? at,
    String? bestMethodId,
    int? bestValuePaise,
    int? defaultValuePaise,
  }) => Suggestion(
    id: id ?? this.id,
    at: at ?? this.at,
    bestMethodId: bestMethodId ?? this.bestMethodId,
    bestValuePaise: bestValuePaise ?? this.bestValuePaise,
    defaultValuePaise: defaultValuePaise ?? this.defaultValuePaise,
  );
  Suggestion copyWithCompanion(SuggestionsCompanion data) {
    return Suggestion(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      bestMethodId: data.bestMethodId.present
          ? data.bestMethodId.value
          : this.bestMethodId,
      bestValuePaise: data.bestValuePaise.present
          ? data.bestValuePaise.value
          : this.bestValuePaise,
      defaultValuePaise: data.defaultValuePaise.present
          ? data.defaultValuePaise.value
          : this.defaultValuePaise,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Suggestion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('bestMethodId: $bestMethodId, ')
          ..write('bestValuePaise: $bestValuePaise, ')
          ..write('defaultValuePaise: $defaultValuePaise')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, at, bestMethodId, bestValuePaise, defaultValuePaise);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Suggestion &&
          other.id == this.id &&
          other.at == this.at &&
          other.bestMethodId == this.bestMethodId &&
          other.bestValuePaise == this.bestValuePaise &&
          other.defaultValuePaise == this.defaultValuePaise);
}

class SuggestionsCompanion extends UpdateCompanion<Suggestion> {
  final Value<int> id;
  final Value<DateTime> at;
  final Value<String> bestMethodId;
  final Value<int> bestValuePaise;
  final Value<int> defaultValuePaise;
  const SuggestionsCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.bestMethodId = const Value.absent(),
    this.bestValuePaise = const Value.absent(),
    this.defaultValuePaise = const Value.absent(),
  });
  SuggestionsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime at,
    required String bestMethodId,
    required int bestValuePaise,
    required int defaultValuePaise,
  }) : at = Value(at),
       bestMethodId = Value(bestMethodId),
       bestValuePaise = Value(bestValuePaise),
       defaultValuePaise = Value(defaultValuePaise);
  static Insertable<Suggestion> custom({
    Expression<int>? id,
    Expression<DateTime>? at,
    Expression<String>? bestMethodId,
    Expression<int>? bestValuePaise,
    Expression<int>? defaultValuePaise,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (bestMethodId != null) 'best_method_id': bestMethodId,
      if (bestValuePaise != null) 'best_value_paise': bestValuePaise,
      if (defaultValuePaise != null) 'default_value_paise': defaultValuePaise,
    });
  }

  SuggestionsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? at,
    Value<String>? bestMethodId,
    Value<int>? bestValuePaise,
    Value<int>? defaultValuePaise,
  }) {
    return SuggestionsCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      bestMethodId: bestMethodId ?? this.bestMethodId,
      bestValuePaise: bestValuePaise ?? this.bestValuePaise,
      defaultValuePaise: defaultValuePaise ?? this.defaultValuePaise,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (bestMethodId.present) {
      map['best_method_id'] = Variable<String>(bestMethodId.value);
    }
    if (bestValuePaise.present) {
      map['best_value_paise'] = Variable<int>(bestValuePaise.value);
    }
    if (defaultValuePaise.present) {
      map['default_value_paise'] = Variable<int>(defaultValuePaise.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionsCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('bestMethodId: $bestMethodId, ')
          ..write('bestValuePaise: $bestValuePaise, ')
          ..write('defaultValuePaise: $defaultValuePaise')
          ..write(')'))
        .toString();
  }
}

class $MerchantOverridesTable extends MerchantOverrides
    with TableInfo<$MerchantOverridesTable, MerchantOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _payeeKeyMeta = const VerificationMeta(
    'payeeKey',
  );
  @override
  late final GeneratedColumn<String> payeeKey = GeneratedColumn<String>(
    'payee_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [payeeKey, category];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('payee_key')) {
      context.handle(
        _payeeKeyMeta,
        payeeKey.isAcceptableOrUnknown(data['payee_key']!, _payeeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeKeyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {payeeKey};
  @override
  MerchantOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantOverride(
      payeeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_key'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
    );
  }

  @override
  $MerchantOverridesTable createAlias(String alias) {
    return $MerchantOverridesTable(attachedDatabase, alias);
  }
}

class MerchantOverride extends DataClass
    implements Insertable<MerchantOverride> {
  final String payeeKey;
  final String category;
  const MerchantOverride({required this.payeeKey, required this.category});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['payee_key'] = Variable<String>(payeeKey);
    map['category'] = Variable<String>(category);
    return map;
  }

  MerchantOverridesCompanion toCompanion(bool nullToAbsent) {
    return MerchantOverridesCompanion(
      payeeKey: Value(payeeKey),
      category: Value(category),
    );
  }

  factory MerchantOverride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantOverride(
      payeeKey: serializer.fromJson<String>(json['payeeKey']),
      category: serializer.fromJson<String>(json['category']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'payeeKey': serializer.toJson<String>(payeeKey),
      'category': serializer.toJson<String>(category),
    };
  }

  MerchantOverride copyWith({String? payeeKey, String? category}) =>
      MerchantOverride(
        payeeKey: payeeKey ?? this.payeeKey,
        category: category ?? this.category,
      );
  MerchantOverride copyWithCompanion(MerchantOverridesCompanion data) {
    return MerchantOverride(
      payeeKey: data.payeeKey.present ? data.payeeKey.value : this.payeeKey,
      category: data.category.present ? data.category.value : this.category,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantOverride(')
          ..write('payeeKey: $payeeKey, ')
          ..write('category: $category')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(payeeKey, category);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantOverride &&
          other.payeeKey == this.payeeKey &&
          other.category == this.category);
}

class MerchantOverridesCompanion extends UpdateCompanion<MerchantOverride> {
  final Value<String> payeeKey;
  final Value<String> category;
  final Value<int> rowid;
  const MerchantOverridesCompanion({
    this.payeeKey = const Value.absent(),
    this.category = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantOverridesCompanion.insert({
    required String payeeKey,
    required String category,
    this.rowid = const Value.absent(),
  }) : payeeKey = Value(payeeKey),
       category = Value(category);
  static Insertable<MerchantOverride> custom({
    Expression<String>? payeeKey,
    Expression<String>? category,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (payeeKey != null) 'payee_key': payeeKey,
      if (category != null) 'category': category,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantOverridesCompanion copyWith({
    Value<String>? payeeKey,
    Value<String>? category,
    Value<int>? rowid,
  }) {
    return MerchantOverridesCompanion(
      payeeKey: payeeKey ?? this.payeeKey,
      category: category ?? this.category,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (payeeKey.present) {
      map['payee_key'] = Variable<String>(payeeKey.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantOverridesCompanion(')
          ..write('payeeKey: $payeeKey, ')
          ..write('category: $category, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogueCacheTable extends CatalogueCache
    with TableInfo<$CatalogueCacheTable, CatalogueCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogueCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousJsonMeta = const VerificationMeta(
    'previousJson',
  );
  @override
  late final GeneratedColumn<String> previousJson = GeneratedColumn<String>(
    'previous_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
    'etag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastCheckAtMeta = const VerificationMeta(
    'lastCheckAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastCheckAt = GeneratedColumn<DateTime>(
    'last_check_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    json,
    previousJson,
    etag,
    version,
    fetchedAt,
    lastCheckAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalogue_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogueCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('previous_json')) {
      context.handle(
        _previousJsonMeta,
        previousJson.isAcceptableOrUnknown(
          data['previous_json']!,
          _previousJsonMeta,
        ),
      );
    }
    if (data.containsKey('etag')) {
      context.handle(
        _etagMeta,
        etag.isAcceptableOrUnknown(data['etag']!, _etagMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('last_check_at')) {
      context.handle(
        _lastCheckAtMeta,
        lastCheckAt.isAcceptableOrUnknown(
          data['last_check_at']!,
          _lastCheckAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogueCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogueCacheData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      previousJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_json'],
      ),
      etag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etag'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      lastCheckAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_check_at'],
      ),
    );
  }

  @override
  $CatalogueCacheTable createAlias(String alias) {
    return $CatalogueCacheTable(attachedDatabase, alias);
  }
}

class CatalogueCacheData extends DataClass
    implements Insertable<CatalogueCacheData> {
  final int id;
  final String json;
  final String? previousJson;
  final String? etag;
  final String version;
  final DateTime fetchedAt;
  final DateTime? lastCheckAt;
  const CatalogueCacheData({
    required this.id,
    required this.json,
    this.previousJson,
    this.etag,
    required this.version,
    required this.fetchedAt,
    this.lastCheckAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['json'] = Variable<String>(json);
    if (!nullToAbsent || previousJson != null) {
      map['previous_json'] = Variable<String>(previousJson);
    }
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    map['version'] = Variable<String>(version);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || lastCheckAt != null) {
      map['last_check_at'] = Variable<DateTime>(lastCheckAt);
    }
    return map;
  }

  CatalogueCacheCompanion toCompanion(bool nullToAbsent) {
    return CatalogueCacheCompanion(
      id: Value(id),
      json: Value(json),
      previousJson: previousJson == null && nullToAbsent
          ? const Value.absent()
          : Value(previousJson),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      version: Value(version),
      fetchedAt: Value(fetchedAt),
      lastCheckAt: lastCheckAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCheckAt),
    );
  }

  factory CatalogueCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogueCacheData(
      id: serializer.fromJson<int>(json['id']),
      json: serializer.fromJson<String>(json['json']),
      previousJson: serializer.fromJson<String?>(json['previousJson']),
      etag: serializer.fromJson<String?>(json['etag']),
      version: serializer.fromJson<String>(json['version']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      lastCheckAt: serializer.fromJson<DateTime?>(json['lastCheckAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'json': serializer.toJson<String>(json),
      'previousJson': serializer.toJson<String?>(previousJson),
      'etag': serializer.toJson<String?>(etag),
      'version': serializer.toJson<String>(version),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'lastCheckAt': serializer.toJson<DateTime?>(lastCheckAt),
    };
  }

  CatalogueCacheData copyWith({
    int? id,
    String? json,
    Value<String?> previousJson = const Value.absent(),
    Value<String?> etag = const Value.absent(),
    String? version,
    DateTime? fetchedAt,
    Value<DateTime?> lastCheckAt = const Value.absent(),
  }) => CatalogueCacheData(
    id: id ?? this.id,
    json: json ?? this.json,
    previousJson: previousJson.present ? previousJson.value : this.previousJson,
    etag: etag.present ? etag.value : this.etag,
    version: version ?? this.version,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    lastCheckAt: lastCheckAt.present ? lastCheckAt.value : this.lastCheckAt,
  );
  CatalogueCacheData copyWithCompanion(CatalogueCacheCompanion data) {
    return CatalogueCacheData(
      id: data.id.present ? data.id.value : this.id,
      json: data.json.present ? data.json.value : this.json,
      previousJson: data.previousJson.present
          ? data.previousJson.value
          : this.previousJson,
      etag: data.etag.present ? data.etag.value : this.etag,
      version: data.version.present ? data.version.value : this.version,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      lastCheckAt: data.lastCheckAt.present
          ? data.lastCheckAt.value
          : this.lastCheckAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogueCacheData(')
          ..write('id: $id, ')
          ..write('json: $json, ')
          ..write('previousJson: $previousJson, ')
          ..write('etag: $etag, ')
          ..write('version: $version, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('lastCheckAt: $lastCheckAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    json,
    previousJson,
    etag,
    version,
    fetchedAt,
    lastCheckAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogueCacheData &&
          other.id == this.id &&
          other.json == this.json &&
          other.previousJson == this.previousJson &&
          other.etag == this.etag &&
          other.version == this.version &&
          other.fetchedAt == this.fetchedAt &&
          other.lastCheckAt == this.lastCheckAt);
}

class CatalogueCacheCompanion extends UpdateCompanion<CatalogueCacheData> {
  final Value<int> id;
  final Value<String> json;
  final Value<String?> previousJson;
  final Value<String?> etag;
  final Value<String> version;
  final Value<DateTime> fetchedAt;
  final Value<DateTime?> lastCheckAt;
  const CatalogueCacheCompanion({
    this.id = const Value.absent(),
    this.json = const Value.absent(),
    this.previousJson = const Value.absent(),
    this.etag = const Value.absent(),
    this.version = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.lastCheckAt = const Value.absent(),
  });
  CatalogueCacheCompanion.insert({
    this.id = const Value.absent(),
    required String json,
    this.previousJson = const Value.absent(),
    this.etag = const Value.absent(),
    required String version,
    required DateTime fetchedAt,
    this.lastCheckAt = const Value.absent(),
  }) : json = Value(json),
       version = Value(version),
       fetchedAt = Value(fetchedAt);
  static Insertable<CatalogueCacheData> custom({
    Expression<int>? id,
    Expression<String>? json,
    Expression<String>? previousJson,
    Expression<String>? etag,
    Expression<String>? version,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? lastCheckAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (json != null) 'json': json,
      if (previousJson != null) 'previous_json': previousJson,
      if (etag != null) 'etag': etag,
      if (version != null) 'version': version,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (lastCheckAt != null) 'last_check_at': lastCheckAt,
    });
  }

  CatalogueCacheCompanion copyWith({
    Value<int>? id,
    Value<String>? json,
    Value<String?>? previousJson,
    Value<String?>? etag,
    Value<String>? version,
    Value<DateTime>? fetchedAt,
    Value<DateTime?>? lastCheckAt,
  }) {
    return CatalogueCacheCompanion(
      id: id ?? this.id,
      json: json ?? this.json,
      previousJson: previousJson ?? this.previousJson,
      etag: etag ?? this.etag,
      version: version ?? this.version,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      lastCheckAt: lastCheckAt ?? this.lastCheckAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (previousJson.present) {
      map['previous_json'] = Variable<String>(previousJson.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (lastCheckAt.present) {
      map['last_check_at'] = Variable<DateTime>(lastCheckAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogueCacheCompanion(')
          ..write('id: $id, ')
          ..write('json: $json, ')
          ..write('previousJson: $previousJson, ')
          ..write('etag: $etag, ')
          ..write('version: $version, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('lastCheckAt: $lastCheckAt')
          ..write(')'))
        .toString();
  }
}

class $SeenAlertsTable extends SeenAlerts
    with TableInfo<$SeenAlertsTable, SeenAlert> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeenAlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dismissedMeta = const VerificationMeta(
    'dismissed',
  );
  @override
  late final GeneratedColumn<bool> dismissed = GeneratedColumn<bool>(
    'dismissed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dismissed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, dismissed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seen_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeenAlert> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('dismissed')) {
      context.handle(
        _dismissedMeta,
        dismissed.isAcceptableOrUnknown(data['dismissed']!, _dismissedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeenAlert map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenAlert(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      dismissed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dismissed'],
      )!,
    );
  }

  @override
  $SeenAlertsTable createAlias(String alias) {
    return $SeenAlertsTable(attachedDatabase, alias);
  }
}

class SeenAlert extends DataClass implements Insertable<SeenAlert> {
  final String id;
  final bool dismissed;
  const SeenAlert({required this.id, required this.dismissed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['dismissed'] = Variable<bool>(dismissed);
    return map;
  }

  SeenAlertsCompanion toCompanion(bool nullToAbsent) {
    return SeenAlertsCompanion(id: Value(id), dismissed: Value(dismissed));
  }

  factory SeenAlert.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenAlert(
      id: serializer.fromJson<String>(json['id']),
      dismissed: serializer.fromJson<bool>(json['dismissed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'dismissed': serializer.toJson<bool>(dismissed),
    };
  }

  SeenAlert copyWith({String? id, bool? dismissed}) =>
      SeenAlert(id: id ?? this.id, dismissed: dismissed ?? this.dismissed);
  SeenAlert copyWithCompanion(SeenAlertsCompanion data) {
    return SeenAlert(
      id: data.id.present ? data.id.value : this.id,
      dismissed: data.dismissed.present ? data.dismissed.value : this.dismissed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenAlert(')
          ..write('id: $id, ')
          ..write('dismissed: $dismissed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dismissed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeenAlert &&
          other.id == this.id &&
          other.dismissed == this.dismissed);
}

class SeenAlertsCompanion extends UpdateCompanion<SeenAlert> {
  final Value<String> id;
  final Value<bool> dismissed;
  final Value<int> rowid;
  const SeenAlertsCompanion({
    this.id = const Value.absent(),
    this.dismissed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeenAlertsCompanion.insert({
    required String id,
    this.dismissed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<SeenAlert> custom({
    Expression<String>? id,
    Expression<bool>? dismissed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dismissed != null) 'dismissed': dismissed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeenAlertsCompanion copyWith({
    Value<String>? id,
    Value<bool>? dismissed,
    Value<int>? rowid,
  }) {
    return SeenAlertsCompanion(
      id: id ?? this.id,
      dismissed: dismissed ?? this.dismissed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (dismissed.present) {
      map['dismissed'] = Variable<bool>(dismissed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeenAlertsCompanion(')
          ..write('id: $id, ')
          ..write('dismissed: $dismissed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, Setting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Setting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Setting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Setting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class Setting extends DataClass implements Insertable<Setting> {
  final String key;
  final String value;
  const Setting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory Setting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Setting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  Setting copyWith({String? key, String? value}) =>
      Setting(key: key ?? this.key, value: value ?? this.value);
  Setting copyWithCompanion(SettingsCompanion data) {
    return Setting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Setting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Setting && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<Setting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<Setting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StatementsTable extends Statements
    with TableInfo<$StatementsTable, StatementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statementDateMeta = const VerificationMeta(
    'statementDate',
  );
  @override
  late final GeneratedColumn<DateTime> statementDate =
      GeneratedColumn<DateTime>(
        'statement_date',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalDuePaiseMeta = const VerificationMeta(
    'totalDuePaise',
  );
  @override
  late final GeneratedColumn<int> totalDuePaise = GeneratedColumn<int>(
    'total_due_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minDuePaiseMeta = const VerificationMeta(
    'minDuePaise',
  );
  @override
  late final GeneratedColumn<int> minDuePaise = GeneratedColumn<int>(
    'min_due_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pointsBalanceMeta = const VerificationMeta(
    'pointsBalance',
  );
  @override
  late final GeneratedColumn<int> pointsBalance = GeneratedColumn<int>(
    'points_balance',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidOnMeta = const VerificationMeta('paidOn');
  @override
  late final GeneratedColumn<DateTime> paidOn = GeneratedColumn<DateTime>(
    'paid_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    cardId,
    statementDate,
    dueDate,
    totalDuePaise,
    minDuePaise,
    pointsBalance,
    paidOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'statements';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('statement_date')) {
      context.handle(
        _statementDateMeta,
        statementDate.isAcceptableOrUnknown(
          data['statement_date']!,
          _statementDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_statementDateMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('total_due_paise')) {
      context.handle(
        _totalDuePaiseMeta,
        totalDuePaise.isAcceptableOrUnknown(
          data['total_due_paise']!,
          _totalDuePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalDuePaiseMeta);
    }
    if (data.containsKey('min_due_paise')) {
      context.handle(
        _minDuePaiseMeta,
        minDuePaise.isAcceptableOrUnknown(
          data['min_due_paise']!,
          _minDuePaiseMeta,
        ),
      );
    }
    if (data.containsKey('points_balance')) {
      context.handle(
        _pointsBalanceMeta,
        pointsBalance.isAcceptableOrUnknown(
          data['points_balance']!,
          _pointsBalanceMeta,
        ),
      );
    }
    if (data.containsKey('paid_on')) {
      context.handle(
        _paidOnMeta,
        paidOn.isAcceptableOrUnknown(data['paid_on']!, _paidOnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId, statementDate};
  @override
  StatementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatementRow(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      statementDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}statement_date'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      )!,
      totalDuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_due_paise'],
      )!,
      minDuePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_due_paise'],
      ),
      pointsBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}points_balance'],
      ),
      paidOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paid_on'],
      ),
    );
  }

  @override
  $StatementsTable createAlias(String alias) {
    return $StatementsTable(attachedDatabase, alias);
  }
}

class StatementRow extends DataClass implements Insertable<StatementRow> {
  final String cardId;
  final DateTime statementDate;
  final DateTime dueDate;
  final int totalDuePaise;
  final int? minDuePaise;
  final int? pointsBalance;
  final DateTime? paidOn;
  const StatementRow({
    required this.cardId,
    required this.statementDate,
    required this.dueDate,
    required this.totalDuePaise,
    this.minDuePaise,
    this.pointsBalance,
    this.paidOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['statement_date'] = Variable<DateTime>(statementDate);
    map['due_date'] = Variable<DateTime>(dueDate);
    map['total_due_paise'] = Variable<int>(totalDuePaise);
    if (!nullToAbsent || minDuePaise != null) {
      map['min_due_paise'] = Variable<int>(minDuePaise);
    }
    if (!nullToAbsent || pointsBalance != null) {
      map['points_balance'] = Variable<int>(pointsBalance);
    }
    if (!nullToAbsent || paidOn != null) {
      map['paid_on'] = Variable<DateTime>(paidOn);
    }
    return map;
  }

  StatementsCompanion toCompanion(bool nullToAbsent) {
    return StatementsCompanion(
      cardId: Value(cardId),
      statementDate: Value(statementDate),
      dueDate: Value(dueDate),
      totalDuePaise: Value(totalDuePaise),
      minDuePaise: minDuePaise == null && nullToAbsent
          ? const Value.absent()
          : Value(minDuePaise),
      pointsBalance: pointsBalance == null && nullToAbsent
          ? const Value.absent()
          : Value(pointsBalance),
      paidOn: paidOn == null && nullToAbsent
          ? const Value.absent()
          : Value(paidOn),
    );
  }

  factory StatementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatementRow(
      cardId: serializer.fromJson<String>(json['cardId']),
      statementDate: serializer.fromJson<DateTime>(json['statementDate']),
      dueDate: serializer.fromJson<DateTime>(json['dueDate']),
      totalDuePaise: serializer.fromJson<int>(json['totalDuePaise']),
      minDuePaise: serializer.fromJson<int?>(json['minDuePaise']),
      pointsBalance: serializer.fromJson<int?>(json['pointsBalance']),
      paidOn: serializer.fromJson<DateTime?>(json['paidOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'statementDate': serializer.toJson<DateTime>(statementDate),
      'dueDate': serializer.toJson<DateTime>(dueDate),
      'totalDuePaise': serializer.toJson<int>(totalDuePaise),
      'minDuePaise': serializer.toJson<int?>(minDuePaise),
      'pointsBalance': serializer.toJson<int?>(pointsBalance),
      'paidOn': serializer.toJson<DateTime?>(paidOn),
    };
  }

  StatementRow copyWith({
    String? cardId,
    DateTime? statementDate,
    DateTime? dueDate,
    int? totalDuePaise,
    Value<int?> minDuePaise = const Value.absent(),
    Value<int?> pointsBalance = const Value.absent(),
    Value<DateTime?> paidOn = const Value.absent(),
  }) => StatementRow(
    cardId: cardId ?? this.cardId,
    statementDate: statementDate ?? this.statementDate,
    dueDate: dueDate ?? this.dueDate,
    totalDuePaise: totalDuePaise ?? this.totalDuePaise,
    minDuePaise: minDuePaise.present ? minDuePaise.value : this.minDuePaise,
    pointsBalance: pointsBalance.present
        ? pointsBalance.value
        : this.pointsBalance,
    paidOn: paidOn.present ? paidOn.value : this.paidOn,
  );
  StatementRow copyWithCompanion(StatementsCompanion data) {
    return StatementRow(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      statementDate: data.statementDate.present
          ? data.statementDate.value
          : this.statementDate,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      totalDuePaise: data.totalDuePaise.present
          ? data.totalDuePaise.value
          : this.totalDuePaise,
      minDuePaise: data.minDuePaise.present
          ? data.minDuePaise.value
          : this.minDuePaise,
      pointsBalance: data.pointsBalance.present
          ? data.pointsBalance.value
          : this.pointsBalance,
      paidOn: data.paidOn.present ? data.paidOn.value : this.paidOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatementRow(')
          ..write('cardId: $cardId, ')
          ..write('statementDate: $statementDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('totalDuePaise: $totalDuePaise, ')
          ..write('minDuePaise: $minDuePaise, ')
          ..write('pointsBalance: $pointsBalance, ')
          ..write('paidOn: $paidOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cardId,
    statementDate,
    dueDate,
    totalDuePaise,
    minDuePaise,
    pointsBalance,
    paidOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatementRow &&
          other.cardId == this.cardId &&
          other.statementDate == this.statementDate &&
          other.dueDate == this.dueDate &&
          other.totalDuePaise == this.totalDuePaise &&
          other.minDuePaise == this.minDuePaise &&
          other.pointsBalance == this.pointsBalance &&
          other.paidOn == this.paidOn);
}

class StatementsCompanion extends UpdateCompanion<StatementRow> {
  final Value<String> cardId;
  final Value<DateTime> statementDate;
  final Value<DateTime> dueDate;
  final Value<int> totalDuePaise;
  final Value<int?> minDuePaise;
  final Value<int?> pointsBalance;
  final Value<DateTime?> paidOn;
  final Value<int> rowid;
  const StatementsCompanion({
    this.cardId = const Value.absent(),
    this.statementDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.totalDuePaise = const Value.absent(),
    this.minDuePaise = const Value.absent(),
    this.pointsBalance = const Value.absent(),
    this.paidOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StatementsCompanion.insert({
    required String cardId,
    required DateTime statementDate,
    required DateTime dueDate,
    required int totalDuePaise,
    this.minDuePaise = const Value.absent(),
    this.pointsBalance = const Value.absent(),
    this.paidOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       statementDate = Value(statementDate),
       dueDate = Value(dueDate),
       totalDuePaise = Value(totalDuePaise);
  static Insertable<StatementRow> custom({
    Expression<String>? cardId,
    Expression<DateTime>? statementDate,
    Expression<DateTime>? dueDate,
    Expression<int>? totalDuePaise,
    Expression<int>? minDuePaise,
    Expression<int>? pointsBalance,
    Expression<DateTime>? paidOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (statementDate != null) 'statement_date': statementDate,
      if (dueDate != null) 'due_date': dueDate,
      if (totalDuePaise != null) 'total_due_paise': totalDuePaise,
      if (minDuePaise != null) 'min_due_paise': minDuePaise,
      if (pointsBalance != null) 'points_balance': pointsBalance,
      if (paidOn != null) 'paid_on': paidOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StatementsCompanion copyWith({
    Value<String>? cardId,
    Value<DateTime>? statementDate,
    Value<DateTime>? dueDate,
    Value<int>? totalDuePaise,
    Value<int?>? minDuePaise,
    Value<int?>? pointsBalance,
    Value<DateTime?>? paidOn,
    Value<int>? rowid,
  }) {
    return StatementsCompanion(
      cardId: cardId ?? this.cardId,
      statementDate: statementDate ?? this.statementDate,
      dueDate: dueDate ?? this.dueDate,
      totalDuePaise: totalDuePaise ?? this.totalDuePaise,
      minDuePaise: minDuePaise ?? this.minDuePaise,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      paidOn: paidOn ?? this.paidOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (statementDate.present) {
      map['statement_date'] = Variable<DateTime>(statementDate.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (totalDuePaise.present) {
      map['total_due_paise'] = Variable<int>(totalDuePaise.value);
    }
    if (minDuePaise.present) {
      map['min_due_paise'] = Variable<int>(minDuePaise.value);
    }
    if (pointsBalance.present) {
      map['points_balance'] = Variable<int>(pointsBalance.value);
    }
    if (paidOn.present) {
      map['paid_on'] = Variable<DateTime>(paidOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatementsCompanion(')
          ..write('cardId: $cardId, ')
          ..write('statementDate: $statementDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('totalDuePaise: $totalDuePaise, ')
          ..write('minDuePaise: $minDuePaise, ')
          ..write('pointsBalance: $pointsBalance, ')
          ..write('paidOn: $paidOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BenefitUsesTable extends BenefitUses
    with TableInfo<$BenefitUsesTable, BenefitUse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BenefitUsesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _benefitIdMeta = const VerificationMeta(
    'benefitId',
  );
  @override
  late final GeneratedColumn<String> benefitId = GeneratedColumn<String>(
    'benefit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, benefitId, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'benefit_uses';
  @override
  VerificationContext validateIntegrity(
    Insertable<BenefitUse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('benefit_id')) {
      context.handle(
        _benefitIdMeta,
        benefitId.isAcceptableOrUnknown(data['benefit_id']!, _benefitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_benefitIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BenefitUse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BenefitUse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      benefitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}benefit_id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $BenefitUsesTable createAlias(String alias) {
    return $BenefitUsesTable(attachedDatabase, alias);
  }
}

class BenefitUse extends DataClass implements Insertable<BenefitUse> {
  final int id;
  final String benefitId;
  final DateTime at;
  const BenefitUse({
    required this.id,
    required this.benefitId,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['benefit_id'] = Variable<String>(benefitId);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  BenefitUsesCompanion toCompanion(bool nullToAbsent) {
    return BenefitUsesCompanion(
      id: Value(id),
      benefitId: Value(benefitId),
      at: Value(at),
    );
  }

  factory BenefitUse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BenefitUse(
      id: serializer.fromJson<int>(json['id']),
      benefitId: serializer.fromJson<String>(json['benefitId']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'benefitId': serializer.toJson<String>(benefitId),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  BenefitUse copyWith({int? id, String? benefitId, DateTime? at}) => BenefitUse(
    id: id ?? this.id,
    benefitId: benefitId ?? this.benefitId,
    at: at ?? this.at,
  );
  BenefitUse copyWithCompanion(BenefitUsesCompanion data) {
    return BenefitUse(
      id: data.id.present ? data.id.value : this.id,
      benefitId: data.benefitId.present ? data.benefitId.value : this.benefitId,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BenefitUse(')
          ..write('id: $id, ')
          ..write('benefitId: $benefitId, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, benefitId, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BenefitUse &&
          other.id == this.id &&
          other.benefitId == this.benefitId &&
          other.at == this.at);
}

class BenefitUsesCompanion extends UpdateCompanion<BenefitUse> {
  final Value<int> id;
  final Value<String> benefitId;
  final Value<DateTime> at;
  const BenefitUsesCompanion({
    this.id = const Value.absent(),
    this.benefitId = const Value.absent(),
    this.at = const Value.absent(),
  });
  BenefitUsesCompanion.insert({
    this.id = const Value.absent(),
    required String benefitId,
    required DateTime at,
  }) : benefitId = Value(benefitId),
       at = Value(at);
  static Insertable<BenefitUse> custom({
    Expression<int>? id,
    Expression<String>? benefitId,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (benefitId != null) 'benefit_id': benefitId,
      if (at != null) 'at': at,
    });
  }

  BenefitUsesCompanion copyWith({
    Value<int>? id,
    Value<String>? benefitId,
    Value<DateTime>? at,
  }) {
    return BenefitUsesCompanion(
      id: id ?? this.id,
      benefitId: benefitId ?? this.benefitId,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (benefitId.present) {
      map['benefit_id'] = Variable<String>(benefitId.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BenefitUsesCompanion(')
          ..write('id: $id, ')
          ..write('benefitId: $benefitId, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $SmsSeenTable extends SmsSeen with TableInfo<$SmsSeenTable, SmsSeenData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SmsSeenTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  @override
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hash];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sms_seen';
  @override
  VerificationContext validateIntegrity(
    Insertable<SmsSeenData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    } else if (isInserting) {
      context.missing(_hashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hash};
  @override
  SmsSeenData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SmsSeenData(
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      )!,
    );
  }

  @override
  $SmsSeenTable createAlias(String alias) {
    return $SmsSeenTable(attachedDatabase, alias);
  }
}

class SmsSeenData extends DataClass implements Insertable<SmsSeenData> {
  final String hash;
  const SmsSeenData({required this.hash});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['hash'] = Variable<String>(hash);
    return map;
  }

  SmsSeenCompanion toCompanion(bool nullToAbsent) {
    return SmsSeenCompanion(hash: Value(hash));
  }

  factory SmsSeenData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SmsSeenData(hash: serializer.fromJson<String>(json['hash']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'hash': serializer.toJson<String>(hash)};
  }

  SmsSeenData copyWith({String? hash}) => SmsSeenData(hash: hash ?? this.hash);
  SmsSeenData copyWithCompanion(SmsSeenCompanion data) {
    return SmsSeenData(hash: data.hash.present ? data.hash.value : this.hash);
  }

  @override
  String toString() {
    return (StringBuffer('SmsSeenData(')
          ..write('hash: $hash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => hash.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SmsSeenData && other.hash == this.hash);
}

class SmsSeenCompanion extends UpdateCompanion<SmsSeenData> {
  final Value<String> hash;
  final Value<int> rowid;
  const SmsSeenCompanion({
    this.hash = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SmsSeenCompanion.insert({
    required String hash,
    this.rowid = const Value.absent(),
  }) : hash = Value(hash);
  static Insertable<SmsSeenData> custom({
    Expression<String>? hash,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hash != null) 'hash': hash,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SmsSeenCompanion copyWith({Value<String>? hash, Value<int>? rowid}) {
    return SmsSeenCompanion(
      hash: hash ?? this.hash,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SmsSeenCompanion(')
          ..write('hash: $hash, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UnparsedSmsTable extends UnparsedSms
    with TableInfo<$UnparsedSmsTable, UnparsedSm> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnparsedSmsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _redactedMeta = const VerificationMeta(
    'redacted',
  );
  @override
  late final GeneratedColumn<String> redacted = GeneratedColumn<String>(
    'redacted',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sender, redacted, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unparsed_sms';
  @override
  VerificationContext validateIntegrity(
    Insertable<UnparsedSm> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sender')) {
      context.handle(
        _senderMeta,
        sender.isAcceptableOrUnknown(data['sender']!, _senderMeta),
      );
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('redacted')) {
      context.handle(
        _redactedMeta,
        redacted.isAcceptableOrUnknown(data['redacted']!, _redactedMeta),
      );
    } else if (isInserting) {
      context.missing(_redactedMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UnparsedSm map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnparsedSm(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender'],
      )!,
      redacted: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}redacted'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $UnparsedSmsTable createAlias(String alias) {
    return $UnparsedSmsTable(attachedDatabase, alias);
  }
}

class UnparsedSm extends DataClass implements Insertable<UnparsedSm> {
  final int id;
  final String sender;
  final String redacted;
  final DateTime at;
  const UnparsedSm({
    required this.id,
    required this.sender,
    required this.redacted,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sender'] = Variable<String>(sender);
    map['redacted'] = Variable<String>(redacted);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  UnparsedSmsCompanion toCompanion(bool nullToAbsent) {
    return UnparsedSmsCompanion(
      id: Value(id),
      sender: Value(sender),
      redacted: Value(redacted),
      at: Value(at),
    );
  }

  factory UnparsedSm.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnparsedSm(
      id: serializer.fromJson<int>(json['id']),
      sender: serializer.fromJson<String>(json['sender']),
      redacted: serializer.fromJson<String>(json['redacted']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sender': serializer.toJson<String>(sender),
      'redacted': serializer.toJson<String>(redacted),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  UnparsedSm copyWith({
    int? id,
    String? sender,
    String? redacted,
    DateTime? at,
  }) => UnparsedSm(
    id: id ?? this.id,
    sender: sender ?? this.sender,
    redacted: redacted ?? this.redacted,
    at: at ?? this.at,
  );
  UnparsedSm copyWithCompanion(UnparsedSmsCompanion data) {
    return UnparsedSm(
      id: data.id.present ? data.id.value : this.id,
      sender: data.sender.present ? data.sender.value : this.sender,
      redacted: data.redacted.present ? data.redacted.value : this.redacted,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnparsedSm(')
          ..write('id: $id, ')
          ..write('sender: $sender, ')
          ..write('redacted: $redacted, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sender, redacted, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnparsedSm &&
          other.id == this.id &&
          other.sender == this.sender &&
          other.redacted == this.redacted &&
          other.at == this.at);
}

class UnparsedSmsCompanion extends UpdateCompanion<UnparsedSm> {
  final Value<int> id;
  final Value<String> sender;
  final Value<String> redacted;
  final Value<DateTime> at;
  const UnparsedSmsCompanion({
    this.id = const Value.absent(),
    this.sender = const Value.absent(),
    this.redacted = const Value.absent(),
    this.at = const Value.absent(),
  });
  UnparsedSmsCompanion.insert({
    this.id = const Value.absent(),
    required String sender,
    required String redacted,
    required DateTime at,
  }) : sender = Value(sender),
       redacted = Value(redacted),
       at = Value(at);
  static Insertable<UnparsedSm> custom({
    Expression<int>? id,
    Expression<String>? sender,
    Expression<String>? redacted,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sender != null) 'sender': sender,
      if (redacted != null) 'redacted': redacted,
      if (at != null) 'at': at,
    });
  }

  UnparsedSmsCompanion copyWith({
    Value<int>? id,
    Value<String>? sender,
    Value<String>? redacted,
    Value<DateTime>? at,
  }) {
    return UnparsedSmsCompanion(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      redacted: redacted ?? this.redacted,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (redacted.present) {
      map['redacted'] = Variable<String>(redacted.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnparsedSmsCompanion(')
          ..write('id: $id, ')
          ..write('sender: $sender, ')
          ..write('redacted: $redacted, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $PendingPaymentsTable extends PendingPayments
    with TableInfo<$PendingPaymentsTable, PendingPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantNameMeta = const VerificationMeta(
    'merchantName',
  );
  @override
  late final GeneratedColumn<String> merchantName = GeneratedColumn<String>(
    'merchant_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mccMeta = const VerificationMeta('mcc');
  @override
  late final GeneratedColumn<String> mcc = GeneratedColumn<String>(
    'mcc',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPersonMeta = const VerificationMeta(
    'isPerson',
  );
  @override
  late final GeneratedColumn<bool> isPerson = GeneratedColumn<bool>(
    'is_person',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_person" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isInternationalMeta = const VerificationMeta(
    'isInternational',
  );
  @override
  late final GeneratedColumn<bool> isInternational = GeneratedColumn<bool>(
    'is_international',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_international" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _suggestedMethodIdMeta = const VerificationMeta(
    'suggestedMethodId',
  );
  @override
  late final GeneratedColumn<String> suggestedMethodId =
      GeneratedColumn<String>(
        'suggested_method_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notifiedMeta = const VerificationMeta(
    'notified',
  );
  @override
  late final GeneratedColumn<bool> notified = GeneratedColumn<bool>(
    'notified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notified" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    merchantName,
    category,
    upiId,
    mcc,
    isPerson,
    amountPaise,
    channel,
    isInternational,
    suggestedMethodId,
    startedAt,
    notified,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('merchant_name')) {
      context.handle(
        _merchantNameMeta,
        merchantName.isAcceptableOrUnknown(
          data['merchant_name']!,
          _merchantNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_merchantNameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('upi_id')) {
      context.handle(
        _upiIdMeta,
        upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta),
      );
    }
    if (data.containsKey('mcc')) {
      context.handle(
        _mccMeta,
        mcc.isAcceptableOrUnknown(data['mcc']!, _mccMeta),
      );
    }
    if (data.containsKey('is_person')) {
      context.handle(
        _isPersonMeta,
        isPerson.isAcceptableOrUnknown(data['is_person']!, _isPersonMeta),
      );
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    } else if (isInserting) {
      context.missing(_channelMeta);
    }
    if (data.containsKey('is_international')) {
      context.handle(
        _isInternationalMeta,
        isInternational.isAcceptableOrUnknown(
          data['is_international']!,
          _isInternationalMeta,
        ),
      );
    }
    if (data.containsKey('suggested_method_id')) {
      context.handle(
        _suggestedMethodIdMeta,
        suggestedMethodId.isAcceptableOrUnknown(
          data['suggested_method_id']!,
          _suggestedMethodIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_suggestedMethodIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('notified')) {
      context.handle(
        _notifiedMeta,
        notified.isAcceptableOrUnknown(data['notified']!, _notifiedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingPaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      merchantName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      upiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upi_id'],
      ),
      mcc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mcc'],
      ),
      isPerson: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_person'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      isInternational: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_international'],
      )!,
      suggestedMethodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggested_method_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      notified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notified'],
      )!,
    );
  }

  @override
  $PendingPaymentsTable createAlias(String alias) {
    return $PendingPaymentsTable(attachedDatabase, alias);
  }
}

class PendingPaymentRow extends DataClass
    implements Insertable<PendingPaymentRow> {
  final String id;
  final String merchantName;
  final String category;
  final String? upiId;
  final String? mcc;
  final bool isPerson;
  final int amountPaise;
  final String channel;
  final bool isInternational;
  final String suggestedMethodId;
  final DateTime startedAt;

  /// "Did you pay?" already notified.
  final bool notified;
  const PendingPaymentRow({
    required this.id,
    required this.merchantName,
    required this.category,
    this.upiId,
    this.mcc,
    required this.isPerson,
    required this.amountPaise,
    required this.channel,
    required this.isInternational,
    required this.suggestedMethodId,
    required this.startedAt,
    required this.notified,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['merchant_name'] = Variable<String>(merchantName);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || upiId != null) {
      map['upi_id'] = Variable<String>(upiId);
    }
    if (!nullToAbsent || mcc != null) {
      map['mcc'] = Variable<String>(mcc);
    }
    map['is_person'] = Variable<bool>(isPerson);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['channel'] = Variable<String>(channel);
    map['is_international'] = Variable<bool>(isInternational);
    map['suggested_method_id'] = Variable<String>(suggestedMethodId);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['notified'] = Variable<bool>(notified);
    return map;
  }

  PendingPaymentsCompanion toCompanion(bool nullToAbsent) {
    return PendingPaymentsCompanion(
      id: Value(id),
      merchantName: Value(merchantName),
      category: Value(category),
      upiId: upiId == null && nullToAbsent
          ? const Value.absent()
          : Value(upiId),
      mcc: mcc == null && nullToAbsent ? const Value.absent() : Value(mcc),
      isPerson: Value(isPerson),
      amountPaise: Value(amountPaise),
      channel: Value(channel),
      isInternational: Value(isInternational),
      suggestedMethodId: Value(suggestedMethodId),
      startedAt: Value(startedAt),
      notified: Value(notified),
    );
  }

  factory PendingPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingPaymentRow(
      id: serializer.fromJson<String>(json['id']),
      merchantName: serializer.fromJson<String>(json['merchantName']),
      category: serializer.fromJson<String>(json['category']),
      upiId: serializer.fromJson<String?>(json['upiId']),
      mcc: serializer.fromJson<String?>(json['mcc']),
      isPerson: serializer.fromJson<bool>(json['isPerson']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      channel: serializer.fromJson<String>(json['channel']),
      isInternational: serializer.fromJson<bool>(json['isInternational']),
      suggestedMethodId: serializer.fromJson<String>(json['suggestedMethodId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      notified: serializer.fromJson<bool>(json['notified']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'merchantName': serializer.toJson<String>(merchantName),
      'category': serializer.toJson<String>(category),
      'upiId': serializer.toJson<String?>(upiId),
      'mcc': serializer.toJson<String?>(mcc),
      'isPerson': serializer.toJson<bool>(isPerson),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'channel': serializer.toJson<String>(channel),
      'isInternational': serializer.toJson<bool>(isInternational),
      'suggestedMethodId': serializer.toJson<String>(suggestedMethodId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'notified': serializer.toJson<bool>(notified),
    };
  }

  PendingPaymentRow copyWith({
    String? id,
    String? merchantName,
    String? category,
    Value<String?> upiId = const Value.absent(),
    Value<String?> mcc = const Value.absent(),
    bool? isPerson,
    int? amountPaise,
    String? channel,
    bool? isInternational,
    String? suggestedMethodId,
    DateTime? startedAt,
    bool? notified,
  }) => PendingPaymentRow(
    id: id ?? this.id,
    merchantName: merchantName ?? this.merchantName,
    category: category ?? this.category,
    upiId: upiId.present ? upiId.value : this.upiId,
    mcc: mcc.present ? mcc.value : this.mcc,
    isPerson: isPerson ?? this.isPerson,
    amountPaise: amountPaise ?? this.amountPaise,
    channel: channel ?? this.channel,
    isInternational: isInternational ?? this.isInternational,
    suggestedMethodId: suggestedMethodId ?? this.suggestedMethodId,
    startedAt: startedAt ?? this.startedAt,
    notified: notified ?? this.notified,
  );
  PendingPaymentRow copyWithCompanion(PendingPaymentsCompanion data) {
    return PendingPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      merchantName: data.merchantName.present
          ? data.merchantName.value
          : this.merchantName,
      category: data.category.present ? data.category.value : this.category,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      mcc: data.mcc.present ? data.mcc.value : this.mcc,
      isPerson: data.isPerson.present ? data.isPerson.value : this.isPerson,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      channel: data.channel.present ? data.channel.value : this.channel,
      isInternational: data.isInternational.present
          ? data.isInternational.value
          : this.isInternational,
      suggestedMethodId: data.suggestedMethodId.present
          ? data.suggestedMethodId.value
          : this.suggestedMethodId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      notified: data.notified.present ? data.notified.value : this.notified,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingPaymentRow(')
          ..write('id: $id, ')
          ..write('merchantName: $merchantName, ')
          ..write('category: $category, ')
          ..write('upiId: $upiId, ')
          ..write('mcc: $mcc, ')
          ..write('isPerson: $isPerson, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('channel: $channel, ')
          ..write('isInternational: $isInternational, ')
          ..write('suggestedMethodId: $suggestedMethodId, ')
          ..write('startedAt: $startedAt, ')
          ..write('notified: $notified')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    merchantName,
    category,
    upiId,
    mcc,
    isPerson,
    amountPaise,
    channel,
    isInternational,
    suggestedMethodId,
    startedAt,
    notified,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingPaymentRow &&
          other.id == this.id &&
          other.merchantName == this.merchantName &&
          other.category == this.category &&
          other.upiId == this.upiId &&
          other.mcc == this.mcc &&
          other.isPerson == this.isPerson &&
          other.amountPaise == this.amountPaise &&
          other.channel == this.channel &&
          other.isInternational == this.isInternational &&
          other.suggestedMethodId == this.suggestedMethodId &&
          other.startedAt == this.startedAt &&
          other.notified == this.notified);
}

class PendingPaymentsCompanion extends UpdateCompanion<PendingPaymentRow> {
  final Value<String> id;
  final Value<String> merchantName;
  final Value<String> category;
  final Value<String?> upiId;
  final Value<String?> mcc;
  final Value<bool> isPerson;
  final Value<int> amountPaise;
  final Value<String> channel;
  final Value<bool> isInternational;
  final Value<String> suggestedMethodId;
  final Value<DateTime> startedAt;
  final Value<bool> notified;
  final Value<int> rowid;
  const PendingPaymentsCompanion({
    this.id = const Value.absent(),
    this.merchantName = const Value.absent(),
    this.category = const Value.absent(),
    this.upiId = const Value.absent(),
    this.mcc = const Value.absent(),
    this.isPerson = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.channel = const Value.absent(),
    this.isInternational = const Value.absent(),
    this.suggestedMethodId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.notified = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingPaymentsCompanion.insert({
    required String id,
    required String merchantName,
    required String category,
    this.upiId = const Value.absent(),
    this.mcc = const Value.absent(),
    this.isPerson = const Value.absent(),
    required int amountPaise,
    required String channel,
    this.isInternational = const Value.absent(),
    required String suggestedMethodId,
    required DateTime startedAt,
    this.notified = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       merchantName = Value(merchantName),
       category = Value(category),
       amountPaise = Value(amountPaise),
       channel = Value(channel),
       suggestedMethodId = Value(suggestedMethodId),
       startedAt = Value(startedAt);
  static Insertable<PendingPaymentRow> custom({
    Expression<String>? id,
    Expression<String>? merchantName,
    Expression<String>? category,
    Expression<String>? upiId,
    Expression<String>? mcc,
    Expression<bool>? isPerson,
    Expression<int>? amountPaise,
    Expression<String>? channel,
    Expression<bool>? isInternational,
    Expression<String>? suggestedMethodId,
    Expression<DateTime>? startedAt,
    Expression<bool>? notified,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (merchantName != null) 'merchant_name': merchantName,
      if (category != null) 'category': category,
      if (upiId != null) 'upi_id': upiId,
      if (mcc != null) 'mcc': mcc,
      if (isPerson != null) 'is_person': isPerson,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (channel != null) 'channel': channel,
      if (isInternational != null) 'is_international': isInternational,
      if (suggestedMethodId != null) 'suggested_method_id': suggestedMethodId,
      if (startedAt != null) 'started_at': startedAt,
      if (notified != null) 'notified': notified,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? merchantName,
    Value<String>? category,
    Value<String?>? upiId,
    Value<String?>? mcc,
    Value<bool>? isPerson,
    Value<int>? amountPaise,
    Value<String>? channel,
    Value<bool>? isInternational,
    Value<String>? suggestedMethodId,
    Value<DateTime>? startedAt,
    Value<bool>? notified,
    Value<int>? rowid,
  }) {
    return PendingPaymentsCompanion(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      category: category ?? this.category,
      upiId: upiId ?? this.upiId,
      mcc: mcc ?? this.mcc,
      isPerson: isPerson ?? this.isPerson,
      amountPaise: amountPaise ?? this.amountPaise,
      channel: channel ?? this.channel,
      isInternational: isInternational ?? this.isInternational,
      suggestedMethodId: suggestedMethodId ?? this.suggestedMethodId,
      startedAt: startedAt ?? this.startedAt,
      notified: notified ?? this.notified,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (merchantName.present) {
      map['merchant_name'] = Variable<String>(merchantName.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (mcc.present) {
      map['mcc'] = Variable<String>(mcc.value);
    }
    if (isPerson.present) {
      map['is_person'] = Variable<bool>(isPerson.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (isInternational.present) {
      map['is_international'] = Variable<bool>(isInternational.value);
    }
    if (suggestedMethodId.present) {
      map['suggested_method_id'] = Variable<String>(suggestedMethodId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (notified.present) {
      map['notified'] = Variable<bool>(notified.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('merchantName: $merchantName, ')
          ..write('category: $category, ')
          ..write('upiId: $upiId, ')
          ..write('mcc: $mcc, ')
          ..write('isPerson: $isPerson, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('channel: $channel, ')
          ..write('isInternational: $isInternational, ')
          ..write('suggestedMethodId: $suggestedMethodId, ')
          ..write('startedAt: $startedAt, ')
          ..write('notified: $notified, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AutopaysTable extends Autopays
    with TableInfo<$AutopaysTable, AutopayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AutopaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payeeMeta = const VerificationMeta('payee');
  @override
  late final GeneratedColumn<String> payee = GeneratedColumn<String>(
    'payee',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodIdMeta = const VerificationMeta(
    'methodId',
  );
  @override
  late final GeneratedColumn<String> methodId = GeneratedColumn<String>(
    'method_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxAmountPaiseMeta = const VerificationMeta(
    'maxAmountPaise',
  );
  @override
  late final GeneratedColumn<int> maxAmountPaise = GeneratedColumn<int>(
    'max_amount_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cadenceMeta = const VerificationMeta(
    'cadence',
  );
  @override
  late final GeneratedColumn<String> cadence = GeneratedColumn<String>(
    'cadence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _registeredOnMeta = const VerificationMeta(
    'registeredOn',
  );
  @override
  late final GeneratedColumn<DateTime> registeredOn = GeneratedColumn<DateTime>(
    'registered_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastDebitOnMeta = const VerificationMeta(
    'lastDebitOn',
  );
  @override
  late final GeneratedColumn<DateTime> lastDebitOn = GeneratedColumn<DateTime>(
    'last_debit_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextDebitOnMeta = const VerificationMeta(
    'nextDebitOn',
  );
  @override
  late final GeneratedColumn<DateTime> nextDebitOn = GeneratedColumn<DateTime>(
    'next_debit_on',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payee,
    methodId,
    maxAmountPaise,
    cadence,
    registeredOn,
    lastDebitOn,
    nextDebitOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'autopays';
  @override
  VerificationContext validateIntegrity(
    Insertable<AutopayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payee')) {
      context.handle(
        _payeeMeta,
        payee.isAcceptableOrUnknown(data['payee']!, _payeeMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeMeta);
    }
    if (data.containsKey('method_id')) {
      context.handle(
        _methodIdMeta,
        methodId.isAcceptableOrUnknown(data['method_id']!, _methodIdMeta),
      );
    } else if (isInserting) {
      context.missing(_methodIdMeta);
    }
    if (data.containsKey('max_amount_paise')) {
      context.handle(
        _maxAmountPaiseMeta,
        maxAmountPaise.isAcceptableOrUnknown(
          data['max_amount_paise']!,
          _maxAmountPaiseMeta,
        ),
      );
    }
    if (data.containsKey('cadence')) {
      context.handle(
        _cadenceMeta,
        cadence.isAcceptableOrUnknown(data['cadence']!, _cadenceMeta),
      );
    }
    if (data.containsKey('registered_on')) {
      context.handle(
        _registeredOnMeta,
        registeredOn.isAcceptableOrUnknown(
          data['registered_on']!,
          _registeredOnMeta,
        ),
      );
    }
    if (data.containsKey('last_debit_on')) {
      context.handle(
        _lastDebitOnMeta,
        lastDebitOn.isAcceptableOrUnknown(
          data['last_debit_on']!,
          _lastDebitOnMeta,
        ),
      );
    }
    if (data.containsKey('next_debit_on')) {
      context.handle(
        _nextDebitOnMeta,
        nextDebitOn.isAcceptableOrUnknown(
          data['next_debit_on']!,
          _nextDebitOnMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AutopayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AutopayRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payee: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee'],
      )!,
      methodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method_id'],
      )!,
      maxAmountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_amount_paise'],
      ),
      cadence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cadence'],
      ),
      registeredOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}registered_on'],
      ),
      lastDebitOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_debit_on'],
      ),
      nextDebitOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_debit_on'],
      ),
    );
  }

  @override
  $AutopaysTable createAlias(String alias) {
    return $AutopaysTable(attachedDatabase, alias);
  }
}

class AutopayRow extends DataClass implements Insertable<AutopayRow> {
  final String id;
  final String payee;
  final String methodId;
  final int? maxAmountPaise;
  final String? cadence;
  final DateTime? registeredOn;
  final DateTime? lastDebitOn;
  final DateTime? nextDebitOn;
  const AutopayRow({
    required this.id,
    required this.payee,
    required this.methodId,
    this.maxAmountPaise,
    this.cadence,
    this.registeredOn,
    this.lastDebitOn,
    this.nextDebitOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payee'] = Variable<String>(payee);
    map['method_id'] = Variable<String>(methodId);
    if (!nullToAbsent || maxAmountPaise != null) {
      map['max_amount_paise'] = Variable<int>(maxAmountPaise);
    }
    if (!nullToAbsent || cadence != null) {
      map['cadence'] = Variable<String>(cadence);
    }
    if (!nullToAbsent || registeredOn != null) {
      map['registered_on'] = Variable<DateTime>(registeredOn);
    }
    if (!nullToAbsent || lastDebitOn != null) {
      map['last_debit_on'] = Variable<DateTime>(lastDebitOn);
    }
    if (!nullToAbsent || nextDebitOn != null) {
      map['next_debit_on'] = Variable<DateTime>(nextDebitOn);
    }
    return map;
  }

  AutopaysCompanion toCompanion(bool nullToAbsent) {
    return AutopaysCompanion(
      id: Value(id),
      payee: Value(payee),
      methodId: Value(methodId),
      maxAmountPaise: maxAmountPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(maxAmountPaise),
      cadence: cadence == null && nullToAbsent
          ? const Value.absent()
          : Value(cadence),
      registeredOn: registeredOn == null && nullToAbsent
          ? const Value.absent()
          : Value(registeredOn),
      lastDebitOn: lastDebitOn == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDebitOn),
      nextDebitOn: nextDebitOn == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDebitOn),
    );
  }

  factory AutopayRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AutopayRow(
      id: serializer.fromJson<String>(json['id']),
      payee: serializer.fromJson<String>(json['payee']),
      methodId: serializer.fromJson<String>(json['methodId']),
      maxAmountPaise: serializer.fromJson<int?>(json['maxAmountPaise']),
      cadence: serializer.fromJson<String?>(json['cadence']),
      registeredOn: serializer.fromJson<DateTime?>(json['registeredOn']),
      lastDebitOn: serializer.fromJson<DateTime?>(json['lastDebitOn']),
      nextDebitOn: serializer.fromJson<DateTime?>(json['nextDebitOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payee': serializer.toJson<String>(payee),
      'methodId': serializer.toJson<String>(methodId),
      'maxAmountPaise': serializer.toJson<int?>(maxAmountPaise),
      'cadence': serializer.toJson<String?>(cadence),
      'registeredOn': serializer.toJson<DateTime?>(registeredOn),
      'lastDebitOn': serializer.toJson<DateTime?>(lastDebitOn),
      'nextDebitOn': serializer.toJson<DateTime?>(nextDebitOn),
    };
  }

  AutopayRow copyWith({
    String? id,
    String? payee,
    String? methodId,
    Value<int?> maxAmountPaise = const Value.absent(),
    Value<String?> cadence = const Value.absent(),
    Value<DateTime?> registeredOn = const Value.absent(),
    Value<DateTime?> lastDebitOn = const Value.absent(),
    Value<DateTime?> nextDebitOn = const Value.absent(),
  }) => AutopayRow(
    id: id ?? this.id,
    payee: payee ?? this.payee,
    methodId: methodId ?? this.methodId,
    maxAmountPaise: maxAmountPaise.present
        ? maxAmountPaise.value
        : this.maxAmountPaise,
    cadence: cadence.present ? cadence.value : this.cadence,
    registeredOn: registeredOn.present ? registeredOn.value : this.registeredOn,
    lastDebitOn: lastDebitOn.present ? lastDebitOn.value : this.lastDebitOn,
    nextDebitOn: nextDebitOn.present ? nextDebitOn.value : this.nextDebitOn,
  );
  AutopayRow copyWithCompanion(AutopaysCompanion data) {
    return AutopayRow(
      id: data.id.present ? data.id.value : this.id,
      payee: data.payee.present ? data.payee.value : this.payee,
      methodId: data.methodId.present ? data.methodId.value : this.methodId,
      maxAmountPaise: data.maxAmountPaise.present
          ? data.maxAmountPaise.value
          : this.maxAmountPaise,
      cadence: data.cadence.present ? data.cadence.value : this.cadence,
      registeredOn: data.registeredOn.present
          ? data.registeredOn.value
          : this.registeredOn,
      lastDebitOn: data.lastDebitOn.present
          ? data.lastDebitOn.value
          : this.lastDebitOn,
      nextDebitOn: data.nextDebitOn.present
          ? data.nextDebitOn.value
          : this.nextDebitOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AutopayRow(')
          ..write('id: $id, ')
          ..write('payee: $payee, ')
          ..write('methodId: $methodId, ')
          ..write('maxAmountPaise: $maxAmountPaise, ')
          ..write('cadence: $cadence, ')
          ..write('registeredOn: $registeredOn, ')
          ..write('lastDebitOn: $lastDebitOn, ')
          ..write('nextDebitOn: $nextDebitOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    payee,
    methodId,
    maxAmountPaise,
    cadence,
    registeredOn,
    lastDebitOn,
    nextDebitOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AutopayRow &&
          other.id == this.id &&
          other.payee == this.payee &&
          other.methodId == this.methodId &&
          other.maxAmountPaise == this.maxAmountPaise &&
          other.cadence == this.cadence &&
          other.registeredOn == this.registeredOn &&
          other.lastDebitOn == this.lastDebitOn &&
          other.nextDebitOn == this.nextDebitOn);
}

class AutopaysCompanion extends UpdateCompanion<AutopayRow> {
  final Value<String> id;
  final Value<String> payee;
  final Value<String> methodId;
  final Value<int?> maxAmountPaise;
  final Value<String?> cadence;
  final Value<DateTime?> registeredOn;
  final Value<DateTime?> lastDebitOn;
  final Value<DateTime?> nextDebitOn;
  final Value<int> rowid;
  const AutopaysCompanion({
    this.id = const Value.absent(),
    this.payee = const Value.absent(),
    this.methodId = const Value.absent(),
    this.maxAmountPaise = const Value.absent(),
    this.cadence = const Value.absent(),
    this.registeredOn = const Value.absent(),
    this.lastDebitOn = const Value.absent(),
    this.nextDebitOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AutopaysCompanion.insert({
    required String id,
    required String payee,
    required String methodId,
    this.maxAmountPaise = const Value.absent(),
    this.cadence = const Value.absent(),
    this.registeredOn = const Value.absent(),
    this.lastDebitOn = const Value.absent(),
    this.nextDebitOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payee = Value(payee),
       methodId = Value(methodId);
  static Insertable<AutopayRow> custom({
    Expression<String>? id,
    Expression<String>? payee,
    Expression<String>? methodId,
    Expression<int>? maxAmountPaise,
    Expression<String>? cadence,
    Expression<DateTime>? registeredOn,
    Expression<DateTime>? lastDebitOn,
    Expression<DateTime>? nextDebitOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payee != null) 'payee': payee,
      if (methodId != null) 'method_id': methodId,
      if (maxAmountPaise != null) 'max_amount_paise': maxAmountPaise,
      if (cadence != null) 'cadence': cadence,
      if (registeredOn != null) 'registered_on': registeredOn,
      if (lastDebitOn != null) 'last_debit_on': lastDebitOn,
      if (nextDebitOn != null) 'next_debit_on': nextDebitOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AutopaysCompanion copyWith({
    Value<String>? id,
    Value<String>? payee,
    Value<String>? methodId,
    Value<int?>? maxAmountPaise,
    Value<String?>? cadence,
    Value<DateTime?>? registeredOn,
    Value<DateTime?>? lastDebitOn,
    Value<DateTime?>? nextDebitOn,
    Value<int>? rowid,
  }) {
    return AutopaysCompanion(
      id: id ?? this.id,
      payee: payee ?? this.payee,
      methodId: methodId ?? this.methodId,
      maxAmountPaise: maxAmountPaise ?? this.maxAmountPaise,
      cadence: cadence ?? this.cadence,
      registeredOn: registeredOn ?? this.registeredOn,
      lastDebitOn: lastDebitOn ?? this.lastDebitOn,
      nextDebitOn: nextDebitOn ?? this.nextDebitOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payee.present) {
      map['payee'] = Variable<String>(payee.value);
    }
    if (methodId.present) {
      map['method_id'] = Variable<String>(methodId.value);
    }
    if (maxAmountPaise.present) {
      map['max_amount_paise'] = Variable<int>(maxAmountPaise.value);
    }
    if (cadence.present) {
      map['cadence'] = Variable<String>(cadence.value);
    }
    if (registeredOn.present) {
      map['registered_on'] = Variable<DateTime>(registeredOn.value);
    }
    if (lastDebitOn.present) {
      map['last_debit_on'] = Variable<DateTime>(lastDebitOn.value);
    }
    if (nextDebitOn.present) {
      map['next_debit_on'] = Variable<DateTime>(nextDebitOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AutopaysCompanion(')
          ..write('id: $id, ')
          ..write('payee: $payee, ')
          ..write('methodId: $methodId, ')
          ..write('maxAmountPaise: $maxAmountPaise, ')
          ..write('cadence: $cadence, ')
          ..write('registeredOn: $registeredOn, ')
          ..write('lastDebitOn: $lastDebitOn, ')
          ..write('nextDebitOn: $nextDebitOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpendStartsTable extends SpendStarts
    with TableInfo<$SpendStartsTable, SpendStart> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpendStartsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodMeta = const VerificationMeta('period');
  @override
  late final GeneratedColumn<String> period = GeneratedColumn<String>(
    'period',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodStartMeta = const VerificationMeta(
    'periodStart',
  );
  @override
  late final GeneratedColumn<DateTime> periodStart = GeneratedColumn<DateTime>(
    'period_start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  @override
  late final GeneratedColumn<DateTime> asOf = GeneratedColumn<DateTime>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    cardId,
    period,
    periodStart,
    amountPaise,
    asOf,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spend_starts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpendStart> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('period')) {
      context.handle(
        _periodMeta,
        period.isAcceptableOrUnknown(data['period']!, _periodMeta),
      );
    } else if (isInserting) {
      context.missing(_periodMeta);
    }
    if (data.containsKey('period_start')) {
      context.handle(
        _periodStartMeta,
        periodStart.isAcceptableOrUnknown(
          data['period_start']!,
          _periodStartMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId, period};
  @override
  SpendStart map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpendStart(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      period: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period'],
      )!,
      periodStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_start'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}as_of'],
      )!,
    );
  }

  @override
  $SpendStartsTable createAlias(String alias) {
    return $SpendStartsTable(attachedDatabase, alias);
  }
}

class SpendStart extends DataClass implements Insertable<SpendStart> {
  final String cardId;

  /// [MilestonePeriod] name.
  final String period;
  final DateTime periodStart;
  final int amountPaise;
  final DateTime asOf;
  const SpendStart({
    required this.cardId,
    required this.period,
    required this.periodStart,
    required this.amountPaise,
    required this.asOf,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['period'] = Variable<String>(period);
    map['period_start'] = Variable<DateTime>(periodStart);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['as_of'] = Variable<DateTime>(asOf);
    return map;
  }

  SpendStartsCompanion toCompanion(bool nullToAbsent) {
    return SpendStartsCompanion(
      cardId: Value(cardId),
      period: Value(period),
      periodStart: Value(periodStart),
      amountPaise: Value(amountPaise),
      asOf: Value(asOf),
    );
  }

  factory SpendStart.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpendStart(
      cardId: serializer.fromJson<String>(json['cardId']),
      period: serializer.fromJson<String>(json['period']),
      periodStart: serializer.fromJson<DateTime>(json['periodStart']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      asOf: serializer.fromJson<DateTime>(json['asOf']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'period': serializer.toJson<String>(period),
      'periodStart': serializer.toJson<DateTime>(periodStart),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'asOf': serializer.toJson<DateTime>(asOf),
    };
  }

  SpendStart copyWith({
    String? cardId,
    String? period,
    DateTime? periodStart,
    int? amountPaise,
    DateTime? asOf,
  }) => SpendStart(
    cardId: cardId ?? this.cardId,
    period: period ?? this.period,
    periodStart: periodStart ?? this.periodStart,
    amountPaise: amountPaise ?? this.amountPaise,
    asOf: asOf ?? this.asOf,
  );
  SpendStart copyWithCompanion(SpendStartsCompanion data) {
    return SpendStart(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      period: data.period.present ? data.period.value : this.period,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpendStart(')
          ..write('cardId: $cardId, ')
          ..write('period: $period, ')
          ..write('periodStart: $periodStart, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('asOf: $asOf')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(cardId, period, periodStart, amountPaise, asOf);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpendStart &&
          other.cardId == this.cardId &&
          other.period == this.period &&
          other.periodStart == this.periodStart &&
          other.amountPaise == this.amountPaise &&
          other.asOf == this.asOf);
}

class SpendStartsCompanion extends UpdateCompanion<SpendStart> {
  final Value<String> cardId;
  final Value<String> period;
  final Value<DateTime> periodStart;
  final Value<int> amountPaise;
  final Value<DateTime> asOf;
  final Value<int> rowid;
  const SpendStartsCompanion({
    this.cardId = const Value.absent(),
    this.period = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.asOf = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpendStartsCompanion.insert({
    required String cardId,
    required String period,
    required DateTime periodStart,
    required int amountPaise,
    required DateTime asOf,
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       period = Value(period),
       periodStart = Value(periodStart),
       amountPaise = Value(amountPaise),
       asOf = Value(asOf);
  static Insertable<SpendStart> custom({
    Expression<String>? cardId,
    Expression<String>? period,
    Expression<DateTime>? periodStart,
    Expression<int>? amountPaise,
    Expression<DateTime>? asOf,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (period != null) 'period': period,
      if (periodStart != null) 'period_start': periodStart,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (asOf != null) 'as_of': asOf,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpendStartsCompanion copyWith({
    Value<String>? cardId,
    Value<String>? period,
    Value<DateTime>? periodStart,
    Value<int>? amountPaise,
    Value<DateTime>? asOf,
    Value<int>? rowid,
  }) {
    return SpendStartsCompanion(
      cardId: cardId ?? this.cardId,
      period: period ?? this.period,
      periodStart: periodStart ?? this.periodStart,
      amountPaise: amountPaise ?? this.amountPaise,
      asOf: asOf ?? this.asOf,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (period.present) {
      map['period'] = Variable<String>(period.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<DateTime>(periodStart.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<DateTime>(asOf.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpendStartsCompanion(')
          ..write('cardId: $cardId, ')
          ..write('period: $period, ')
          ..write('periodStart: $periodStart, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('asOf: $asOf, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentQuestionsTable extends PaymentQuestions
    with TableInfo<$PaymentQuestionsTable, PaymentQuestionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentQuestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentIdMeta = const VerificationMeta(
    'paymentId',
  );
  @override
  late final GeneratedColumn<String> paymentId = GeneratedColumn<String>(
    'payment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, paymentId, data, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payment_questions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaymentQuestionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payment_id')) {
      context.handle(
        _paymentIdMeta,
        paymentId.isAcceptableOrUnknown(data['payment_id']!, _paymentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paymentIdMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentQuestionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentQuestionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      paymentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_id'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PaymentQuestionsTable createAlias(String alias) {
    return $PaymentQuestionsTable(attachedDatabase, alias);
  }
}

class PaymentQuestionRow extends DataClass
    implements Insertable<PaymentQuestionRow> {
  final String id;
  final String kind;
  final String paymentId;

  /// whatIsPayee: the payee key. refundFor: candidate purchase ids, comma
  /// separated. cardBill: the card's label.
  final String? data;
  final DateTime createdAt;
  const PaymentQuestionRow({
    required this.id,
    required this.kind,
    required this.paymentId,
    this.data,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['payment_id'] = Variable<String>(paymentId);
    if (!nullToAbsent || data != null) {
      map['data'] = Variable<String>(data);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PaymentQuestionsCompanion toCompanion(bool nullToAbsent) {
    return PaymentQuestionsCompanion(
      id: Value(id),
      kind: Value(kind),
      paymentId: Value(paymentId),
      data: data == null && nullToAbsent ? const Value.absent() : Value(data),
      createdAt: Value(createdAt),
    );
  }

  factory PaymentQuestionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentQuestionRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      paymentId: serializer.fromJson<String>(json['paymentId']),
      data: serializer.fromJson<String?>(json['data']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'paymentId': serializer.toJson<String>(paymentId),
      'data': serializer.toJson<String?>(data),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PaymentQuestionRow copyWith({
    String? id,
    String? kind,
    String? paymentId,
    Value<String?> data = const Value.absent(),
    DateTime? createdAt,
  }) => PaymentQuestionRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    paymentId: paymentId ?? this.paymentId,
    data: data.present ? data.value : this.data,
    createdAt: createdAt ?? this.createdAt,
  );
  PaymentQuestionRow copyWithCompanion(PaymentQuestionsCompanion data) {
    return PaymentQuestionRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      paymentId: data.paymentId.present ? data.paymentId.value : this.paymentId,
      data: data.data.present ? data.data.value : this.data,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentQuestionRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paymentId: $paymentId, ')
          ..write('data: $data, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, paymentId, data, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentQuestionRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.paymentId == this.paymentId &&
          other.data == this.data &&
          other.createdAt == this.createdAt);
}

class PaymentQuestionsCompanion extends UpdateCompanion<PaymentQuestionRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> paymentId;
  final Value<String?> data;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PaymentQuestionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.paymentId = const Value.absent(),
    this.data = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentQuestionsCompanion.insert({
    required String id,
    required String kind,
    required String paymentId,
    this.data = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       paymentId = Value(paymentId),
       createdAt = Value(createdAt);
  static Insertable<PaymentQuestionRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? paymentId,
    Expression<String>? data,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (paymentId != null) 'payment_id': paymentId,
      if (data != null) 'data': data,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentQuestionsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? paymentId,
    Value<String?>? data,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PaymentQuestionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      paymentId: paymentId ?? this.paymentId,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (paymentId.present) {
      map['payment_id'] = Variable<String>(paymentId.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentQuestionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('paymentId: $paymentId, ')
          ..write('data: $data, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ClutchDb extends GeneratedDatabase {
  _$ClutchDb(QueryExecutor e) : super(e);
  $ClutchDbManager get managers => $ClutchDbManager(this);
  late final $CardsTable cards = $CardsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $PaymentsTable payments = $PaymentsTable(this);
  late final $SuggestionsTable suggestions = $SuggestionsTable(this);
  late final $MerchantOverridesTable merchantOverrides =
      $MerchantOverridesTable(this);
  late final $CatalogueCacheTable catalogueCache = $CatalogueCacheTable(this);
  late final $SeenAlertsTable seenAlerts = $SeenAlertsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $StatementsTable statements = $StatementsTable(this);
  late final $BenefitUsesTable benefitUses = $BenefitUsesTable(this);
  late final $SmsSeenTable smsSeen = $SmsSeenTable(this);
  late final $UnparsedSmsTable unparsedSms = $UnparsedSmsTable(this);
  late final $PendingPaymentsTable pendingPayments = $PendingPaymentsTable(
    this,
  );
  late final $AutopaysTable autopays = $AutopaysTable(this);
  late final $SpendStartsTable spendStarts = $SpendStartsTable(this);
  late final $PaymentQuestionsTable paymentQuestions = $PaymentQuestionsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cards,
    accounts,
    payments,
    suggestions,
    merchantOverrides,
    catalogueCache,
    seenAlerts,
    settings,
    statements,
    benefitUses,
    smsSeen,
    unparsedSms,
    pendingPayments,
    autopays,
    spendStarts,
    paymentQuestions,
  ];
}

typedef $$CardsTableCreateCompanionBuilder = CardsCompanion Function({
  required String id,
  required String catalogueCardId,
  required String bank,
  required String name,
  required String last4,
  required String network,
  required int billingDay,
  required int dueDay,
  required int anniversaryMonth,
  Value<bool> isDefault,
  Value<bool> paysInFull,
  Value<bool> upiLinked,
  Value<int?> pointsBalance,
  Value<String> conditionsOff,
  Value<int> rowid,
});
typedef $$CardsTableUpdateCompanionBuilder = CardsCompanion Function({
  Value<String> id,
  Value<String> catalogueCardId,
  Value<String> bank,
  Value<String> name,
  Value<String> last4,
  Value<String> network,
  Value<int> billingDay,
  Value<int> dueDay,
  Value<int> anniversaryMonth,
  Value<bool> isDefault,
  Value<bool> paysInFull,
  Value<bool> upiLinked,
  Value<int?> pointsBalance,
  Value<String> conditionsOff,
  Value<int> rowid,
});

class $$CardsTableFilterComposer extends Composer<_$ClutchDb, $CardsTable> {
  $$CardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogueCardId => $composableBuilder(
    column: $table.catalogueCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anniversaryMonth => $composableBuilder(
    column: $table.anniversaryMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get paysInFull => $composableBuilder(
    column: $table.paysInFull,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get upiLinked => $composableBuilder(
    column: $table.upiLinked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conditionsOff => $composableBuilder(
    column: $table.conditionsOff,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CardsTableOrderingComposer extends Composer<_$ClutchDb, $CardsTable> {
  $$CardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogueCardId => $composableBuilder(
    column: $table.catalogueCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anniversaryMonth => $composableBuilder(
    column: $table.anniversaryMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get paysInFull => $composableBuilder(
    column: $table.paysInFull,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get upiLinked => $composableBuilder(
    column: $table.upiLinked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conditionsOff => $composableBuilder(
    column: $table.conditionsOff,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CardsTableAnnotationComposer extends Composer<_$ClutchDb, $CardsTable> {
  $$CardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get catalogueCardId => $composableBuilder(
    column: $table.catalogueCardId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bank =>
      $composableBuilder(column: $table.bank, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<int> get anniversaryMonth => $composableBuilder(
    column: $table.anniversaryMonth,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get paysInFull => $composableBuilder(
    column: $table.paysInFull,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get upiLinked =>
      $composableBuilder(column: $table.upiLinked, builder: (column) => column);

  GeneratedColumn<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => column,
  );

  GeneratedColumn<String> get conditionsOff => $composableBuilder(
    column: $table.conditionsOff,
    builder: (column) => column,
  );
}

class $$CardsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $CardsTable,
          Card,
          $$CardsTableFilterComposer,
          $$CardsTableOrderingComposer,
          $$CardsTableAnnotationComposer,
          $$CardsTableCreateCompanionBuilder,
          $$CardsTableUpdateCompanionBuilder,
          (Card, BaseReferences<_$ClutchDb, $CardsTable, Card>),
          Card,
          PrefetchHooks Function()
        > {
  $$CardsTableTableManager(_$ClutchDb db, $CardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> catalogueCardId = const Value.absent(),
                Value<String> bank = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> last4 = const Value.absent(),
                Value<String> network = const Value.absent(),
                Value<int> billingDay = const Value.absent(),
                Value<int> dueDay = const Value.absent(),
                Value<int> anniversaryMonth = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> paysInFull = const Value.absent(),
                Value<bool> upiLinked = const Value.absent(),
                Value<int?> pointsBalance = const Value.absent(),
                Value<String> conditionsOff = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CardsCompanion(
                id: id,
                catalogueCardId: catalogueCardId,
                bank: bank,
                name: name,
                last4: last4,
                network: network,
                billingDay: billingDay,
                dueDay: dueDay,
                anniversaryMonth: anniversaryMonth,
                isDefault: isDefault,
                paysInFull: paysInFull,
                upiLinked: upiLinked,
                pointsBalance: pointsBalance,
                conditionsOff: conditionsOff,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String catalogueCardId,
                required String bank,
                required String name,
                required String last4,
                required String network,
                required int billingDay,
                required int dueDay,
                required int anniversaryMonth,
                Value<bool> isDefault = const Value.absent(),
                Value<bool> paysInFull = const Value.absent(),
                Value<bool> upiLinked = const Value.absent(),
                Value<int?> pointsBalance = const Value.absent(),
                Value<String> conditionsOff = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CardsCompanion.insert(
                id: id,
                catalogueCardId: catalogueCardId,
                bank: bank,
                name: name,
                last4: last4,
                network: network,
                billingDay: billingDay,
                dueDay: dueDay,
                anniversaryMonth: anniversaryMonth,
                isDefault: isDefault,
                paysInFull: paysInFull,
                upiLinked: upiLinked,
                pointsBalance: pointsBalance,
                conditionsOff: conditionsOff,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CardsTable, Card>(table),
                  BaseReferences<_$ClutchDb, $CardsTable, Card>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CardsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $CardsTable,
      Card,
      $$CardsTableFilterComposer,
      $$CardsTableOrderingComposer,
      $$CardsTableAnnotationComposer,
      $$CardsTableCreateCompanionBuilder,
      $$CardsTableUpdateCompanionBuilder,
      (Card, BaseReferences<_$ClutchDb, $CardsTable, Card>),
      Card,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String bank,
  required String label,
  Value<bool> hasDebitCard,
  Value<bool> upiEnabled,
  Value<bool> isDefault,
  Value<String?> accountLast4,
  Value<String?> debitLast4,
  Value<String?> debitNetwork,
  Value<String?> debitCatalogueId,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> bank,
  Value<String> label,
  Value<bool> hasDebitCard,
  Value<bool> upiEnabled,
  Value<bool> isDefault,
  Value<String?> accountLast4,
  Value<String?> debitLast4,
  Value<String?> debitNetwork,
  Value<String?> debitCatalogueId,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer
    extends Composer<_$ClutchDb, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasDebitCard => $composableBuilder(
    column: $table.hasDebitCard,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get upiEnabled => $composableBuilder(
    column: $table.upiEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountLast4 => $composableBuilder(
    column: $table.accountLast4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debitLast4 => $composableBuilder(
    column: $table.debitLast4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debitNetwork => $composableBuilder(
    column: $table.debitNetwork,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debitCatalogueId => $composableBuilder(
    column: $table.debitCatalogueId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$ClutchDb, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bank => $composableBuilder(
    column: $table.bank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasDebitCard => $composableBuilder(
    column: $table.hasDebitCard,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get upiEnabled => $composableBuilder(
    column: $table.upiEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountLast4 => $composableBuilder(
    column: $table.accountLast4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debitLast4 => $composableBuilder(
    column: $table.debitLast4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debitNetwork => $composableBuilder(
    column: $table.debitNetwork,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debitCatalogueId => $composableBuilder(
    column: $table.debitCatalogueId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$ClutchDb, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bank =>
      $composableBuilder(column: $table.bank, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get hasDebitCard => $composableBuilder(
    column: $table.hasDebitCard,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get upiEnabled => $composableBuilder(
    column: $table.upiEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<String> get accountLast4 => $composableBuilder(
    column: $table.accountLast4,
    builder: (column) => column,
  );

  GeneratedColumn<String> get debitLast4 => $composableBuilder(
    column: $table.debitLast4,
    builder: (column) => column,
  );

  GeneratedColumn<String> get debitNetwork => $composableBuilder(
    column: $table.debitNetwork,
    builder: (column) => column,
  );

  GeneratedColumn<String> get debitCatalogueId => $composableBuilder(
    column: $table.debitCatalogueId,
    builder: (column) => column,
  );
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, BaseReferences<_$ClutchDb, $AccountsTable, Account>),
          Account,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$ClutchDb db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bank = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<bool> hasDebitCard = const Value.absent(),
                Value<bool> upiEnabled = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> accountLast4 = const Value.absent(),
                Value<String?> debitLast4 = const Value.absent(),
                Value<String?> debitNetwork = const Value.absent(),
                Value<String?> debitCatalogueId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                bank: bank,
                label: label,
                hasDebitCard: hasDebitCard,
                upiEnabled: upiEnabled,
                isDefault: isDefault,
                accountLast4: accountLast4,
                debitLast4: debitLast4,
                debitNetwork: debitNetwork,
                debitCatalogueId: debitCatalogueId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bank,
                required String label,
                Value<bool> hasDebitCard = const Value.absent(),
                Value<bool> upiEnabled = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> accountLast4 = const Value.absent(),
                Value<String?> debitLast4 = const Value.absent(),
                Value<String?> debitNetwork = const Value.absent(),
                Value<String?> debitCatalogueId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                bank: bank,
                label: label,
                hasDebitCard: hasDebitCard,
                upiEnabled: upiEnabled,
                isDefault: isDefault,
                accountLast4: accountLast4,
                debitLast4: debitLast4,
                debitNetwork: debitNetwork,
                debitCatalogueId: debitCatalogueId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, Account>(table),
                  BaseReferences<_$ClutchDb, $AccountsTable, Account>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, BaseReferences<_$ClutchDb, $AccountsTable, Account>),
      Account,
      PrefetchHooks Function()
    >;
typedef $$PaymentsTableCreateCompanionBuilder = PaymentsCompanion Function({
  required String id,
  required DateTime at,
  required int amountPaise,
  required String merchantName,
  Value<String?> upiId,
  Value<String?> mcc,
  required String category,
  Value<double> confidence,
  Value<bool> isPerson,
  required String channel,
  Value<bool> isInternational,
  required String methodId,
  Value<String?> offerId,
  required int usedValuePaise,
  required int bestValuePaise,
  required int defaultValuePaise,
  required int rewardsPaise,
  Value<int> extraDays,
  Value<String> direction,
  Value<String> source,
  Value<String?> rawMerchant,
  Value<String?> last4,
  Value<String?> refNo,
  Value<bool> excluded,
  Value<String?> splitOf,
  Value<String?> note,
  Value<String> tag,
  Value<bool> needsCheck,
  Value<String?> refundOf,
  Value<int> rowid,
});
typedef $$PaymentsTableUpdateCompanionBuilder = PaymentsCompanion Function({
  Value<String> id,
  Value<DateTime> at,
  Value<int> amountPaise,
  Value<String> merchantName,
  Value<String?> upiId,
  Value<String?> mcc,
  Value<String> category,
  Value<double> confidence,
  Value<bool> isPerson,
  Value<String> channel,
  Value<bool> isInternational,
  Value<String> methodId,
  Value<String?> offerId,
  Value<int> usedValuePaise,
  Value<int> bestValuePaise,
  Value<int> defaultValuePaise,
  Value<int> rewardsPaise,
  Value<int> extraDays,
  Value<String> direction,
  Value<String> source,
  Value<String?> rawMerchant,
  Value<String?> last4,
  Value<String?> refNo,
  Value<bool> excluded,
  Value<String?> splitOf,
  Value<String?> note,
  Value<String> tag,
  Value<bool> needsCheck,
  Value<String?> refundOf,
  Value<int> rowid,
});

class $$PaymentsTableFilterComposer
    extends Composer<_$ClutchDb, $PaymentsTable> {
  $$PaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mcc => $composableBuilder(
    column: $table.mcc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPerson => $composableBuilder(
    column: $table.isPerson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get methodId => $composableBuilder(
    column: $table.methodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offerId => $composableBuilder(
    column: $table.offerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usedValuePaise => $composableBuilder(
    column: $table.usedValuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rewardsPaise => $composableBuilder(
    column: $table.rewardsPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get extraDays => $composableBuilder(
    column: $table.extraDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawMerchant => $composableBuilder(
    column: $table.rawMerchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get excluded => $composableBuilder(
    column: $table.excluded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get splitOf => $composableBuilder(
    column: $table.splitOf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsCheck => $composableBuilder(
    column: $table.needsCheck,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refundOf => $composableBuilder(
    column: $table.refundOf,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PaymentsTableOrderingComposer
    extends Composer<_$ClutchDb, $PaymentsTable> {
  $$PaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mcc => $composableBuilder(
    column: $table.mcc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPerson => $composableBuilder(
    column: $table.isPerson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get methodId => $composableBuilder(
    column: $table.methodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offerId => $composableBuilder(
    column: $table.offerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usedValuePaise => $composableBuilder(
    column: $table.usedValuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rewardsPaise => $composableBuilder(
    column: $table.rewardsPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get extraDays => $composableBuilder(
    column: $table.extraDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawMerchant => $composableBuilder(
    column: $table.rawMerchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get excluded => $composableBuilder(
    column: $table.excluded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get splitOf => $composableBuilder(
    column: $table.splitOf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsCheck => $composableBuilder(
    column: $table.needsCheck,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refundOf => $composableBuilder(
    column: $table.refundOf,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PaymentsTableAnnotationComposer
    extends Composer<_$ClutchDb, $PaymentsTable> {
  $$PaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<String> get mcc =>
      $composableBuilder(column: $table.mcc, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPerson =>
      $composableBuilder(column: $table.isPerson, builder: (column) => column);

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => column,
  );

  GeneratedColumn<String> get methodId =>
      $composableBuilder(column: $table.methodId, builder: (column) => column);

  GeneratedColumn<String> get offerId =>
      $composableBuilder(column: $table.offerId, builder: (column) => column);

  GeneratedColumn<int> get usedValuePaise => $composableBuilder(
    column: $table.usedValuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rewardsPaise => $composableBuilder(
    column: $table.rewardsPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get extraDays =>
      $composableBuilder(column: $table.extraDays, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get rawMerchant => $composableBuilder(
    column: $table.rawMerchant,
    builder: (column) => column,
  );

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<String> get refNo =>
      $composableBuilder(column: $table.refNo, builder: (column) => column);

  GeneratedColumn<bool> get excluded =>
      $composableBuilder(column: $table.excluded, builder: (column) => column);

  GeneratedColumn<String> get splitOf =>
      $composableBuilder(column: $table.splitOf, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<bool> get needsCheck => $composableBuilder(
    column: $table.needsCheck,
    builder: (column) => column,
  );

  GeneratedColumn<String> get refundOf =>
      $composableBuilder(column: $table.refundOf, builder: (column) => column);
}

class $$PaymentsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $PaymentsTable,
          Payment,
          $$PaymentsTableFilterComposer,
          $$PaymentsTableOrderingComposer,
          $$PaymentsTableAnnotationComposer,
          $$PaymentsTableCreateCompanionBuilder,
          $$PaymentsTableUpdateCompanionBuilder,
          (Payment, BaseReferences<_$ClutchDb, $PaymentsTable, Payment>),
          Payment,
          PrefetchHooks Function()
        > {
  $$PaymentsTableTableManager(_$ClutchDb db, $PaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> merchantName = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> mcc = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<bool> isPerson = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<bool> isInternational = const Value.absent(),
                Value<String> methodId = const Value.absent(),
                Value<String?> offerId = const Value.absent(),
                Value<int> usedValuePaise = const Value.absent(),
                Value<int> bestValuePaise = const Value.absent(),
                Value<int> defaultValuePaise = const Value.absent(),
                Value<int> rewardsPaise = const Value.absent(),
                Value<int> extraDays = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> rawMerchant = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                Value<String?> splitOf = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<bool> needsCheck = const Value.absent(),
                Value<String?> refundOf = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                at: at,
                amountPaise: amountPaise,
                merchantName: merchantName,
                upiId: upiId,
                mcc: mcc,
                category: category,
                confidence: confidence,
                isPerson: isPerson,
                channel: channel,
                isInternational: isInternational,
                methodId: methodId,
                offerId: offerId,
                usedValuePaise: usedValuePaise,
                bestValuePaise: bestValuePaise,
                defaultValuePaise: defaultValuePaise,
                rewardsPaise: rewardsPaise,
                extraDays: extraDays,
                direction: direction,
                source: source,
                rawMerchant: rawMerchant,
                last4: last4,
                refNo: refNo,
                excluded: excluded,
                splitOf: splitOf,
                note: note,
                tag: tag,
                needsCheck: needsCheck,
                refundOf: refundOf,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime at,
                required int amountPaise,
                required String merchantName,
                Value<String?> upiId = const Value.absent(),
                Value<String?> mcc = const Value.absent(),
                required String category,
                Value<double> confidence = const Value.absent(),
                Value<bool> isPerson = const Value.absent(),
                required String channel,
                Value<bool> isInternational = const Value.absent(),
                required String methodId,
                Value<String?> offerId = const Value.absent(),
                required int usedValuePaise,
                required int bestValuePaise,
                required int defaultValuePaise,
                required int rewardsPaise,
                Value<int> extraDays = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> rawMerchant = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<bool> excluded = const Value.absent(),
                Value<String?> splitOf = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<bool> needsCheck = const Value.absent(),
                Value<String?> refundOf = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion.insert(
                id: id,
                at: at,
                amountPaise: amountPaise,
                merchantName: merchantName,
                upiId: upiId,
                mcc: mcc,
                category: category,
                confidence: confidence,
                isPerson: isPerson,
                channel: channel,
                isInternational: isInternational,
                methodId: methodId,
                offerId: offerId,
                usedValuePaise: usedValuePaise,
                bestValuePaise: bestValuePaise,
                defaultValuePaise: defaultValuePaise,
                rewardsPaise: rewardsPaise,
                extraDays: extraDays,
                direction: direction,
                source: source,
                rawMerchant: rawMerchant,
                last4: last4,
                refNo: refNo,
                excluded: excluded,
                splitOf: splitOf,
                note: note,
                tag: tag,
                needsCheck: needsCheck,
                refundOf: refundOf,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentsTable, Payment>(table),
                  BaseReferences<_$ClutchDb, $PaymentsTable, Payment>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $PaymentsTable,
      Payment,
      $$PaymentsTableFilterComposer,
      $$PaymentsTableOrderingComposer,
      $$PaymentsTableAnnotationComposer,
      $$PaymentsTableCreateCompanionBuilder,
      $$PaymentsTableUpdateCompanionBuilder,
      (Payment, BaseReferences<_$ClutchDb, $PaymentsTable, Payment>),
      Payment,
      PrefetchHooks Function()
    >;
typedef $$SuggestionsTableCreateCompanionBuilder =
    SuggestionsCompanion Function({
      Value<int> id,
      required DateTime at,
      required String bestMethodId,
      required int bestValuePaise,
      required int defaultValuePaise,
    });
typedef $$SuggestionsTableUpdateCompanionBuilder =
    SuggestionsCompanion Function({
      Value<int> id,
      Value<DateTime> at,
      Value<String> bestMethodId,
      Value<int> bestValuePaise,
      Value<int> defaultValuePaise,
    });

class $$SuggestionsTableFilterComposer
    extends Composer<_$ClutchDb, $SuggestionsTable> {
  $$SuggestionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bestMethodId => $composableBuilder(
    column: $table.bestMethodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SuggestionsTableOrderingComposer
    extends Composer<_$ClutchDb, $SuggestionsTable> {
  $$SuggestionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bestMethodId => $composableBuilder(
    column: $table.bestMethodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SuggestionsTableAnnotationComposer
    extends Composer<_$ClutchDb, $SuggestionsTable> {
  $$SuggestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get bestMethodId => $composableBuilder(
    column: $table.bestMethodId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bestValuePaise => $composableBuilder(
    column: $table.bestValuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultValuePaise => $composableBuilder(
    column: $table.defaultValuePaise,
    builder: (column) => column,
  );
}

class $$SuggestionsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $SuggestionsTable,
          Suggestion,
          $$SuggestionsTableFilterComposer,
          $$SuggestionsTableOrderingComposer,
          $$SuggestionsTableAnnotationComposer,
          $$SuggestionsTableCreateCompanionBuilder,
          $$SuggestionsTableUpdateCompanionBuilder,
          (
            Suggestion,
            BaseReferences<_$ClutchDb, $SuggestionsTable, Suggestion>,
          ),
          Suggestion,
          PrefetchHooks Function()
        > {
  $$SuggestionsTableTableManager(_$ClutchDb db, $SuggestionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SuggestionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SuggestionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SuggestionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String> bestMethodId = const Value.absent(),
                Value<int> bestValuePaise = const Value.absent(),
                Value<int> defaultValuePaise = const Value.absent(),
              }) => SuggestionsCompanion(
                id: id,
                at: at,
                bestMethodId: bestMethodId,
                bestValuePaise: bestValuePaise,
                defaultValuePaise: defaultValuePaise,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime at,
                required String bestMethodId,
                required int bestValuePaise,
                required int defaultValuePaise,
              }) => SuggestionsCompanion.insert(
                id: id,
                at: at,
                bestMethodId: bestMethodId,
                bestValuePaise: bestValuePaise,
                defaultValuePaise: defaultValuePaise,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SuggestionsTable, Suggestion>(table),
                  BaseReferences<_$ClutchDb, $SuggestionsTable, Suggestion>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SuggestionsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $SuggestionsTable,
      Suggestion,
      $$SuggestionsTableFilterComposer,
      $$SuggestionsTableOrderingComposer,
      $$SuggestionsTableAnnotationComposer,
      $$SuggestionsTableCreateCompanionBuilder,
      $$SuggestionsTableUpdateCompanionBuilder,
      (Suggestion, BaseReferences<_$ClutchDb, $SuggestionsTable, Suggestion>),
      Suggestion,
      PrefetchHooks Function()
    >;
typedef $$MerchantOverridesTableCreateCompanionBuilder =
    MerchantOverridesCompanion Function({
      required String payeeKey,
      required String category,
      Value<int> rowid,
    });
typedef $$MerchantOverridesTableUpdateCompanionBuilder =
    MerchantOverridesCompanion Function({
      Value<String> payeeKey,
      Value<String> category,
      Value<int> rowid,
    });

class $$MerchantOverridesTableFilterComposer
    extends Composer<_$ClutchDb, $MerchantOverridesTable> {
  $$MerchantOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MerchantOverridesTableOrderingComposer
    extends Composer<_$ClutchDb, $MerchantOverridesTable> {
  $$MerchantOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MerchantOverridesTableAnnotationComposer
    extends Composer<_$ClutchDb, $MerchantOverridesTable> {
  $$MerchantOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get payeeKey =>
      $composableBuilder(column: $table.payeeKey, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);
}

class $$MerchantOverridesTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $MerchantOverridesTable,
          MerchantOverride,
          $$MerchantOverridesTableFilterComposer,
          $$MerchantOverridesTableOrderingComposer,
          $$MerchantOverridesTableAnnotationComposer,
          $$MerchantOverridesTableCreateCompanionBuilder,
          $$MerchantOverridesTableUpdateCompanionBuilder,
          (
            MerchantOverride,
            BaseReferences<
              _$ClutchDb,
              $MerchantOverridesTable,
              MerchantOverride
            >,
          ),
          MerchantOverride,
          PrefetchHooks Function()
        > {
  $$MerchantOverridesTableTableManager(
    _$ClutchDb db,
    $MerchantOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantOverridesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> payeeKey = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantOverridesCompanion(
                payeeKey: payeeKey,
                category: category,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String payeeKey,
                required String category,
                Value<int> rowid = const Value.absent(),
              }) => MerchantOverridesCompanion.insert(
                payeeKey: payeeKey,
                category: category,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantOverridesTable, MerchantOverride>(table),
                  BaseReferences<
                    _$ClutchDb,
                    $MerchantOverridesTable,
                    MerchantOverride
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MerchantOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $MerchantOverridesTable,
      MerchantOverride,
      $$MerchantOverridesTableFilterComposer,
      $$MerchantOverridesTableOrderingComposer,
      $$MerchantOverridesTableAnnotationComposer,
      $$MerchantOverridesTableCreateCompanionBuilder,
      $$MerchantOverridesTableUpdateCompanionBuilder,
      (
        MerchantOverride,
        BaseReferences<_$ClutchDb, $MerchantOverridesTable, MerchantOverride>,
      ),
      MerchantOverride,
      PrefetchHooks Function()
    >;
typedef $$CatalogueCacheTableCreateCompanionBuilder =
    CatalogueCacheCompanion Function({
      Value<int> id,
      required String json,
      Value<String?> previousJson,
      Value<String?> etag,
      required String version,
      required DateTime fetchedAt,
      Value<DateTime?> lastCheckAt,
    });
typedef $$CatalogueCacheTableUpdateCompanionBuilder =
    CatalogueCacheCompanion Function({
      Value<int> id,
      Value<String> json,
      Value<String?> previousJson,
      Value<String?> etag,
      Value<String> version,
      Value<DateTime> fetchedAt,
      Value<DateTime?> lastCheckAt,
    });

class $$CatalogueCacheTableFilterComposer
    extends Composer<_$ClutchDb, $CatalogueCacheTable> {
  $$CatalogueCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousJson => $composableBuilder(
    column: $table.previousJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CatalogueCacheTableOrderingComposer
    extends Composer<_$ClutchDb, $CatalogueCacheTable> {
  $$CatalogueCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousJson => $composableBuilder(
    column: $table.previousJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CatalogueCacheTableAnnotationComposer
    extends Composer<_$ClutchDb, $CatalogueCacheTable> {
  $$CatalogueCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<String> get previousJson => $composableBuilder(
    column: $table.previousJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => column,
  );
}

class $$CatalogueCacheTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $CatalogueCacheTable,
          CatalogueCacheData,
          $$CatalogueCacheTableFilterComposer,
          $$CatalogueCacheTableOrderingComposer,
          $$CatalogueCacheTableAnnotationComposer,
          $$CatalogueCacheTableCreateCompanionBuilder,
          $$CatalogueCacheTableUpdateCompanionBuilder,
          (
            CatalogueCacheData,
            BaseReferences<
              _$ClutchDb,
              $CatalogueCacheTable,
              CatalogueCacheData
            >,
          ),
          CatalogueCacheData,
          PrefetchHooks Function()
        > {
  $$CatalogueCacheTableTableManager(_$ClutchDb db, $CatalogueCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogueCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogueCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogueCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<String?> previousJson = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<DateTime?> lastCheckAt = const Value.absent(),
              }) => CatalogueCacheCompanion(
                id: id,
                json: json,
                previousJson: previousJson,
                etag: etag,
                version: version,
                fetchedAt: fetchedAt,
                lastCheckAt: lastCheckAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String json,
                Value<String?> previousJson = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                required String version,
                required DateTime fetchedAt,
                Value<DateTime?> lastCheckAt = const Value.absent(),
              }) => CatalogueCacheCompanion.insert(
                id: id,
                json: json,
                previousJson: previousJson,
                etag: etag,
                version: version,
                fetchedAt: fetchedAt,
                lastCheckAt: lastCheckAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogueCacheTable, CatalogueCacheData>(table),
                  BaseReferences<
                    _$ClutchDb,
                    $CatalogueCacheTable,
                    CatalogueCacheData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CatalogueCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $CatalogueCacheTable,
      CatalogueCacheData,
      $$CatalogueCacheTableFilterComposer,
      $$CatalogueCacheTableOrderingComposer,
      $$CatalogueCacheTableAnnotationComposer,
      $$CatalogueCacheTableCreateCompanionBuilder,
      $$CatalogueCacheTableUpdateCompanionBuilder,
      (
        CatalogueCacheData,
        BaseReferences<_$ClutchDb, $CatalogueCacheTable, CatalogueCacheData>,
      ),
      CatalogueCacheData,
      PrefetchHooks Function()
    >;
typedef $$SeenAlertsTableCreateCompanionBuilder = SeenAlertsCompanion Function({
  required String id,
  Value<bool> dismissed,
  Value<int> rowid,
});
typedef $$SeenAlertsTableUpdateCompanionBuilder = SeenAlertsCompanion Function({
  Value<String> id,
  Value<bool> dismissed,
  Value<int> rowid,
});

class $$SeenAlertsTableFilterComposer
    extends Composer<_$ClutchDb, $SeenAlertsTable> {
  $$SeenAlertsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SeenAlertsTableOrderingComposer
    extends Composer<_$ClutchDb, $SeenAlertsTable> {
  $$SeenAlertsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SeenAlertsTableAnnotationComposer
    extends Composer<_$ClutchDb, $SeenAlertsTable> {
  $$SeenAlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get dismissed =>
      $composableBuilder(column: $table.dismissed, builder: (column) => column);
}

class $$SeenAlertsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $SeenAlertsTable,
          SeenAlert,
          $$SeenAlertsTableFilterComposer,
          $$SeenAlertsTableOrderingComposer,
          $$SeenAlertsTableAnnotationComposer,
          $$SeenAlertsTableCreateCompanionBuilder,
          $$SeenAlertsTableUpdateCompanionBuilder,
          (SeenAlert, BaseReferences<_$ClutchDb, $SeenAlertsTable, SeenAlert>),
          SeenAlert,
          PrefetchHooks Function()
        > {
  $$SeenAlertsTableTableManager(_$ClutchDb db, $SeenAlertsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeenAlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeenAlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeenAlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<bool> dismissed = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SeenAlertsCompanion(id: id, dismissed: dismissed, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> dismissed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeenAlertsCompanion.insert(
                id: id,
                dismissed: dismissed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeenAlertsTable, SeenAlert>(table),
                  BaseReferences<_$ClutchDb, $SeenAlertsTable, SeenAlert>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SeenAlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $SeenAlertsTable,
      SeenAlert,
      $$SeenAlertsTableFilterComposer,
      $$SeenAlertsTableOrderingComposer,
      $$SeenAlertsTableAnnotationComposer,
      $$SeenAlertsTableCreateCompanionBuilder,
      $$SeenAlertsTableUpdateCompanionBuilder,
      (SeenAlert, BaseReferences<_$ClutchDb, $SeenAlertsTable, SeenAlert>),
      SeenAlert,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$ClutchDb, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$ClutchDb, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$ClutchDb, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $SettingsTable,
          Setting,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (Setting, BaseReferences<_$ClutchDb, $SettingsTable, Setting>),
          Setting,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$ClutchDb db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, Setting>(table),
                  BaseReferences<_$ClutchDb, $SettingsTable, Setting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $SettingsTable,
      Setting,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (Setting, BaseReferences<_$ClutchDb, $SettingsTable, Setting>),
      Setting,
      PrefetchHooks Function()
    >;
typedef $$StatementsTableCreateCompanionBuilder = StatementsCompanion Function({
  required String cardId,
  required DateTime statementDate,
  required DateTime dueDate,
  required int totalDuePaise,
  Value<int?> minDuePaise,
  Value<int?> pointsBalance,
  Value<DateTime?> paidOn,
  Value<int> rowid,
});
typedef $$StatementsTableUpdateCompanionBuilder = StatementsCompanion Function({
  Value<String> cardId,
  Value<DateTime> statementDate,
  Value<DateTime> dueDate,
  Value<int> totalDuePaise,
  Value<int?> minDuePaise,
  Value<int?> pointsBalance,
  Value<DateTime?> paidOn,
  Value<int> rowid,
});

class $$StatementsTableFilterComposer
    extends Composer<_$ClutchDb, $StatementsTable> {
  $$StatementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalDuePaise => $composableBuilder(
    column: $table.totalDuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minDuePaise => $composableBuilder(
    column: $table.minDuePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get paidOn => $composableBuilder(
    column: $table.paidOn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StatementsTableOrderingComposer
    extends Composer<_$ClutchDb, $StatementsTable> {
  $$StatementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalDuePaise => $composableBuilder(
    column: $table.totalDuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minDuePaise => $composableBuilder(
    column: $table.minDuePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get paidOn => $composableBuilder(
    column: $table.paidOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StatementsTableAnnotationComposer
    extends Composer<_$ClutchDb, $StatementsTable> {
  $$StatementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<DateTime> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<int> get totalDuePaise => $composableBuilder(
    column: $table.totalDuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get minDuePaise => $composableBuilder(
    column: $table.minDuePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pointsBalance => $composableBuilder(
    column: $table.pointsBalance,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get paidOn =>
      $composableBuilder(column: $table.paidOn, builder: (column) => column);
}

class $$StatementsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $StatementsTable,
          StatementRow,
          $$StatementsTableFilterComposer,
          $$StatementsTableOrderingComposer,
          $$StatementsTableAnnotationComposer,
          $$StatementsTableCreateCompanionBuilder,
          $$StatementsTableUpdateCompanionBuilder,
          (
            StatementRow,
            BaseReferences<_$ClutchDb, $StatementsTable, StatementRow>,
          ),
          StatementRow,
          PrefetchHooks Function()
        > {
  $$StatementsTableTableManager(_$ClutchDb db, $StatementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<DateTime> statementDate = const Value.absent(),
                Value<DateTime> dueDate = const Value.absent(),
                Value<int> totalDuePaise = const Value.absent(),
                Value<int?> minDuePaise = const Value.absent(),
                Value<int?> pointsBalance = const Value.absent(),
                Value<DateTime?> paidOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatementsCompanion(
                cardId: cardId,
                statementDate: statementDate,
                dueDate: dueDate,
                totalDuePaise: totalDuePaise,
                minDuePaise: minDuePaise,
                pointsBalance: pointsBalance,
                paidOn: paidOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required DateTime statementDate,
                required DateTime dueDate,
                required int totalDuePaise,
                Value<int?> minDuePaise = const Value.absent(),
                Value<int?> pointsBalance = const Value.absent(),
                Value<DateTime?> paidOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatementsCompanion.insert(
                cardId: cardId,
                statementDate: statementDate,
                dueDate: dueDate,
                totalDuePaise: totalDuePaise,
                minDuePaise: minDuePaise,
                pointsBalance: pointsBalance,
                paidOn: paidOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StatementsTable, StatementRow>(table),
                  BaseReferences<_$ClutchDb, $StatementsTable, StatementRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StatementsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $StatementsTable,
      StatementRow,
      $$StatementsTableFilterComposer,
      $$StatementsTableOrderingComposer,
      $$StatementsTableAnnotationComposer,
      $$StatementsTableCreateCompanionBuilder,
      $$StatementsTableUpdateCompanionBuilder,
      (
        StatementRow,
        BaseReferences<_$ClutchDb, $StatementsTable, StatementRow>,
      ),
      StatementRow,
      PrefetchHooks Function()
    >;
typedef $$BenefitUsesTableCreateCompanionBuilder =
    BenefitUsesCompanion Function({
      Value<int> id,
      required String benefitId,
      required DateTime at,
    });
typedef $$BenefitUsesTableUpdateCompanionBuilder =
    BenefitUsesCompanion Function({
      Value<int> id,
      Value<String> benefitId,
      Value<DateTime> at,
    });

class $$BenefitUsesTableFilterComposer
    extends Composer<_$ClutchDb, $BenefitUsesTable> {
  $$BenefitUsesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get benefitId => $composableBuilder(
    column: $table.benefitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BenefitUsesTableOrderingComposer
    extends Composer<_$ClutchDb, $BenefitUsesTable> {
  $$BenefitUsesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get benefitId => $composableBuilder(
    column: $table.benefitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BenefitUsesTableAnnotationComposer
    extends Composer<_$ClutchDb, $BenefitUsesTable> {
  $$BenefitUsesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get benefitId =>
      $composableBuilder(column: $table.benefitId, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$BenefitUsesTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $BenefitUsesTable,
          BenefitUse,
          $$BenefitUsesTableFilterComposer,
          $$BenefitUsesTableOrderingComposer,
          $$BenefitUsesTableAnnotationComposer,
          $$BenefitUsesTableCreateCompanionBuilder,
          $$BenefitUsesTableUpdateCompanionBuilder,
          (
            BenefitUse,
            BaseReferences<_$ClutchDb, $BenefitUsesTable, BenefitUse>,
          ),
          BenefitUse,
          PrefetchHooks Function()
        > {
  $$BenefitUsesTableTableManager(_$ClutchDb db, $BenefitUsesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BenefitUsesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BenefitUsesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BenefitUsesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> benefitId = const Value.absent(),
            Value<DateTime> at = const Value.absent(),
          }) => BenefitUsesCompanion(id: id, benefitId: benefitId, at: at),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String benefitId,
                required DateTime at,
              }) => BenefitUsesCompanion.insert(
                id: id,
                benefitId: benefitId,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BenefitUsesTable, BenefitUse>(table),
                  BaseReferences<_$ClutchDb, $BenefitUsesTable, BenefitUse>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BenefitUsesTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $BenefitUsesTable,
      BenefitUse,
      $$BenefitUsesTableFilterComposer,
      $$BenefitUsesTableOrderingComposer,
      $$BenefitUsesTableAnnotationComposer,
      $$BenefitUsesTableCreateCompanionBuilder,
      $$BenefitUsesTableUpdateCompanionBuilder,
      (BenefitUse, BaseReferences<_$ClutchDb, $BenefitUsesTable, BenefitUse>),
      BenefitUse,
      PrefetchHooks Function()
    >;
typedef $$SmsSeenTableCreateCompanionBuilder = SmsSeenCompanion Function({
  required String hash,
  Value<int> rowid,
});
typedef $$SmsSeenTableUpdateCompanionBuilder = SmsSeenCompanion Function({
  Value<String> hash,
  Value<int> rowid,
});

class $$SmsSeenTableFilterComposer extends Composer<_$ClutchDb, $SmsSeenTable> {
  $$SmsSeenTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SmsSeenTableOrderingComposer
    extends Composer<_$ClutchDb, $SmsSeenTable> {
  $$SmsSeenTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SmsSeenTableAnnotationComposer
    extends Composer<_$ClutchDb, $SmsSeenTable> {
  $$SmsSeenTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);
}

class $$SmsSeenTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $SmsSeenTable,
          SmsSeenData,
          $$SmsSeenTableFilterComposer,
          $$SmsSeenTableOrderingComposer,
          $$SmsSeenTableAnnotationComposer,
          $$SmsSeenTableCreateCompanionBuilder,
          $$SmsSeenTableUpdateCompanionBuilder,
          (SmsSeenData, BaseReferences<_$ClutchDb, $SmsSeenTable, SmsSeenData>),
          SmsSeenData,
          PrefetchHooks Function()
        > {
  $$SmsSeenTableTableManager(_$ClutchDb db, $SmsSeenTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SmsSeenTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SmsSeenTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SmsSeenTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> hash = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SmsSeenCompanion(hash: hash, rowid: rowid),
          createCompanionCallback: ({
            required String hash,
            Value<int> rowid = const Value.absent(),
          }) => SmsSeenCompanion.insert(hash: hash, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SmsSeenTable, SmsSeenData>(table),
                  BaseReferences<_$ClutchDb, $SmsSeenTable, SmsSeenData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SmsSeenTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $SmsSeenTable,
      SmsSeenData,
      $$SmsSeenTableFilterComposer,
      $$SmsSeenTableOrderingComposer,
      $$SmsSeenTableAnnotationComposer,
      $$SmsSeenTableCreateCompanionBuilder,
      $$SmsSeenTableUpdateCompanionBuilder,
      (SmsSeenData, BaseReferences<_$ClutchDb, $SmsSeenTable, SmsSeenData>),
      SmsSeenData,
      PrefetchHooks Function()
    >;
typedef $$UnparsedSmsTableCreateCompanionBuilder =
    UnparsedSmsCompanion Function({
      Value<int> id,
      required String sender,
      required String redacted,
      required DateTime at,
    });
typedef $$UnparsedSmsTableUpdateCompanionBuilder =
    UnparsedSmsCompanion Function({
      Value<int> id,
      Value<String> sender,
      Value<String> redacted,
      Value<DateTime> at,
    });

class $$UnparsedSmsTableFilterComposer
    extends Composer<_$ClutchDb, $UnparsedSmsTable> {
  $$UnparsedSmsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get redacted => $composableBuilder(
    column: $table.redacted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnparsedSmsTableOrderingComposer
    extends Composer<_$ClutchDb, $UnparsedSmsTable> {
  $$UnparsedSmsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get redacted => $composableBuilder(
    column: $table.redacted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnparsedSmsTableAnnotationComposer
    extends Composer<_$ClutchDb, $UnparsedSmsTable> {
  $$UnparsedSmsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get redacted =>
      $composableBuilder(column: $table.redacted, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$UnparsedSmsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $UnparsedSmsTable,
          UnparsedSm,
          $$UnparsedSmsTableFilterComposer,
          $$UnparsedSmsTableOrderingComposer,
          $$UnparsedSmsTableAnnotationComposer,
          $$UnparsedSmsTableCreateCompanionBuilder,
          $$UnparsedSmsTableUpdateCompanionBuilder,
          (
            UnparsedSm,
            BaseReferences<_$ClutchDb, $UnparsedSmsTable, UnparsedSm>,
          ),
          UnparsedSm,
          PrefetchHooks Function()
        > {
  $$UnparsedSmsTableTableManager(_$ClutchDb db, $UnparsedSmsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnparsedSmsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnparsedSmsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnparsedSmsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sender = const Value.absent(),
                Value<String> redacted = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => UnparsedSmsCompanion(
                id: id,
                sender: sender,
                redacted: redacted,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sender,
                required String redacted,
                required DateTime at,
              }) => UnparsedSmsCompanion.insert(
                id: id,
                sender: sender,
                redacted: redacted,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnparsedSmsTable, UnparsedSm>(table),
                  BaseReferences<_$ClutchDb, $UnparsedSmsTable, UnparsedSm>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnparsedSmsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $UnparsedSmsTable,
      UnparsedSm,
      $$UnparsedSmsTableFilterComposer,
      $$UnparsedSmsTableOrderingComposer,
      $$UnparsedSmsTableAnnotationComposer,
      $$UnparsedSmsTableCreateCompanionBuilder,
      $$UnparsedSmsTableUpdateCompanionBuilder,
      (UnparsedSm, BaseReferences<_$ClutchDb, $UnparsedSmsTable, UnparsedSm>),
      UnparsedSm,
      PrefetchHooks Function()
    >;
typedef $$PendingPaymentsTableCreateCompanionBuilder =
    PendingPaymentsCompanion Function({
      required String id,
      required String merchantName,
      required String category,
      Value<String?> upiId,
      Value<String?> mcc,
      Value<bool> isPerson,
      required int amountPaise,
      required String channel,
      Value<bool> isInternational,
      required String suggestedMethodId,
      required DateTime startedAt,
      Value<bool> notified,
      Value<int> rowid,
    });
typedef $$PendingPaymentsTableUpdateCompanionBuilder =
    PendingPaymentsCompanion Function({
      Value<String> id,
      Value<String> merchantName,
      Value<String> category,
      Value<String?> upiId,
      Value<String?> mcc,
      Value<bool> isPerson,
      Value<int> amountPaise,
      Value<String> channel,
      Value<bool> isInternational,
      Value<String> suggestedMethodId,
      Value<DateTime> startedAt,
      Value<bool> notified,
      Value<int> rowid,
    });

class $$PendingPaymentsTableFilterComposer
    extends Composer<_$ClutchDb, $PendingPaymentsTable> {
  $$PendingPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mcc => $composableBuilder(
    column: $table.mcc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPerson => $composableBuilder(
    column: $table.isPerson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestedMethodId => $composableBuilder(
    column: $table.suggestedMethodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notified => $composableBuilder(
    column: $table.notified,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingPaymentsTableOrderingComposer
    extends Composer<_$ClutchDb, $PendingPaymentsTable> {
  $$PendingPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get upiId => $composableBuilder(
    column: $table.upiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mcc => $composableBuilder(
    column: $table.mcc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPerson => $composableBuilder(
    column: $table.isPerson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedMethodId => $composableBuilder(
    column: $table.suggestedMethodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notified => $composableBuilder(
    column: $table.notified,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingPaymentsTableAnnotationComposer
    extends Composer<_$ClutchDb, $PendingPaymentsTable> {
  $$PendingPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get merchantName => $composableBuilder(
    column: $table.merchantName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<String> get mcc =>
      $composableBuilder(column: $table.mcc, builder: (column) => column);

  GeneratedColumn<bool> get isPerson =>
      $composableBuilder(column: $table.isPerson, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<bool> get isInternational => $composableBuilder(
    column: $table.isInternational,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suggestedMethodId => $composableBuilder(
    column: $table.suggestedMethodId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<bool> get notified =>
      $composableBuilder(column: $table.notified, builder: (column) => column);
}

class $$PendingPaymentsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $PendingPaymentsTable,
          PendingPaymentRow,
          $$PendingPaymentsTableFilterComposer,
          $$PendingPaymentsTableOrderingComposer,
          $$PendingPaymentsTableAnnotationComposer,
          $$PendingPaymentsTableCreateCompanionBuilder,
          $$PendingPaymentsTableUpdateCompanionBuilder,
          (
            PendingPaymentRow,
            BaseReferences<
              _$ClutchDb,
              $PendingPaymentsTable,
              PendingPaymentRow
            >,
          ),
          PendingPaymentRow,
          PrefetchHooks Function()
        > {
  $$PendingPaymentsTableTableManager(_$ClutchDb db, $PendingPaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> merchantName = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String?> upiId = const Value.absent(),
                Value<String?> mcc = const Value.absent(),
                Value<bool> isPerson = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<bool> isInternational = const Value.absent(),
                Value<String> suggestedMethodId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<bool> notified = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPaymentsCompanion(
                id: id,
                merchantName: merchantName,
                category: category,
                upiId: upiId,
                mcc: mcc,
                isPerson: isPerson,
                amountPaise: amountPaise,
                channel: channel,
                isInternational: isInternational,
                suggestedMethodId: suggestedMethodId,
                startedAt: startedAt,
                notified: notified,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String merchantName,
                required String category,
                Value<String?> upiId = const Value.absent(),
                Value<String?> mcc = const Value.absent(),
                Value<bool> isPerson = const Value.absent(),
                required int amountPaise,
                required String channel,
                Value<bool> isInternational = const Value.absent(),
                required String suggestedMethodId,
                required DateTime startedAt,
                Value<bool> notified = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingPaymentsCompanion.insert(
                id: id,
                merchantName: merchantName,
                category: category,
                upiId: upiId,
                mcc: mcc,
                isPerson: isPerson,
                amountPaise: amountPaise,
                channel: channel,
                isInternational: isInternational,
                suggestedMethodId: suggestedMethodId,
                startedAt: startedAt,
                notified: notified,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingPaymentsTable, PendingPaymentRow>(table),
                  BaseReferences<
                    _$ClutchDb,
                    $PendingPaymentsTable,
                    PendingPaymentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $PendingPaymentsTable,
      PendingPaymentRow,
      $$PendingPaymentsTableFilterComposer,
      $$PendingPaymentsTableOrderingComposer,
      $$PendingPaymentsTableAnnotationComposer,
      $$PendingPaymentsTableCreateCompanionBuilder,
      $$PendingPaymentsTableUpdateCompanionBuilder,
      (
        PendingPaymentRow,
        BaseReferences<_$ClutchDb, $PendingPaymentsTable, PendingPaymentRow>,
      ),
      PendingPaymentRow,
      PrefetchHooks Function()
    >;
typedef $$AutopaysTableCreateCompanionBuilder = AutopaysCompanion Function({
  required String id,
  required String payee,
  required String methodId,
  Value<int?> maxAmountPaise,
  Value<String?> cadence,
  Value<DateTime?> registeredOn,
  Value<DateTime?> lastDebitOn,
  Value<DateTime?> nextDebitOn,
  Value<int> rowid,
});
typedef $$AutopaysTableUpdateCompanionBuilder = AutopaysCompanion Function({
  Value<String> id,
  Value<String> payee,
  Value<String> methodId,
  Value<int?> maxAmountPaise,
  Value<String?> cadence,
  Value<DateTime?> registeredOn,
  Value<DateTime?> lastDebitOn,
  Value<DateTime?> nextDebitOn,
  Value<int> rowid,
});

class $$AutopaysTableFilterComposer
    extends Composer<_$ClutchDb, $AutopaysTable> {
  $$AutopaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get methodId => $composableBuilder(
    column: $table.methodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxAmountPaise => $composableBuilder(
    column: $table.maxAmountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cadence => $composableBuilder(
    column: $table.cadence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get registeredOn => $composableBuilder(
    column: $table.registeredOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastDebitOn => $composableBuilder(
    column: $table.lastDebitOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextDebitOn => $composableBuilder(
    column: $table.nextDebitOn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AutopaysTableOrderingComposer
    extends Composer<_$ClutchDb, $AutopaysTable> {
  $$AutopaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payee => $composableBuilder(
    column: $table.payee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get methodId => $composableBuilder(
    column: $table.methodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxAmountPaise => $composableBuilder(
    column: $table.maxAmountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cadence => $composableBuilder(
    column: $table.cadence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get registeredOn => $composableBuilder(
    column: $table.registeredOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastDebitOn => $composableBuilder(
    column: $table.lastDebitOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDebitOn => $composableBuilder(
    column: $table.nextDebitOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AutopaysTableAnnotationComposer
    extends Composer<_$ClutchDb, $AutopaysTable> {
  $$AutopaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payee =>
      $composableBuilder(column: $table.payee, builder: (column) => column);

  GeneratedColumn<String> get methodId =>
      $composableBuilder(column: $table.methodId, builder: (column) => column);

  GeneratedColumn<int> get maxAmountPaise => $composableBuilder(
    column: $table.maxAmountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cadence =>
      $composableBuilder(column: $table.cadence, builder: (column) => column);

  GeneratedColumn<DateTime> get registeredOn => $composableBuilder(
    column: $table.registeredOn,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastDebitOn => $composableBuilder(
    column: $table.lastDebitOn,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextDebitOn => $composableBuilder(
    column: $table.nextDebitOn,
    builder: (column) => column,
  );
}

class $$AutopaysTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $AutopaysTable,
          AutopayRow,
          $$AutopaysTableFilterComposer,
          $$AutopaysTableOrderingComposer,
          $$AutopaysTableAnnotationComposer,
          $$AutopaysTableCreateCompanionBuilder,
          $$AutopaysTableUpdateCompanionBuilder,
          (AutopayRow, BaseReferences<_$ClutchDb, $AutopaysTable, AutopayRow>),
          AutopayRow,
          PrefetchHooks Function()
        > {
  $$AutopaysTableTableManager(_$ClutchDb db, $AutopaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AutopaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AutopaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AutopaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payee = const Value.absent(),
                Value<String> methodId = const Value.absent(),
                Value<int?> maxAmountPaise = const Value.absent(),
                Value<String?> cadence = const Value.absent(),
                Value<DateTime?> registeredOn = const Value.absent(),
                Value<DateTime?> lastDebitOn = const Value.absent(),
                Value<DateTime?> nextDebitOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AutopaysCompanion(
                id: id,
                payee: payee,
                methodId: methodId,
                maxAmountPaise: maxAmountPaise,
                cadence: cadence,
                registeredOn: registeredOn,
                lastDebitOn: lastDebitOn,
                nextDebitOn: nextDebitOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payee,
                required String methodId,
                Value<int?> maxAmountPaise = const Value.absent(),
                Value<String?> cadence = const Value.absent(),
                Value<DateTime?> registeredOn = const Value.absent(),
                Value<DateTime?> lastDebitOn = const Value.absent(),
                Value<DateTime?> nextDebitOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AutopaysCompanion.insert(
                id: id,
                payee: payee,
                methodId: methodId,
                maxAmountPaise: maxAmountPaise,
                cadence: cadence,
                registeredOn: registeredOn,
                lastDebitOn: lastDebitOn,
                nextDebitOn: nextDebitOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AutopaysTable, AutopayRow>(table),
                  BaseReferences<_$ClutchDb, $AutopaysTable, AutopayRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AutopaysTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $AutopaysTable,
      AutopayRow,
      $$AutopaysTableFilterComposer,
      $$AutopaysTableOrderingComposer,
      $$AutopaysTableAnnotationComposer,
      $$AutopaysTableCreateCompanionBuilder,
      $$AutopaysTableUpdateCompanionBuilder,
      (AutopayRow, BaseReferences<_$ClutchDb, $AutopaysTable, AutopayRow>),
      AutopayRow,
      PrefetchHooks Function()
    >;
typedef $$SpendStartsTableCreateCompanionBuilder =
    SpendStartsCompanion Function({
      required String cardId,
      required String period,
      required DateTime periodStart,
      required int amountPaise,
      required DateTime asOf,
      Value<int> rowid,
    });
typedef $$SpendStartsTableUpdateCompanionBuilder =
    SpendStartsCompanion Function({
      Value<String> cardId,
      Value<String> period,
      Value<DateTime> periodStart,
      Value<int> amountPaise,
      Value<DateTime> asOf,
      Value<int> rowid,
    });

class $$SpendStartsTableFilterComposer
    extends Composer<_$ClutchDb, $SpendStartsTable> {
  $$SpendStartsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpendStartsTableOrderingComposer
    extends Composer<_$ClutchDb, $SpendStartsTable> {
  $$SpendStartsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpendStartsTableAnnotationComposer
    extends Composer<_$ClutchDb, $SpendStartsTable> {
  $$SpendStartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<String> get period =>
      $composableBuilder(column: $table.period, builder: (column) => column);

  GeneratedColumn<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);
}

class $$SpendStartsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $SpendStartsTable,
          SpendStart,
          $$SpendStartsTableFilterComposer,
          $$SpendStartsTableOrderingComposer,
          $$SpendStartsTableAnnotationComposer,
          $$SpendStartsTableCreateCompanionBuilder,
          $$SpendStartsTableUpdateCompanionBuilder,
          (
            SpendStart,
            BaseReferences<_$ClutchDb, $SpendStartsTable, SpendStart>,
          ),
          SpendStart,
          PrefetchHooks Function()
        > {
  $$SpendStartsTableTableManager(_$ClutchDb db, $SpendStartsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpendStartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpendStartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpendStartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<String> period = const Value.absent(),
                Value<DateTime> periodStart = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<DateTime> asOf = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpendStartsCompanion(
                cardId: cardId,
                period: period,
                periodStart: periodStart,
                amountPaise: amountPaise,
                asOf: asOf,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required String period,
                required DateTime periodStart,
                required int amountPaise,
                required DateTime asOf,
                Value<int> rowid = const Value.absent(),
              }) => SpendStartsCompanion.insert(
                cardId: cardId,
                period: period,
                periodStart: periodStart,
                amountPaise: amountPaise,
                asOf: asOf,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpendStartsTable, SpendStart>(table),
                  BaseReferences<_$ClutchDb, $SpendStartsTable, SpendStart>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpendStartsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $SpendStartsTable,
      SpendStart,
      $$SpendStartsTableFilterComposer,
      $$SpendStartsTableOrderingComposer,
      $$SpendStartsTableAnnotationComposer,
      $$SpendStartsTableCreateCompanionBuilder,
      $$SpendStartsTableUpdateCompanionBuilder,
      (SpendStart, BaseReferences<_$ClutchDb, $SpendStartsTable, SpendStart>),
      SpendStart,
      PrefetchHooks Function()
    >;
typedef $$PaymentQuestionsTableCreateCompanionBuilder =
    PaymentQuestionsCompanion Function({
      required String id,
      required String kind,
      required String paymentId,
      Value<String?> data,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PaymentQuestionsTableUpdateCompanionBuilder =
    PaymentQuestionsCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String> paymentId,
      Value<String?> data,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PaymentQuestionsTableFilterComposer
    extends Composer<_$ClutchDb, $PaymentQuestionsTable> {
  $$PaymentQuestionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentId => $composableBuilder(
    column: $table.paymentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PaymentQuestionsTableOrderingComposer
    extends Composer<_$ClutchDb, $PaymentQuestionsTable> {
  $$PaymentQuestionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentId => $composableBuilder(
    column: $table.paymentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PaymentQuestionsTableAnnotationComposer
    extends Composer<_$ClutchDb, $PaymentQuestionsTable> {
  $$PaymentQuestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get paymentId =>
      $composableBuilder(column: $table.paymentId, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PaymentQuestionsTableTableManager
    extends
        RootTableManager<
          _$ClutchDb,
          $PaymentQuestionsTable,
          PaymentQuestionRow,
          $$PaymentQuestionsTableFilterComposer,
          $$PaymentQuestionsTableOrderingComposer,
          $$PaymentQuestionsTableAnnotationComposer,
          $$PaymentQuestionsTableCreateCompanionBuilder,
          $$PaymentQuestionsTableUpdateCompanionBuilder,
          (
            PaymentQuestionRow,
            BaseReferences<
              _$ClutchDb,
              $PaymentQuestionsTable,
              PaymentQuestionRow
            >,
          ),
          PaymentQuestionRow,
          PrefetchHooks Function()
        > {
  $$PaymentQuestionsTableTableManager(
    _$ClutchDb db,
    $PaymentQuestionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentQuestionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentQuestionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentQuestionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> paymentId = const Value.absent(),
                Value<String?> data = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentQuestionsCompanion(
                id: id,
                kind: kind,
                paymentId: paymentId,
                data: data,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String paymentId,
                Value<String?> data = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PaymentQuestionsCompanion.insert(
                id: id,
                kind: kind,
                paymentId: paymentId,
                data: data,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentQuestionsTable, PaymentQuestionRow>(
                    table,
                  ),
                  BaseReferences<
                    _$ClutchDb,
                    $PaymentQuestionsTable,
                    PaymentQuestionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PaymentQuestionsTableProcessedTableManager =
    ProcessedTableManager<
      _$ClutchDb,
      $PaymentQuestionsTable,
      PaymentQuestionRow,
      $$PaymentQuestionsTableFilterComposer,
      $$PaymentQuestionsTableOrderingComposer,
      $$PaymentQuestionsTableAnnotationComposer,
      $$PaymentQuestionsTableCreateCompanionBuilder,
      $$PaymentQuestionsTableUpdateCompanionBuilder,
      (
        PaymentQuestionRow,
        BaseReferences<_$ClutchDb, $PaymentQuestionsTable, PaymentQuestionRow>,
      ),
      PaymentQuestionRow,
      PrefetchHooks Function()
    >;

class $ClutchDbManager {
  final _$ClutchDb _db;
  $ClutchDbManager(this._db);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db, _db.cards);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$PaymentsTableTableManager get payments =>
      $$PaymentsTableTableManager(_db, _db.payments);
  $$SuggestionsTableTableManager get suggestions =>
      $$SuggestionsTableTableManager(_db, _db.suggestions);
  $$MerchantOverridesTableTableManager get merchantOverrides =>
      $$MerchantOverridesTableTableManager(_db, _db.merchantOverrides);
  $$CatalogueCacheTableTableManager get catalogueCache =>
      $$CatalogueCacheTableTableManager(_db, _db.catalogueCache);
  $$SeenAlertsTableTableManager get seenAlerts =>
      $$SeenAlertsTableTableManager(_db, _db.seenAlerts);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$StatementsTableTableManager get statements =>
      $$StatementsTableTableManager(_db, _db.statements);
  $$BenefitUsesTableTableManager get benefitUses =>
      $$BenefitUsesTableTableManager(_db, _db.benefitUses);
  $$SmsSeenTableTableManager get smsSeen =>
      $$SmsSeenTableTableManager(_db, _db.smsSeen);
  $$UnparsedSmsTableTableManager get unparsedSms =>
      $$UnparsedSmsTableTableManager(_db, _db.unparsedSms);
  $$PendingPaymentsTableTableManager get pendingPayments =>
      $$PendingPaymentsTableTableManager(_db, _db.pendingPayments);
  $$AutopaysTableTableManager get autopays =>
      $$AutopaysTableTableManager(_db, _db.autopays);
  $$SpendStartsTableTableManager get spendStarts =>
      $$SpendStartsTableTableManager(_db, _db.spendStarts);
  $$PaymentQuestionsTableTableManager get paymentQuestions =>
      $$PaymentQuestionsTableTableManager(_db, _db.paymentQuestions);
}
