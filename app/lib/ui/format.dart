// Plain-language formatting for dates and freshness. Money formatting lives in
// the contract (formatRupees); never format rupees here.

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "12 Dec".
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// "Checked just now", "Checked 2h ago", "Checked 3 days ago".
String checkedAgo(DateTime checkedAt, DateTime now) =>
    'Checked ${_ago(checkedAt, now)}';

String _ago(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays == 1) return 'yesterday';
  return '${d.inDays} days ago';
}

/// Data older than a day is shown as a warning, not hidden.
bool isStale(DateTime checkedAt, DateTime now) =>
    now.difference(checkedAt) > const Duration(hours: 24);

/// Whole days from [now] until [date], never negative.
int daysUntil(DateTime date, DateTime now) {
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(date.year, date.month, date.day);
  final days = b.difference(a).inDays;
  return days < 0 ? 0 : days;
}

/// "1 day", "18 days".
String dayCount(int days) => days == 1 ? '1 day' : '$days days';

/// The host and path of a source link, for display: "hdfcbank.com/offers".
String sourceLabel(Uri uri) {
  final host = uri.host.startsWith('www.') ? uri.host.substring(4) : uri.host;
  final path = uri.path == '/' ? '' : uri.path;
  return '$host$path';
}
