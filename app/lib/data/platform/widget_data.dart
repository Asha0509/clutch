import 'dart:convert';

import 'package:clutch_engine/clutch_engine.dart';
import 'package:home_widget/home_widget.dart';

/// Keys the native widget layouts read (see the `ui` issue for the contract).
abstract final class WidgetKeys {
  /// JSON list: [{"category": "grocery", "card": "Axis ACE", "bank": "Axis", "rate": "5%"}]
  static const picks = 'picks';
  static const savedThisMonth = 'saved_this_month'; // "₹1,240"
  static const milestoneLabel =
      'milestone_label'; // "₹4,200 to ₹1,000 voucher · 12 days"
  static const milestoneProgress = 'milestone_progress'; // int 0–100
  static const nextDue = 'next_due'; // "Axis ACE · ₹12,480"
  static const topAlert = 'top_alert';
  static const updatedAt = 'updated_at'; // ISO-8601
}

/// Android AppWidgetProvider classes to refresh.
const widgetProviders = [
  'in.clutchapp.clutch.TodayWidgetProvider',
  'in.clutchapp.clutch.MilestoneWidgetProvider',
  'in.clutchapp.clutch.DashboardWidgetProvider',
];

/// What the widgets get to show, by [WidgetKeys].
Map<String, Object?> widgetData(WidgetSnapshot s, DateTime now) {
  final m = s.nextMilestone;
  final data = <String, Object?>{
    WidgetKeys.picks: jsonEncode([
      for (final p in s.picks)
        {
          'category': p.category.name,
          'card': p.cardLabel,
          'bank': p.bank,
          'rate': p.rateLabel,
        },
    ]),
    WidgetKeys.savedThisMonth: formatRupees(s.savedThisMonthPaise),
    WidgetKeys.milestoneLabel: m == null
        ? null
        : m.isCount
        ? '${m.remainingCount} more '
              '${m.minPaymentPaise != null ? '${formatRupees(m.minPaymentPaise!)}+ ' : ''}'
              '${m.remainingCount == 1 ? 'payment' : 'payments'} for ${m.rewardLabel} · '
              '${daysBetween(now, m.endsOn) + 1} days'
        : '${formatRupees(m.remainingPaise)} to ${m.rewardLabel} · '
              '${daysBetween(now, m.endsOn) + 1} days',
    WidgetKeys.milestoneProgress: m == null ? null : (m.progress * 100).round(),
    WidgetKeys.nextDue: s.nextDueLabel == null
        ? null
        : s.nextDuePaise == null
        ? s.nextDueLabel
        : '${s.nextDueLabel} · ${formatRupees(s.nextDuePaise!)}',
    WidgetKeys.topAlert: s.topAlertTitle,
    WidgetKeys.updatedAt: s.updatedAt.toIso8601String(),
  };
  if (!s.hideAmounts) return data;
  return data.map(
    (k, v) => MapEntry(
      k,
      v is String ? v.replaceAll(RegExp(r'₹\s?[\d,.]*\d'), '₹•••') : v,
    ),
  );
}

/// Writes the snapshot for the home-screen widgets and asks them to redraw.
Future<void> writeWidget(WidgetSnapshot s, DateTime now) async {
  final data = widgetData(s, now);
  for (final e in data.entries) {
    await HomeWidget.saveWidgetData<Object>(e.key, e.value);
  }
  for (final name in widgetProviders) {
    try {
      await HomeWidget.updateWidget(qualifiedAndroidName: name);
    } on Object {
      // Layout not added yet, or no widget placed: nothing to redraw.
    }
  }
}

/// Where a widget tap should land: clutch://scan, clutch://pay, clutch://home.
String? widgetRoute(Uri? uri) => switch (uri?.host) {
  'scan' => '/scan',
  'pay' => '/pay',
  'home' => '/',
  _ => null,
};
