import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/notifications/data/notification_remote_data_source.dart';

void main() {
  test('reads notification list and unread count from server routes', () async {
    final paths = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            paths.add('${options.method} ${options.path}');
            final data = switch (options.path) {
              '/api/notifications' => {
                'items': [
                  {
                    'id': 'notice-1',
                    'title': 'Donación actualizada',
                    'message': 'Tu donación fue clasificada',
                    'type': 'donation_status',
                    'createdAt': '2026-11-23T12:00:00Z',
                    'isRead': false,
                    'data': {'donationId': 'donation-1'},
                  },
                ],
              },
              '/api/notifications/unread-count' => {'count': 1},
              _ => <String, Object?>{},
            };
            handler.resolve(Response(requestOptions: options, data: data));
          },
        ),
      );
    final source = NotificationRemoteDataSource(dio);

    final items = await source.getNotifications();
    final count = await source.getUnreadCount();

    expect(paths, [
      'GET /api/notifications',
      'GET /api/notifications/unread-count',
    ]);
    expect(items, hasLength(1));
    expect(items.single.id, 'notice-1');
    expect(items.single.data['donationId'], 'donation-1');
    expect(items.single.isRead, isFalse);
    expect(count, 1);
  });

  test('uses the given notification id for read routes', () async {
    final paths = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            paths.add('${options.method} ${options.path}');
            handler.resolve(Response(requestOptions: options, data: {}));
          },
        ),
      );
    final source = NotificationRemoteDataSource(dio);

    await source.markAsRead('notice-1');
    await source.markAllAsRead();

    expect(paths, [
      'PATCH /api/notifications/notice-1/read',
      'PATCH /api/notifications/read-all',
    ]);
  });

  test('reports unsupported notification and counter response shapes', () {
    expect(
      () => NotificationItem.fromJson(const {'title': 'Aviso'}),
      throwsA(isA<FormatException>()),
    );
  });

  test('renders collector names instead of ids when provided in payload', () {
    final notification = NotificationItem.fromJson({
      'id': 'notice-2',
      'title': 'Recolector abc123 reasignado',
      'message': 'La donación se asignó a abc123; antes estaba con def456.',
      'data': {
        'recolectorNuevo': {
          '_id': 'abc123',
          'nombre': 'Ana',
          'apellido': 'Pérez',
        },
        'recolectorAnterior': {
          '_id': 'def456',
          'nombre': 'Luis',
          'apellido': 'Vera',
        },
      },
    });

    expect(notification.displayTitle, 'Recolector Ana Pérez reasignado');
    expect(
      notification.displayMessage,
      'La donación se asignó a Ana Pérez; antes estaba con Luis Vera.',
    );
  });

  test('uses the donated good and translates changed status values', () {
    final notification = NotificationItem.fromJson({
      'id': 'notice-3',
      'title': 'Donación mongo-id-1 actualizada',
      'message':
          'La donación mongo-id-1 cambió de asignado a pendiente_recoleccion.',
      'data': {
        'donationId': 'mongo-id-1',
        'donation': {'_id': 'mongo-id-1', 'nombreBien': 'Libro'},
      },
    });

    expect(notification.data['donationId'], 'mongo-id-1');
    expect(notification.displayTitle, 'Donación Libro actualizada');
    expect(
      notification.displayMessage,
      'La donación Libro cambió de Asignada a Pendiente de recolección.',
    );
  });

  test('uses the donation description when the donated good has no name', () {
    final notification = NotificationItem.fromJson({
      'id': 'notice-5',
      'title': 'Cambio de estado para mongo-id-3',
      'message': 'La donación mongo-id-3 fue entregada.',
      'data': {
        'donationId': 'mongo-id-3',
        'donation': {
          '_id': 'mongo-id-3',
          'descripcion': 'Kit de útiles escolares',
        },
      },
    });

    expect(
      notification.displayTitle,
      'Cambio de estado para Kit de útiles escolares',
    );
    expect(
      notification.displayMessage,
      'La donación Kit de útiles escolares fue Entregada.',
    );
  });

  test(
    'hides an internal donation id when no readable donation detail exists',
    () {
      final notification = NotificationItem.fromJson({
        'id': 'notice-4',
        'title': 'Donación mongo-id-2 actualizada',
        'message':
            'La donación mongo-id-2 cambió de asignado a pendiente_recoleccion.',
        'data': {'donationId': 'mongo-id-2'},
      });

      expect(notification.displayTitle, 'Donación actualizada');
      expect(
        notification.displayMessage,
        'La donación cambió de Asignada a Pendiente de recolección.',
      );
    },
  );
}
