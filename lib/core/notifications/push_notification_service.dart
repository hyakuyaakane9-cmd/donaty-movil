import 'dart:async';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

const _channelId = 'donaty_notifications';

class AppPushNotification {
  final String id;
  final String title;
  final String? body;
  final DateTime receivedAt;
  final Map<String, String> data;
  final bool isRead;

  const AppPushNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.receivedAt,
    required this.data,
    this.isRead = false,
  });

  AppPushNotification markRead() => AppPushNotification(
    id: id,
    title: title,
    body: body,
    receivedAt: receivedAt,
    data: data,
    isRead: true,
  );
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (!kIsWeb) {
    await Firebase.initializeApp();
  }
}

class PushNotificationService {
  static PushNotificationService? _instance;

  final Dio dio;
  Future<void> Function(Map<String, String> data)? _tapHandler;
  Map<String, String>? _pendingTap;
  bool _tokenRefreshRegistered = false;
  bool _initialized = false;
  final List<AppPushNotification> _inbox = [];
  final StreamController<List<AppPushNotification>> _inboxController =
      StreamController<List<AppPushNotification>>.broadcast();

  PushNotificationService(this.dio) {
    _instance = this;
  }

  List<AppPushNotification> get inbox => List.unmodifiable(_inbox);
  Stream<List<AppPushNotification>> get inboxUpdates => _inboxController.stream;
  int get unreadPushCount => _inbox.where((item) => !item.isRead).length;

  @pragma('vm:entry-point')
  static Future<void> onActionReceivedMethod(ReceivedAction action) async {
    _instance?._handleTap(_stringData(action.payload ?? const {}));
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
    await AwesomeNotifications().initialize(null, [
      NotificationChannel(
        channelKey: _channelId,
        channelName: 'Notificaciones de Donaty-EC',
        channelDescription: 'Mensajes y actualizaciones de Donaty-EC',
        importance: NotificationImportance.High,
        playSound: true,
      ),
    ]);
    await AwesomeNotifications().setListeners(
      onActionReceivedMethod: onActionReceivedMethod,
    );
    final initialAction = await AwesomeNotifications()
        .getInitialNotificationAction(removeFromActionEvents: true);
    if (initialAction != null) {
      _handleTap(_stringData(initialAction.payload ?? const {}));
    }

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    await AwesomeNotifications().requestPermissionToSendNotifications();
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('Payload de notificación recibido: ${message.data}');
      recordIncomingMessage(message);
      _showForegroundNotification(message);
    });
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('Payload de notificación recibido: ${message.data}');
      recordIncomingMessage(message);
      _handleTap(_stringData(message.data));
    });
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('Payload de notificación recibido: ${initialMessage.data}');
      recordIncomingMessage(initialMessage);
      _handleTap(_stringData(initialMessage.data));
    }
  }

  void markRead(String notificationId) {
    final index = _inbox.indexWhere((item) => item.id == notificationId);
    if (index < 0 || _inbox[index].isRead) return;
    _inbox[index] = _inbox[index].markRead();
    _publishInbox();
  }

  void setTapHandler(Future<void> Function(Map<String, String> data) handler) {
    _tapHandler = handler;
    final pending = _pendingTap;
    _pendingTap = null;
    if (pending != null) {
      Future<void>.microtask(() => handler(pending));
    }
  }

  void clearTapHandler() => _tapHandler = null;

  Future<void> registerCurrentDevice() async {
    try {
      final token = await _getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }
      if (!_tokenRefreshRegistered) {
        _tokenRefreshRegistered = true;
        FirebaseMessaging.instance.onTokenRefresh.listen((nextToken) async {
          try {
            await _registerToken(nextToken);
          } catch (error) {
            debugPrint('No se pudo actualizar el token FCM: $error');
          }
        });
      }
    } catch (error) {
      debugPrint('No se pudo registrar el dispositivo FCM: $error');
    }
  }

  Future<void> deactivateCurrentDevice() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return;
      await dio.delete('/api/notifications/device', data: {'token': token});
    } on DioException catch (error) {
      debugPrint('No se pudo desactivar el dispositivo FCM: ${error.message}');
    } catch (error) {
      debugPrint('No se pudo desactivar el dispositivo FCM: $error');
    }
  }

  Future<void> _registerToken(String token) async {
    await dio.put(
      '/api/notifications/device',
      data: {'token': token, 'platform': _platform},
    );
  }

  String get _platform {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }

  Future<String?> _getToken() {
    if (!kIsWeb) {
      return FirebaseMessaging.instance.getToken();
    }

    final vapidKey = dotenv.env['FIREBASE_WEB_VAPID_KEY'];
    if (vapidKey == null || vapidKey.trim().isEmpty) {
      throw StateError(
        'FIREBASE_WEB_VAPID_KEY no está configurada en .env. '
        'Obtén la clave pública desde Firebase Console > Project settings > '
        'Cloud Messaging > Web configuration.',
      );
    }
    return FirebaseMessaging.instance.getToken(vapidKey: vapidKey.trim());
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final item = _notificationFromMessage(message);
    if (item == null) return;
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: item.id.hashCode,
        channelKey: _channelId,
        title: item.title,
        body: item.body,
        payload: item.data,
      ),
    );
  }

  void recordIncomingMessage(RemoteMessage message) {
    final item = _notificationFromMessage(message);
    if (item == null) {
      debugPrint(
        'Notificación FCM sin contenido reconocible: ${message.data}',
      );
      return;
    }
    final existingIndex = _inbox.indexWhere(
      (notification) => notification.id == item.id,
    );
    if (existingIndex >= 0) {
      _inbox[existingIndex] = item;
    } else {
      _inbox.insert(0, item);
    }
    if (_inbox.length > 50) _inbox.removeRange(50, _inbox.length);
    _publishInbox();
  }

  void _publishInbox() => _inboxController.add(inbox);

  void _handleTap(Map<String, String> data) {
    if (data.isEmpty) return;
    debugPrint('Payload de notificación abierto: $data');
    final handler = _tapHandler;
    if (handler == null) {
      _pendingTap = data;
      return;
    }
    Future<void>.microtask(() => handler(data));
  }
}

AppPushNotification? _notificationFromMessage(RemoteMessage message) {
  final data = _stringData(message.data);
  final title =
      _notificationText(message.notification?.title) ??
      _firstNotificationText(data, const ['title', 'titulo', 'notificationTitle']) ??
      _notificationTitle(data['type'] ?? data['tipo']);
  final body =
      _notificationText(message.notification?.body) ??
      _firstNotificationText(data, const [
        'body',
        'message',
        'mensaje',
        'description',
        'descripcion',
      ]);
  if (title == null && body == null) return null;

  return AppPushNotification(
    id:
        message.messageId ??
        _firstNotificationText(data, const ['notificationId', 'id']) ??
        '${message.sentTime?.microsecondsSinceEpoch ?? DateTime.now().microsecondsSinceEpoch}',
    title: title ?? 'Notificación de Donaty-EC',
    body: body,
    receivedAt: message.sentTime ?? DateTime.now(),
    data: data,
  );
}

String? _firstNotificationText(
  Map<String, String> data,
  List<String> keys,
) {
  for (final key in keys) {
    final value = _notificationText(data[key]);
    if (value != null) return value;
  }
  return null;
}

String? _notificationTitle(String? type) {
  final normalized = type?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) return null;
  if (normalized.contains('campaign') ||
      normalized.contains('campana') ||
      normalized.contains('campaña')) {
    return 'Actualización de campaña';
  }
  if (normalized.contains('donation') ||
      normalized.contains('donacion') ||
      normalized.contains('donación') ||
      normalized.contains('estado')) {
    return 'Actualización de donación';
  }
  return 'Notificación de Donaty-EC';
}

String? _notificationText(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

Map<String, String> _stringData(Map<String, dynamic> data) =>
    data.map((key, value) => MapEntry(key, value?.toString() ?? ''));
