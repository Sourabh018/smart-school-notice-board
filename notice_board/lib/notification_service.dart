import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Request permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Initialize local notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);

    // Get FCM token and save to Firestore
    String? token = await _messaging.getToken();
    if (token != null) {
      await _saveToken(token);
    }

    // Listen for token refresh
    _messaging.onTokenRefresh.listen(_saveToken);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        _showLocalNotification(
          message.notification!.title ?? 'New Notice',
          message.notification!.body ?? '',
        );
      }
    });
  }

  static Future<void> _saveToken(String token) async {
    // Token saved - can be used for targeted notifications
    print('FCM Token: $token');
  }

  static Future<void> saveTokenToUser(String uid) async {
    final token = await _messaging.getToken();
    if (token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'fcmToken': token});
    }
  }

  static Future<void> subscribeToTopic(String topic) async {
    final safeTopic = topic.replaceAll(' ', '_');
    await _messaging.subscribeToTopic(safeTopic);
    print('Subscribed to topic: $safeTopic');
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    final safeTopic = topic.replaceAll(' ', '_');
    await _messaging.unsubscribeFromTopic(safeTopic);
    print('Unsubscribed from topic: $safeTopic');
  }


  static Future<void> _showLocalNotification(
      String title, String body) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'notice_board_channel',
      'Notice Board',
      channelDescription: 'Notifications for new notices and alerts',
      importance: Importance.high,
      priority: Priority.high,
    );
    const NotificationDetails details =
        NotificationDetails(android: androidDetails);
    await _localNotifications.show(0, title, body, details);
  }

  static Future<void> showInstantNotification(
      String title, String body) async {
    await _showLocalNotification(title, body);
  }
  static Future<void> checkNewNoticesAndNotify(String studentClass) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheck = prefs.getString('lastNoticeCheck') ?? '';
      
      final query = FirebaseFirestore.instance
          .collection('notices')
          .orderBy('createdAt', descending: true)
          .limit(1);

      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) return;

      final latest = snapshot.docs.first;
      final latestId = latest.id;
      final data = latest.data();

      if (lastCheck == latestId) return;

      // Check if notice is for this student's class
      final targetClasses = List<String>.from(data['targetClasses'] ?? []);
      final isForClass = targetClasses.isEmpty ||
          targetClasses.contains(studentClass) ||
          targetClasses.contains('All Classes');

      if (isForClass) {
        await showInstantNotification(
          'New Notice: ${data['title'] ?? ''}',
          data['content'] ?? '',
        );
      }

      await prefs.setString('lastNoticeCheck', latestId);
    } catch (e) {
      // ignore
    }
  }
  static void listenForNewNotices(String studentClass, String currentUserId) {
    FirebaseFirestore.instance
        .collection('notices')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) async {
      if (snapshot.docs.isEmpty) return;
      if (snapshot.docChanges.isEmpty) return;

      // Only trigger on newly added documents
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data() as Map<String, dynamic>;
          final targetClasses =
              List<String>.from(data['targetClasses'] ?? []);
          final isForClass = targetClasses.isEmpty ||
              targetClasses.contains(studentClass) ||
              targetClasses.contains('All Classes');

          if (isForClass) {
            await showInstantNotification(
              'New Notice: ${data['title'] ?? ''}',
              data['content'] ?? '',
            );
          }
        }
      }
    });
  }
}

// Background message handler - must be top level function
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Background message: ${message.messageId}');
}