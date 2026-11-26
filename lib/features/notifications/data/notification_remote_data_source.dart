import 'package:dio/dio.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime? createdAt;
  final bool isRead;
  final Map<String, String> data;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    required this.isRead,
    required this.data,
  });

  String get displayTitle => _formatNotificationText(title, data);
  String get displayMessage => _formatNotificationText(message, data);

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final id = _stringValue(json, const ['id', '_id', 'notificationId']);
    if (id.isEmpty) {
      throw const FormatException(
        'Una notificación no contiene su identificador.',
      );
    }

    final metadata = _mapValue(json, const ['data', 'datos', 'payload']);
    final notificationData = _notificationData(json, metadata);
    return NotificationItem(
      id: id,
      title: _stringValue(json, const [
        'title',
        'titulo',
        'asunto',
      ], fallback: 'Notificación de Donaty-EC'),
      message: _stringValue(json, const [
        'message',
        'mensaje',
        'body',
        'descripcion',
        'description',
      ]),
      type: _stringValue(json, const ['type', 'tipo', 'event']),
      createdAt: DateTime.tryParse(
        _stringValue(json, const [
          'createdAt',
          'fecha',
          'fechaCreacion',
          'created_at',
        ]),
      ),
      isRead: _boolValue(json, const ['isRead', 'leida', 'leído', 'read']),
      data: notificationData,
    );
  }
}

class NotificationRemoteDataSource {
  final Dio dio;

  const NotificationRemoteDataSource(this.dio);

  Future<List<NotificationItem>> getNotifications() async {
    final response = await dio.get<Object?>('/api/notifications');
    final items = _notificationList(response.data);
    return items
        .map((item) => NotificationItem.fromJson(item))
        .toList(growable: false);
  }

  Future<int> getUnreadCount() async {
    final response = await dio.get<Object?>('/api/notifications/unread-count');
    final count = _countValue(response.data);
    if (count == null || count < 0) {
      throw const FormatException(
        'El servidor devolvió un contador de notificaciones no válido.',
      );
    }
    return count;
  }

  Future<void> markAsRead(String id) async {
    await dio.patch<Object?>(
      '/api/notifications/${Uri.encodeComponent(id)}/read',
    );
  }

  Future<void> markAllAsRead() async {
    await dio.patch<Object?>('/api/notifications/read-all');
  }
}

List<Map<String, dynamic>> _notificationList(Object? body) {
  if (body is List) return _mapsFromList(body);
  if (body is Map) {
    final map = Map<String, dynamic>.from(body);
    for (final key in const ['items', 'notifications', 'notificaciones']) {
      if (map[key] is List) return _mapsFromList(map[key] as List);
    }
    if (map['data'] is List) return _mapsFromList(map['data'] as List);
    if (map['data'] is Map) return _notificationList(map['data']);
  }
  throw const FormatException(
    'El servidor devolvió una lista de notificaciones no válida.',
  );
}

List<Map<String, dynamic>> _mapsFromList(List items) {
  final maps = <Map<String, dynamic>>[];
  for (final item in items) {
    if (item is! Map) {
      throw const FormatException(
        'El servidor devolvió una notificación con formato no válido.',
      );
    }
    maps.add(Map<String, dynamic>.from(item));
  }
  return maps;
}

int? _countValue(Object? body) {
  if (body is int) return body;
  if (body is num) return body.toInt();
  if (body is Map) {
    final map = Map<String, dynamic>.from(body);
    for (final key in const [
      'count',
      'unreadCount',
      'noLeidas',
      'noLeidos',
      'cantidad',
    ]) {
      final value = map[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value);
    }
    if (map['data'] is Map) return _countValue(map['data']);
  }
  return null;
}

String _stringValue(
  Map<String, dynamic> json,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
  }
  return fallback;
}

Map<String, dynamic> _mapValue(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    if (json[key] is Map) return Map<String, dynamic>.from(json[key] as Map);
  }
  return const {};
}

Map<String, String> _stringMap(Map<String, dynamic> map) => {
  for (final entry in map.entries)
    if (entry.value is String || entry.value is num || entry.value is bool)
      entry.key: entry.value.toString(),
};

Map<String, String> _notificationData(
  Map<String, dynamic> json,
  Map<String, dynamic> metadata,
) {
  final data = <String, String>{..._stringMap(metadata), ..._stringMap(json)};
  final relatedPeople = {
    'recolector': ['recolector', 'collector', 'assignedCollector'],
    'recolectorAnterior': [
      'recolectorAnterior',
      'anteriorRecolector',
      'previousCollector',
    ],
    'recolectorNuevo': ['recolectorNuevo', 'nuevoRecolector', 'newCollector'],
    'donante': ['donante', 'donor'],
    'donacion': [
      'donacion',
      'donation',
      'donacionDetalle',
      'donationDetail',
      'donationInfo',
    ],
    'campana': ['campana', 'campaign'],
    'usuario': ['usuario', 'user'],
  };
  for (final entry in relatedPeople.entries) {
    final person = _firstMap(json, metadata, entry.value);
    if (person == null) continue;
    final id = _stringValue(person, const ['id', '_id', 'recolectorId']);
    final rawName = entry.key == 'donacion'
        ? _donationLabel(person)
        : _fullName(person);
    final name = entry.key == 'donacion' && _isDonationIdentifier(rawName, id)
        ? ''
        : rawName;
    final aliases = switch (entry.key) {
      'recolector' => const ['collector'],
      'recolectorAnterior' => const ['previousCollector'],
      'recolectorNuevo' => const ['newCollector'],
      'donante' => const ['donor'],
      'donacion' => const ['donation', 'donationDetail', 'donationInfo'],
      'campana' => const ['campaign'],
      'usuario' => const ['user'],
      _ => const <String>[],
    };
    for (final alias in [entry.key, ...aliases]) {
      if (id.isNotEmpty) data['${alias}Id'] = id;
      if (name.isNotEmpty) {
        data['${alias}Nombre'] = name;
        data['${alias}Name'] = name;
      }
    }
  }
  final donationId = _stringValue(
    metadata,
    const ['donacionId', 'donationId', 'donation_id'],
    fallback: _stringValue(json, const [
      'donacionId',
      'donationId',
      'donation_id',
    ]),
  );
  final rawDonationName = _stringValue(
    metadata,
    const [
      'donacionNombre',
      'donationName',
      'nombreBien',
      'itemName',
      'descripcionDonacion',
      'donationDescription',
      'descripcionBienes',
      'goodsDescription',
    ],
    fallback: _stringValue(json, const [
      'donacionNombre',
      'donationName',
      'nombreBien',
      'itemName',
      'descripcionDonacion',
      'donationDescription',
      'descripcionBienes',
      'goodsDescription',
    ]),
  );
  final donationName = _isDonationIdentifier(rawDonationName, donationId)
      ? ''
      : rawDonationName;
  if (donationId.isNotEmpty) {
    data['donacionId'] ??= donationId;
    data['donationId'] ??= donationId;
  }
  if (donationName.isNotEmpty) {
    data['donacionNombre'] ??= donationName;
    data['donationName'] ??= donationName;
  }
  return data;
}

Map<String, dynamic>? _firstMap(
  Map<String, dynamic> json,
  Map<String, dynamic> metadata,
  List<String> keys,
) {
  for (final source in [json, metadata]) {
    for (final key in keys) {
      if (source[key] is Map) {
        return Map<String, dynamic>.from(source[key] as Map);
      }
    }
  }
  return null;
}

String _fullName(Map<String, dynamic> person) {
  final first = _stringValue(person, const ['nombre', 'nombres', 'firstName']);
  final last = _stringValue(person, const [
    'apellido',
    'apellidos',
    'lastName',
  ]);
  final fullName = '$first $last'.trim();
  return fullName.isNotEmpty
      ? fullName
      : _stringValue(person, const ['fullName', 'nombreCompleto', 'name']);
}

String _donationLabel(Map<String, dynamic> donation) {
  final directLabel = _stringValue(donation, const [
    'nombreBien',
    'bien',
    'producto',
    'itemName',
    'name',
    'nombre',
    'descripcion',
    'description',
    'descripcionBienes',
    'goodsDescription',
    'categoria',
  ]);
  if (directLabel.isNotEmpty) return directLabel;
  final product = donation['producto'] ?? donation['bien'];
  return product is Map
      ? _stringValue(Map<String, dynamic>.from(product), const [
          'nombre',
          'name',
          'descripcion',
          'description',
        ])
      : '';
}

bool _isDonationIdentifier(String value, String id) {
  final normalized = value.trim();
  return normalized.isNotEmpty &&
      (normalized == id.trim() ||
          RegExp(r'^[a-f0-9]{24}$', caseSensitive: false).hasMatch(normalized));
}

String _formatNotificationText(String text, Map<String, String> data) {
  var result = text;
  const people = {
    'recolectorAnteriorId': 'recolectorAnteriorNombre',
    'previousCollectorId': 'previousCollectorName',
    'recolectorNuevoId': 'recolectorNuevoNombre',
    'newCollectorId': 'newCollectorName',
    'recolectorId': 'recolectorNombre',
    'collectorId': 'collectorName',
    'donanteId': 'donanteNombre',
    'donorId': 'donorName',
    'donacionId': 'donacionNombre',
    'donationId': 'donationName',
    'campanaId': 'campanaNombre',
    'campaignId': 'campaignName',
    'usuarioId': 'usuarioNombre',
    'userId': 'userName',
  };
  for (final entry in people.entries) {
    final id = data[entry.key]?.trim() ?? '';
    final name = data[entry.value]?.trim() ?? '';
    if (id.isEmpty) continue;
    if (name.isNotEmpty) {
      result = result.replaceAll(id, name);
    } else if (entry.key == 'donacionId' || entry.key == 'donationId') {
      result = result.replaceAll(id, '');
    }
  }

  const statuses = [
    'pendiente_recoleccion',
    'pending_pickup',
    'pendiente de recoleccion',
    'asignado',
    'asignada',
    'assigned',
    'pendiente',
    'pending',
    'recolectada',
    'collected',
    'clasificada',
    'classified',
    'en_entrega',
    'in_delivery',
    'entregada',
    'delivered',
    'devuelta',
    'returned',
    'cancelada',
    'cancelled',
  ];
  for (final statusToken in statuses) {
    final status = donationStatusFromString(statusToken);
    if (status == DonationStatus.unknown) continue;
    final token = RegExp(
      '(?<![A-Za-z0-9])${RegExp.escape(statusToken)}(?![A-Za-z0-9])',
      caseSensitive: false,
    );
    result = result.replaceAllMapped(token, (_) => status.label);
  }
  return result
      .replaceAll(RegExp(r'\(\s*\)|\[\s*\]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s+([,.;:!?])'), r'$1')
      .trim();
}

bool _boolValue(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' ||
          normalized == 'leida' ||
          normalized == 'leído') {
        return true;
      }
      if (normalized == 'false' ||
          normalized == 'no_leida' ||
          normalized == 'no leído') {
        return false;
      }
    }
  }
  return false;
}
