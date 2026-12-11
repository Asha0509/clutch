/// Clutch engine: resolveMerchant, recommend, dueAlerts, priceChanges, tracker queries.
/// Pure functions over (purchase, wallet, tracker state, catalogue, now). No Flutter, no I/O.
library;

export 'package:clutch_contract/clutch_contract.dart';

export 'src/alerts.dart' show dueAlerts, limitAlert, limitAlertPercent;
export 'src/categoriser.dart';
export 'src/changes.dart' show priceChanges, ruleDiffs, applyChange;
export 'src/feed.dart';
export 'src/new_cards.dart' show suggestNewCards;
export 'src/periods.dart';
export 'src/recommend.dart' show recommend;
export 'src/recurring.dart' show detectSubscriptions;
export 'src/share.dart';
export 'src/mail.dart';
export 'src/sms.dart';
export 'src/coach.dart' show coach;
export 'src/spending.dart';
export 'src/renewal.dart';
export 'src/score.dart'
    show
        Method,
        Terms,
        Earned,
        ZeroReason,
        score,
        earn,
        spendIn,
        matchingRule,
        surchargeFee,
        bankKey,
        pointValue,
        merchantIdOf,
        pctLabel;
export 'src/tracker.dart';
export 'src/types.dart';
export 'src/upi.dart';
