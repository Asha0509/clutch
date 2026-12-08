import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Screens a notification may open. Another app can fake a tap on one, so
/// anything else (or with a query) goes Home.
String notificationRoute(String link) =>
    RegExp(
      r'^/(?:(?:cards|bank-change)/[\w:.\-]+(?:/renewal)?|pay|insights|spends|transactions|settings|alerts)?$',
    ).hasMatch(link)
    ? link
    : '/';

/// Local notifications for alerts. Tapping one opens its deep link.
class AlertNotifier {
  AlertNotifier([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'alerts',
      'Card alerts',
      channelDescription:
          'Bills due, renewal fees, milestones and bank changes',
      importance: Importance.defaultImportance,
      visibility: NotificationVisibility.private, // no ₹ on the lock screen
    ),
  );

  /// [onTap] gets the alert's go_router location.
  Future<void> init({void Function(String deepLink)? onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) {
        final link = r.payload;
        if (link != null && onTap != null) onTap(notificationRoute(link));
      },
    );
  }

  /// Android 13+ asks the user once.
  Future<void> requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// The deep link of the notification that launched the app, if any.
  Future<String?> launchLink() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    final link = d?.didNotificationLaunchApp ?? false
        ? d!.notificationResponse?.payload
        : null;
    return link == null ? null : notificationRoute(link);
  }

  Future<void> clear() => _plugin.cancelAll();

  /// A note that isn't an alert (weekly summary, backup reminder). One
  /// [id] per kind, so a newer one replaces the last.
  Future<void> showNote(int id, ({String title, String body, String link}) n) =>
      _plugin.show(
        id: id,
        title: n.title,
        body: n.body,
        notificationDetails: _details,
        payload: n.link,
      );

  Future<void> show(ClutchAlert a) => _plugin.show(
    id: a.id.hashCode & 0x7fffffff,
    title: a.title,
    body: a.body,
    notificationDetails: _details,
    payload: a.deepLink,
  );

  static const _payments = NotificationDetails(
    android: AndroidNotificationDetails(
      'payments',
      'Payments',
      channelDescription: 'Payment confirmations from your bank SMS',
      importance: Importance.high,
      visibility: NotificationVisibility.private, // no ₹ on the lock screen
    ),
  );

  /// "Paid with HDFC Millennia · +₹125 saved".
  Future<void> showConfirmation(PaymentConfirmation c) => _plugin.show(
    id: c.transactionId.hashCode & 0x7fffffff,
    title: c.savedPaise > 0
        ? 'Paid with ${c.methodLabel} · +${formatRupees(c.savedPaise)} saved'
        : 'Paid with ${c.methodLabel}',
    body: '${formatRupees(c.amountPaise)} at ${c.merchant}',
    notificationDetails: _payments,
    payload: '/transactions',
  );

  /// No bank SMS 10 minutes after Pay.
  Future<void> showDidYouPay(PendingPayment p) => _plugin.show(
    id: p.id.hashCode & 0x7fffffff,
    title: 'Did you pay ${p.purchase.merchant.name}?',
    body:
        '${formatRupees(p.purchase.amountPaise)}: no bank SMS yet. Tap to confirm.',
    notificationDetails: _payments,
    payload: '/',
  );
}
