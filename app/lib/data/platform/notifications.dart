import 'package:clutch_engine/clutch_engine.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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
        if (link != null && onTap != null) onTap(link);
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
    return d?.didNotificationLaunchApp ?? false
        ? d!.notificationResponse?.payload
        : null;
  }

  Future<void> showWeeklyReminder() => _plugin.show(
    id: 7,
    title: 'Any other card spends this week?',
    body: 'Add them so your caps and milestones stay right.',
    notificationDetails: _details,
    payload: '/pay',
  );

  Future<void> show(ClutchAlert a) => _plugin.show(
    id: a.id.hashCode & 0x7fffffff,
    title: a.title,
    body: a.body,
    notificationDetails: _details,
    payload: a.deepLink,
  );
}
