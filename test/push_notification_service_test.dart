import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';

void main() {
  late PushNotificationService service;

  setUp(() {
    service = PushNotificationService(Dio());
  });

  test('records notification payloads and marks them as read', () {
    service.recordIncomingMessage(
      RemoteMessage(
        messageId: 'message-1',
        data: {
          'type': 'donation_status',
          'donationId': 'donation-1',
          'message': 'Tu donación fue clasificada',
        },
      ),
    );

    expect(service.inbox, hasLength(1));
    expect(service.inbox.single.title, 'Actualización de donación');
    expect(service.inbox.single.body, 'Tu donación fue clasificada');
    expect(service.unreadPushCount, 1);
    expect(service.inbox.single.data['donationId'], 'donation-1');

    service.markRead('message-1');

    expect(service.unreadPushCount, 0);
    expect(service.inbox.single.isRead, isTrue);
  });

  test('records notifications with an FCM title and body', () {
    service.recordIncomingMessage(
      RemoteMessage(
        messageId: 'message-2',
        notification: const RemoteNotification(
          title: 'Campaña asignada',
          body: 'Te asignaron una campaña',
        ),
        data: {'type': 'campaign_assignment'},
      ),
    );

    expect(service.inbox.single.title, 'Campaña asignada');
    expect(service.inbox.single.body, 'Te asignaron una campaña');
    expect(service.inbox.single.data['type'], 'campaign_assignment');
  });
}
