import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // ✅ دالة مبسطة للتحقق من أذونات الإشعارات (بدون context)
  Future<bool> checkAndRequestNotificationPermission() async {
    try {
      // جرب نطلب الإذن مباشرة من غير ما تتحقق من النظام
      final status = await Permission.notification.status;

      if (status.isGranted) {
        print('✅ Notification permission already granted');
        return true;
      } else if (status.isDenied) {
        print('🔔 Requesting notification permission...');
        final result = await Permission.notification.request();

        if (result.isGranted) {
          print('✅ Notification permission granted');
          return true;
        } else {
          print('❌ Notification permission denied');
          return false;
        }
      } else if (status.isPermanentlyDenied) {
        print('🚫 Notification permission permanently denied');
        return false;
      }

      return false;
    } catch (e) {
      print('❌ Error checking notification permission: $e');
      // لو حصل error نرجع true علشان ميوقفش التطبيق
      return true;
    }
  }

  Future<void> initialize() async {
    try {
      // ✅ التحقق من الأذونات أولاً
      final hasPermission = await checkAndRequestNotificationPermission();

      if (!hasPermission) {
        print('⚠️ Cannot initialize notifications without permission');
        return;
      }

      // إنشاء notification channel
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'task_channel',
        'Task Reminders',
        description: 'Reminders for your tasks',
        importance: Importance.high,
        playSound: true,
      );

      // إنشاء الـ channel في النظام
      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      // Android settings
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS settings
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      final InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(settings);

      print('✅ Notifications initialized with channel');
    } catch (e) {
      print('❌ Error initializing notifications: $e');
    }
  }

  // 🎯 دالة جدولة الإشعارات باستخدام Timer بدل schedule
  Future<void> scheduleTaskNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    try {
      // ✅ التحقق من الأذونات قبل الجدولة
      final hasPermission = await checkAndRequestNotificationPermission();
      if (!hasPermission) {
        print('❌ Cannot schedule notification without permission');
        return;
      }

      final now = DateTime.now();
      final duration = scheduledTime.difference(now);

      print('🕐 Scheduling notification: $title');
      print('⏰ Scheduled time: $scheduledTime');
      print('⏳ Time difference: ${duration.inSeconds} seconds');

      if (duration.inSeconds > 0) {
        // استخدام Timer مع show
        Future.delayed(duration, () async {
          await _notifications.show(
            id,
            title,
            body,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'task_channel',
                'Task Reminders',
                channelDescription: 'Reminders for your tasks',
                importance: Importance.high,
                priority: Priority.high,
                playSound: true,
                enableVibration: true,
              ),
              iOS: DarwinNotificationDetails(
                sound: 'default',
                presentAlert: true,
                presentBadge: true,
                presentSound: true,
              ),
            ),
          );
          print('✅ Notification shown: $title');
        });

        print(
          '✅ Notification scheduled successfully: $title at $scheduledTime',
        );
      } else {
        print('❌ Cannot schedule notification in the past');

        // إذا الوقت فات، نعمل إشعار بعد دقيقة
        Future.delayed(Duration(minutes: 1), () async {
          await _notifications.show(
            id,
            title,
            body,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'task_channel',
                'Task Reminders',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
          );
        });
        print('🔄 Notification rescheduled for 1 minute from now');
      }
    } catch (e) {
      print('❌ Error scheduling notification: $e');
    }
  }

  // 🧪 دالة لعرض إشعار فوري (للتجربة)
  Future<void> showInstantNotification({
    required String title,
    required String body,
  }) async {
    try {
      // ✅ التحقق من الأذونات قبل العرض
      final hasPermission = await checkAndRequestNotificationPermission();
      if (!hasPermission) {
        print('❌ Cannot show notification without permission');
        return;
      }

      await _notifications.show(
        0,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_channel',
            'Task Reminders',
            channelDescription: 'Reminders for your tasks',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
      print('✅ Instant notification shown: $title');
    } catch (e) {
      print('❌ Error showing instant notification: $e');
    }
  }

  // إلغاء إشعار
  Future<void> cancelNotification(int id) async {
    try {
      await _notifications.cancel(id);
      print('🗑️ Notification $id cancelled');
    } catch (e) {
      print('❌ Error cancelling notification: $e');
    }
  }

  // إلغاء جميع الإشعارات
  Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
      print('🗑️ All notifications cancelled');
    } catch (e) {
      print('❌ Error cancelling all notifications: $e');
    }
  }

  // 🔍 دالة للتحقق من الإذونات والحالة
  Future<void> checkNotificationStatus() async {
    try {
      final bool? enabled = await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();

      print('📱 Notifications enabled: $enabled');

      if (enabled == false) {
        print('⚠️ Notifications are disabled in system settings');
      }
    } catch (e) {
      print('❌ Error checking notification status: $e');
    }
  }
}
