import 'package:clutch_contract/clutch_contract.dart';

/// A half-open range of whole days: [start, end).
class DateRange {
  const DateRange(this.start, this.end);
  final DateTime start;
  final DateTime end;

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);
  int get days => daysBetween(start, end);

  /// Last day inside the range.
  DateTime get lastDay => DateTime(end.year, end.month, end.day - 1);

  @override
  String toString() => '[$start, $end)';
}

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

int daysBetween(DateTime a, DateTime b) =>
    (dateOnly(b).difference(dateOnly(a)).inHours / 24).round();

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// The statement date (billing day, clamped to the month's length) in a month.
DateTime statementDate(int year, int month, int billingDay) {
  final d = DateTime(year, month); // normalises month overflow
  return DateTime(
    d.year,
    d.month,
    billingDay.clamp(1, _daysInMonth(d.year, d.month)),
  );
}

/// The statement cycle that holds [t]: from the day after the previous
/// statement date up to and including the next statement date.
DateRange statementCycle(DateTime t, int billingDay) {
  final day = dateOnly(t);
  var close = statementDate(day.year, day.month, billingDay);
  if (day.isAfter(close)) {
    close = statementDate(day.year, day.month + 1, billingDay);
  }
  final prevClose = statementDate(close.year, close.month - 1, billingDay);
  return DateRange(
    DateTime(prevClose.year, prevClose.month, prevClose.day + 1),
    DateTime(close.year, close.month, close.day + 1),
  );
}

DateRange calendarMonth(DateTime t) =>
    DateRange(DateTime(t.year, t.month), DateTime(t.year, t.month + 1));

DateRange calendarQuarter(DateTime t) {
  final q = (t.month - 1) ~/ 3 * 3 + 1;
  return DateRange(DateTime(t.year, q), DateTime(t.year, q + 3));
}

DateRange calendarYear(DateTime t) =>
    DateRange(DateTime(t.year), DateTime(t.year + 1));

/// The card's fee year: from the 1st of the anniversary month.
DateRange feeYear(DateTime t, int anniversaryMonth) {
  var start = DateTime(t.year, anniversaryMonth);
  if (t.isBefore(start)) start = DateTime(t.year - 1, anniversaryMonth);
  return DateRange(start, DateTime(start.year + 1, anniversaryMonth));
}

DateRange capRange(CapPeriod p, DateTime t, UserCard card) => switch (p) {
  CapPeriod.statementCycle => statementCycle(t, card.billingDay),
  CapPeriod.calendarMonth => calendarMonth(t),
  CapPeriod.quarter => calendarQuarter(t),
  CapPeriod.year => calendarYear(t),
  // Each payment is its own period: nothing earlier counts.
  CapPeriod.perTransaction => DateRange(t, t),
};

DateRange milestoneRange(MilestonePeriod p, DateTime t, UserCard card) =>
    switch (p) {
      MilestonePeriod.statementCycle => statementCycle(t, card.billingDay),
      MilestonePeriod.calendarMonth => calendarMonth(t),
      MilestonePeriod.quarter => calendarQuarter(t),
      MilestonePeriod.year => calendarYear(t),
      MilestonePeriod.feeYear => feeYear(t, card.anniversaryMonth),
    };

/// The bill a purchase on [t] lands in is due on the first [dueDay] after its
/// statement date.
DateTime dueDateFor(DateTime t, UserCard card) {
  final close = statementCycle(t, card.billingDay).lastDay;
  var due = statementDate(close.year, close.month, card.dueDay);
  if (!due.isAfter(close)) {
    due = statementDate(close.year, close.month + 1, card.dueDay);
  }
  return due;
}

/// Days from [t] until the bill that includes it is due.
int daysToPay(DateTime t, UserCard card) => daysBetween(t, dueDateFor(t, card));
