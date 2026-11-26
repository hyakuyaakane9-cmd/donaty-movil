import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:donaty_movil/core/config/app_environment.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/notifications/data/notification_remote_data_source.dart';

class NotificationBell extends StatefulWidget {
  final User user;
  final Future<void> Function(Map<String, String> data) onOpenNotification;

  const NotificationBell({
    super.key,
    required this.user,
    required this.onOpenNotification,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _notifications = sl<NotificationRemoteDataSource>();
  final _pushNotifications = sl<PushNotificationService>();
  Timer? _timer;
  StreamSubscription<List<AppPushNotification>>? _pushSubscription;
  List<NotificationItem> _notificationsList = const [];
  int _unreadCount = 0;
  bool _loadingNotifications = false;
  String? _notificationsError;
  List<Map<String, dynamic>> _locationEvents = const [];
  bool _loadingLocationEvents = false;
  String? _locationEventsError;

  String get _role => AppRoles.normalize(widget.user.role);

  @override
  void initState() {
    super.initState();
    unawaited(_loadNotifications());
    _pushSubscription = _pushNotifications.inboxUpdates.listen((_) {
      unawaited(_loadNotifications());
    });
    if (_role == AppRoles.admin) _loadLocationEvents();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _loadNotifications();
      if (_role == AppRoles.admin) _loadLocationEvents();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pushSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    if (_loadingNotifications) return;
    _loadingNotifications = true;
    try {
      final items = await _notifications.getNotifications();
      final count = await _notifications.getUnreadCount();
      if (!mounted) return;
      setState(() {
        _notificationsList = items;
        _unreadCount = count;
        _notificationsError = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _notificationsError =
            'No se pudieron cargar las notificaciones: '
            '${error.message ?? 'error de conexión'}';
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _notificationsError = error.message);
    } finally {
      _loadingNotifications = false;
    }
  }

  Future<void> _markNotificationRead(NotificationItem notification) async {
    if (notification.isRead) {
      await widget.onOpenNotification(notification.data);
      return;
    }
    try {
      await _notifications.markAsRead(notification.id);
      if (!mounted) return;
      setState(() {
        _notificationsList = [
          for (final item in _notificationsList)
            if (item.id == notification.id)
              NotificationItem(
                id: item.id,
                title: item.title,
                message: item.message,
                type: item.type,
                createdAt: item.createdAt,
                isRead: true,
                data: item.data,
              )
            else
              item,
        ];
      });
      await _loadNotifications();
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _notificationsError =
            'No se pudo marcar la notificación como leída: '
            '${error.message ?? 'error de conexión'}';
      });
    }
    if (!mounted) return;
    await widget.onOpenNotification(notification.data);
  }

  Future<void> _markAllNotificationsRead() async {
    try {
      await _notifications.markAllAsRead();
      await _loadNotifications();
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _notificationsError =
            'No se pudieron marcar todas como leídas: '
            '${error.message ?? 'error de conexión'}';
      });
    }
  }

  Future<void> _loadLocationEvents() async {
    if (_loadingLocationEvents) return;
    _loadingLocationEvents = true;
    try {
      final response = await sl<DioClient>().dio.get(
        '/api/notifications/collector-location-events',
      );
      final body = response.data;
      if (body is! Map || body['items'] is! List) {
        throw const FormatException(
          'El servidor devolvió alertas de ubicación no válidas.',
        );
      }
      if (!mounted) return;
      final events = (body['items'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      setState(() {
        _locationEvents = gpsSimulatorEnabled
            ? events
            : events.where((event) => event['simulated'] != true).toList();
        _locationEventsError = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationEventsError =
            'No se pudieron cargar las alertas de ubicación: '
            '${error.message ?? 'error de conexión'}';
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _locationEventsError = error.message);
    } finally {
      _loadingLocationEvents = false;
    }
  }

  Widget _buildBell(BuildContext context) {
    return IconButton(
      tooltip: 'Notificaciones',
      onPressed: () => _showNotifications(context),
      icon: Badge(
        isLabelVisible: _unreadCount > 0,
        label: Text(_unreadCount > 99 ? '99+' : '$_unreadCount'),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildBell(context);
  }

  Future<void> _showNotifications(BuildContext context) async {
    await _loadNotifications();
    if (_role == AppRoles.admin) await _loadLocationEvents();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * .8,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Notificaciones',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_notificationsError != null)
                    ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(_notificationsError!),
                      trailing: IconButton(
                        tooltip: 'Reintentar',
                        onPressed: () async {
                          await _loadNotifications();
                          setSheetState(() {});
                        },
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  if (_loadingNotifications && _notificationsList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_notificationsList.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _unreadCount == 0
                            ? null
                            : () async {
                                await _markAllNotificationsRead();
                                setSheetState(() {});
                              },
                        child: const Text('Marcar todas como leídas'),
                      ),
                    ),
                    ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: _notificationsList.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final notification = _notificationsList[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            notification.isRead
                                ? Icons.notifications_none
                                : Icons.notifications_active_outlined,
                            color: notification.isRead
                                ? null
                                : Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(notification.displayTitle),
                          subtitle: Text(
                            [
                              if (notification.displayMessage.isNotEmpty)
                                notification.displayMessage,
                              if (notification.createdAt != null)
                                _formatReceivedAt(notification.createdAt!),
                            ].join('\n'),
                          ),
                          isThreeLine: notification.displayMessage.isNotEmpty,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _markNotificationRead(notification);
                          },
                        );
                      },
                    ),
                    const Divider(),
                  ] else if (_notificationsError == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No tienes notificaciones.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (_role == AppRoles.admin) ...[
                    const Divider(),
                    const Text(
                      'Alertas de ubicación',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (_loadingLocationEvents)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_locationEventsError != null)
                      ListTile(
                        leading: const Icon(Icons.error_outline),
                        title: Text(_locationEventsError!),
                        trailing: IconButton(
                          tooltip: 'Reintentar',
                          onPressed: () async {
                            await _loadLocationEvents();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.refresh),
                        ),
                      )
                    else if (_locationEvents.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _locationEvents.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final event = _locationEvents[index];
                            final outside = event['state'] == 'fuera';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                outside
                                    ? Icons.location_off_outlined
                                    : Icons.location_on_outlined,
                                color: outside ? Colors.red : Colors.green,
                              ),
                              title: Text(
                                '${event['simulated'] == true ? 'SIMULACIÓN · ' : ''}'
                                '${outside ? 'Recolector fuera del área' : 'Recolector dentro del área'}',
                              ),
                              subtitle: Text(
                                '${event['collectorName'] ?? 'Recolector'} · '
                                '${event['campaignName'] ?? 'Campaña'} · '
                                '${event['pointName'] ?? 'Punto'}',
                              ),
                              onTap: () async {
                                Navigator.pop(sheetContext);
                                await _showLocationEvent(context, event);
                              },
                            );
                          },
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No hay alertas de ubicación registradas.'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatReceivedAt(DateTime value) {
    final local = value.toLocal();
    final date =
        '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
    final time =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }

  Future<void> _showLocationEvent(
    BuildContext context,
    Map<String, dynamic> event,
  ) async {
    final outside = event['state'] == 'fuera';
    final coordinates =
        '${event['latitude'] ?? '—'}, ${event['longitude'] ?? '—'}';
    final capturedAt = DateTime.tryParse(
      event['capturedAt']?.toString() ?? '',
    )?.toLocal();
    final dateText = capturedAt == null
        ? 'Fecha no disponible'
        : '${capturedAt.day.toString().padLeft(2, '0')}/'
              '${capturedAt.month.toString().padLeft(2, '0')}/'
              '${capturedAt.year} ${capturedAt.hour.toString().padLeft(2, '0')}:'
              '${capturedAt.minute.toString().padLeft(2, '0')}';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '${event['simulated'] == true ? 'SIMULACIÓN · ' : ''}'
          '${outside ? 'Alerta: fuera del área autorizada' : 'Retorno al área autorizada'}',
        ),
        content: Text(
          'Recolector: ${event['collectorName'] ?? 'No disponible'}\n'
          'Campaña: ${event['campaignName'] ?? 'No disponible'}\n'
          'Punto: ${event['pointName'] ?? 'No disponible'}\n'
          'Fecha de captura: $dateText\n'
          'Coordenadas: $coordinates\n'
          'Precisión: ${event['accuracyMeters'] ?? '—'} m',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}
