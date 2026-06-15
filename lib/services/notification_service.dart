import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
  }

  static Future<void> showNotification({
    required String title,
    required String body,
    int id = 0,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'pokedex_channel',
      'Pokedex Notifications',
      channelDescription: 'Notifications for Pokedex App',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(id, title, body, details);
  }

  static Future<void> showCollectionNotification(String pokemonName) async {
    await showNotification(
      title: '🎉 Pokémon Ditambahkan!',
      body: '$pokemonName berhasil ditambahkan ke koleksimu!',
      id: DateTime.now().millisecond,
    );
  }

  /// Schedule a notification at a specific time
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    // Calculate delay from now
    final now = DateTime.now();
    final delay = scheduledTime.difference(now);

    if (delay.isNegative) return; // Don't schedule past notifications

    const androidDetails = AndroidNotificationDetails(
      'pokedex_events_channel',
      'Event Reminders',
      channelDescription: 'Reminders for Pokémon TCG events and tournaments',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      styleInformation: BigTextStyleInformation(''),
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    // Use Future.delayed as a simple scheduling mechanism
    // This works while the app is running
    Future.delayed(delay, () async {
      try {
        await _plugin.show(id, title, body, details);
      } catch (_) {}
    });

    // Also show immediate confirmation
    await showNotification(
      title: '⏰ Pengingat Diset!',
      body: 'Kamu akan diingatkan untuk: $title',
      id: id + 10000,
    );
  }

  /// Cancel a scheduled notification
  static Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
  }

  /// Show event reminder notification
  static Future<void> showEventReminder({
    required String eventTitle,
    required String eventTime,
  }) async {
    await showNotification(
      title: '🏆 Event Segera Dimulai!',
      body: '$eventTitle dimulai pada $eventTime',
      id: DateTime.now().millisecondsSinceEpoch % 100000,
    );
  }
}
