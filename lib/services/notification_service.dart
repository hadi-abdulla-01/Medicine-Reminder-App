import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../models/medicine_model.dart';
import 'dart:io' show Platform;
import 'dart:typed_data';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  /// Initialize the notification service
  static Future<void> init() async {
    if (_initialized) return;

    try {
      print('🔧 Initializing notification service...');
      
      // Initialize timezone database
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      print('✓ Timezone initialized');

      // Android initialization settings
      const androidSettings = AndroidInitializationSettings('@drawable/launch_background');

      // iOS initialization settings
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create ALARM notification channel for Android
      if (Platform.isAndroid) {
        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          'medicine_alarm_channel',
          'Medicine Alarms',
          description: 'Alarm notifications for medicine reminders',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
          enableLights: true,
        );

        await _notifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
        print('✓ Alarm notification channel created');
      }

      _initialized = true;
      print('✓ Notification service initialized successfully');
    } catch (e, stackTrace) {
      print('❌ Error initializing notification service: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
  }

  /// Request notification permissions
  static Future<bool> requestPermissions() async {
    try {
      print('📱 Requesting notification permissions...');
      
      // Request notification permission
      if (Platform.isAndroid) {
        final notificationStatus = await Permission.notification.request();
        print('Notification permission: ${notificationStatus.isGranted}');
        
        // Request exact alarm permission for Android 12+
        if (await Permission.scheduleExactAlarm.isDenied) {
          final alarmStatus = await Permission.scheduleExactAlarm.request();
          print('Exact alarm permission: ${alarmStatus.isGranted}');
        }
        
        return notificationStatus.isGranted;
      }
      
      return true;
    } catch (e) {
      print('❌ Error requesting permissions: $e');
      return false;
    }
  }

  /// Request battery optimization exemption (CRITICAL for background alarms)
  static Future<void> requestBatteryOptimizationExemption() async {
    try {
      if (Platform.isAndroid) {
        print('🔋 Checking battery optimization...');
        
        // Check if battery optimization is ignored
        final status = await Permission.ignoreBatteryOptimizations.status;
        
        if (status.isDenied) {
          print('⚠️ Battery optimization is enabled - requesting exemption...');
          final result = await Permission.ignoreBatteryOptimizations.request();
          
          if (result.isGranted) {
            print('✓ Battery optimization exemption granted!');
          } else {
            print('⚠️ Battery optimization exemption denied - alarms may not work when app is closed');
            print('💡 Please manually disable: Settings → Apps → Medicine Reminder → Battery → Unrestricted');
          }
        } else {
          print('✓ Battery optimization already disabled');
        }
      }
    } catch (e) {
      print('❌ Error requesting battery optimization exemption: $e');
    }
  }

  /// Schedule a daily notification for a medicine
  static Future<int> scheduleMedicineReminder(Medicine medicine) async {
    try {
      // Generate unique notification ID
      final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
      print('🔔 Scheduling notification ID: $notificationId for ${medicine.name}');

      // Create ALARM notification details with alarm clock ringtone
      final androidDetails = AndroidNotificationDetails(
        'medicine_alarm_channel',
        'Medicine Alarms',
        channelDescription: 'Alarm notifications for medicine reminders',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 1000, 1000]),
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        autoCancel: false,
        ongoing: true,
        showWhen: true,
        usesChronometer: false,
        timeoutAfter: 60000, // 60 seconds
        ticker: '⏰ Time to take medicine!',
        styleInformation: BigTextStyleInformation(
          '${medicine.name} – ${medicine.dose}\n\nTap to dismiss this alarm.',
          contentTitle: '⏰ MEDICINE ALARM',
          summaryText: 'Tap to stop alarm',
        ),
        actions: <AndroidNotificationAction>[
          const AndroidNotificationAction(
            'dismiss',
            'DISMISS',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          const AndroidNotificationAction(
            'snooze',
            'SNOOZE 5 MIN',
            showsUserInterface: false,
            cancelNotification: false,
          ),
        ],
        // Make it ring continuously like an alarm
        additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Schedule the notification
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        medicine.hour,
        medicine.minute,
      );

      // If the scheduled time has passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
        print('⏰ Scheduled time has passed, scheduling for tomorrow: $scheduledDate');
      } else {
        print('⏰ Scheduling for today: $scheduledDate');
      }

      await _notifications.zonedSchedule(
        notificationId,
        'Time to take medicine',
        '${medicine.name} – ${medicine.dose}',
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
      );

      print('✓ Notification scheduled successfully for ${scheduledDate.toString()}');
      
      // Verify the notification was scheduled
      final pendingNotifications = await _notifications.pendingNotificationRequests();
      print('📋 Total pending notifications: ${pendingNotifications.length}');
      
      return notificationId;
    } catch (e, stackTrace) {
      print('❌ Error scheduling notification: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Cancel a scheduled notification
  static Future<void> cancelNotification(int notificationId) async {
    try {
      await _notifications.cancel(notificationId);
      print('✓ Cancelled notification: $notificationId');
    } catch (e) {
      print('❌ Error cancelling notification: $e');
    }
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
      print('✓ Cancelled all notifications');
    } catch (e) {
      print('❌ Error cancelling all notifications: $e');
    }
  }

  /// Get pending notifications (for debugging)
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      final pending = await _notifications.pendingNotificationRequests();
      print('📋 Pending notifications: ${pending.length}');
      for (var notification in pending) {
        print('  - ID: ${notification.id}, Title: ${notification.title}, Body: ${notification.body}');
      }
      return pending;
    } catch (e) {
      print('❌ Error getting pending notifications: $e');
      return [];
    }
  }

  /// Show immediate test notification
  static Future<void> showTestNotification() async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'medicine_alarm_channel',
        'Medicine Alarms',
        channelDescription: 'Alarm notifications for medicine reminders',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
        enableVibration: true,
        fullScreenIntent: true,
        autoCancel: false,
        ongoing: true,
        timeoutAfter: 30000,
        additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT
      );

      final notificationDetails = NotificationDetails(android: androidDetails);

      await _notifications.show(
        999999,
        '⏰ TEST ALARM',
        'If you hear the alarm clock sound ringing, alarms are working! Tap to dismiss.',
        notificationDetails,
      );
      print('✓ Test alarm sent');
    } catch (e) {
      print('❌ Error showing test alarm: $e');
    }
  }
}
