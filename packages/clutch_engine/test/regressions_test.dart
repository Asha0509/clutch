import 'package:clutch_engine/clutch_engine.dart';
import 'package:test/test.dart';

final _src = SourceRef(
  url: Uri.parse('https://example.test/card'),
  verifiedAt: DateTime(2026, 12, 1),
);

void main() {
  test('MilestoneStatus progress and completion work for count milestones', () {
    final inProgress = MilestoneStatus(
      cardId: 'c1',
      cardLabel: 'Amex MRCC',
      rewardLabel: '1,000 bonus points',
      spentPaise: 0,
      thresholdPaise: 0,
      endsOn: DateTime(2026, 12, 31),
      onTrack: true,
      paymentsDone: 2,
      paymentsNeeded: 4,
      minPaymentPaise: rupees(1500),
    );
    expect(inProgress.isCount, isTrue);
    expect(inProgress.remainingCount, 2);
    expect(inProgress.isComplete, isFalse);
    expect(inProgress.progress, 0.5);

    final done = MilestoneStatus(
      cardId: 'c1',
      cardLabel: 'Amex MRCC',
      rewardLabel: '1,000 bonus points',
      spentPaise: 0,
      thresholdPaise: 0,
      endsOn: DateTime(2026, 12, 31),
      onTrack: true,
      paymentsDone: 4,
      paymentsNeeded: 4,
      minPaymentPaise: rupees(1500),
    );
    expect(done.remainingCount, 0);
    expect(done.isComplete, isTrue);
    expect(done.progress, 1.0);
  });

  test('refunds net off milestone spend and reward cap usage', () {
    const card = UserCard(
      id: 'c1',
      catalogueCardId: 'cb',
      bank: 'Testbank',
      name: 'Cashback',
      last4: '1111',
      network: CardNetwork.visa,
      billingDay: 1,
      dueDay: 20,
      anniversaryMonth: 1,
    );
    final rules = CatalogueCard(
      id: 'cb',
      bank: 'Testbank',
      name: 'Cashback',
      networks: const [CardNetwork.visa],
      earn: const [
        EarnRule(
          match: EarnMatch(isDefault: true),
          label: '5% back',
          rateBp: 500,
          capId: 'mcap',
        ),
      ],
      caps: const [
        RewardCap(
          id: 'mcap',
          period: CapPeriod.calendarMonth,
          limitPaise: 100000, // ₹1,000 cap
          noRewardsOverCap: true,
        ),
      ],
      milestones: const [
        Milestone(
          id: 'ms1',
          spendPaise: 5000000, // ₹50,000
          period: MilestonePeriod.calendarMonth,
          label: '₹500 voucher',
          valuePaise: 50000,
        ),
      ],
      source: _src,
    );
    final cat = Catalogue(
      version: '2026.12.01-1',
      generatedAt: DateTime(2026, 12, 1),
      cards: [rules],
    );
    final now = DateTime(2026, 12, 15);
    final purchase = Purchase(
      amountPaise: rupees(20000),
      merchant: const Merchant(
        name: 'Store',
        category: SpendCategory.electronics,
        mcc: '5732',
      ),
      channel: PayChannel.online,
      at: DateTime(2026, 12, 5),
    );
    final state = TrackerState(
      payments: [
        ConfirmedPayment(id: 'p1', purchase: purchase, methodId: 'c1'),
        ConfirmedPayment(
          id: 'r1',
          purchase: Purchase(
            amountPaise: rupees(20000),
            merchant: purchase.merchant,
            channel: PayChannel.online,
            at: DateTime(2026, 12, 6),
          ),
          methodId: 'c1',
          direction: TxnDirection.refund,
        ),
      ],
    );

    final ms = milestoneStatuses(card, state, cat, now).single;
    expect(ms.spentPaise, 0);

    final caps = capStatuses(card, state, cat, now).single;
    expect(caps.usedPaise, 0);
  });

  test('fuel waiver cycle cap only counts matching fuel merchants', () {
    const card = UserCard(
      id: 'c1',
      catalogueCardId: 'bpcl',
      bank: 'SBI',
      name: 'BPCL',
      last4: '2222',
      network: CardNetwork.visa,
      billingDay: 1,
      dueDay: 20,
      anniversaryMonth: 1,
    );
    final rules = CatalogueCard(
      id: 'bpcl',
      bank: 'SBI',
      name: 'BPCL',
      networks: const [CardNetwork.visa],
      earn: const [
        EarnRule(
          match: EarnMatch(isDefault: true),
          label: '1% back',
          rateBp: 100,
        ),
      ],
      fuelWaiver: const FuelWaiver(
        rateBp: 100,
        maxPerCyclePaise: 10000, // ₹100/cycle
        merchants: ['bpcl'],
      ),
      source: _src,
    );
    final cat = Catalogue(
      version: '2026.12.01-1',
      generatedAt: DateTime(2026, 12, 1),
      merchants: const [
        MerchantEntry(
          id: 'bpcl',
          names: ['BPCL'],
          category: SpendCategory.fuel,
          mcc: '5541',
        ),
        MerchantEntry(
          id: 'hpcl',
          names: ['HPCL'],
          category: SpendCategory.fuel,
          mcc: '5541',
        ),
      ],
      cards: [rules],
    );
    final now = DateTime(2026, 12, 15);
    // Prior ₹10,000 spend at HPCL should NOT eat the BPCL-only fuel waiver cap.
    final state = TrackerState(
      payments: [
        ConfirmedPayment(
          id: 'p1',
          methodId: 'c1',
          purchase: Purchase(
            amountPaise: rupees(10000),
            merchant: const Merchant(
              name: 'HPCL',
              category: SpendCategory.fuel,
              mcc: '5541',
            ),
            channel: PayChannel.cardTap,
            at: DateTime(2026, 12, 5),
          ),
        ),
      ],
    );
    final t = score(
      Method.card(card, rules),
      Purchase(
        amountPaise: rupees(2000),
        merchant: const Merchant(
          name: 'BPCL',
          category: SpendCategory.fuel,
          mcc: '5541',
        ),
        channel: PayChannel.cardTap,
        at: now,
      ),
      Wallet(cards: [card]),
      state,
      cat,
      now,
    );
    expect(t.fuelWaiver, rupees(20));
  });

  test('applyChange preserves card, rule, cap and milestone metadata', () {
    final original = CatalogueCard(
      id: 'c1',
      bank: 'Testbank',
      name: 'Prime',
      networks: const [CardNetwork.visa],
      roundsRewardsDownToRupee: true,
      minCycleSpendPaise: rupees(5000),
      conditions: const [CardCondition(id: 'prime', label: 'Prime member')],
      earn: const [
        EarnRule(
          match: EarnMatch(requires: 'prime', isDefault: true),
          label: '5% back',
          rateBp: 500,
          capId: 'cap1',
          minTxnPaise: 10000,
          ignoresExclusions: true,
          maxRewardPaise: 50000,
        ),
      ],
      caps: const [
        RewardCap(
          id: 'cap1',
          period: CapPeriod.calendarMonth,
          limitSpendPaise: 1000000,
          noRewardsOverCap: true,
        ),
      ],
      milestones: const [
        Milestone(
          id: 'ms1',
          spendPaise: 0,
          period: MilestonePeriod.calendarMonth,
          label: '4x1500',
          valuePaise: 50000,
          paymentsNeeded: 4,
          minPaymentPaise: 150000,
        ),
      ],
      source: _src,
    );

    final patched = applyChange(
      original,
      CatalogueChange(
        id: 'chg1',
        cardId: 'c1',
        field: 'earn[0].rate_pct',
        from: 5,
        to: 3,
        effective: DateTime(2027, 1, 1),
        summary: 'Rate reduced to 3%',
        source: _src,
      ),
    );
    expect(patched, isNotNull);
    expect(patched!.roundsRewardsDownToRupee, isTrue);
    expect(patched.minCycleSpendPaise, rupees(5000));
    expect(patched.conditions.single.id, 'prime');
    expect(patched.earn.single.rateBp, 300);
    expect(patched.earn.single.minTxnPaise, 10000);
    expect(patched.earn.single.ignoresExclusions, isTrue);
    expect(patched.earn.single.maxRewardPaise, 50000);
    expect(patched.caps.single.limitSpendPaise, 1000000);
    expect(patched.caps.single.noRewardsOverCap, isTrue);
    expect(patched.milestones.single.paymentsNeeded, 4);
    expect(patched.milestones.single.minPaymentPaise, 150000);
  });
}
