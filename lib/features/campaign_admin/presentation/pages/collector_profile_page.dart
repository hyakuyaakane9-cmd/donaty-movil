import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'package:donaty_movil/core/config/app_environment.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/epn_geofence_map.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_assignments_page.dart';

class CollectorProfilePage extends StatefulWidget {
  final AssignedCollector collector;
  final String campaignId;
  final String campaignName;
  final CampaignCollectionPoint point;
  final bool campaignFinalized;
  final List<CollectionPointSchedule> campaignSchedule;

  const CollectorProfilePage({
    super.key,
    required this.collector,
    required this.campaignId,
    required this.campaignName,
    required this.point,
    this.campaignFinalized = false,
    this.campaignSchedule = const [],
  });

  @override
  State<CollectorProfilePage> createState() => _CollectorProfilePageState();
}

class _CollectorProfilePageState extends State<CollectorProfilePage>
    with WidgetsBindingObserver {
  static const _locationRefreshInterval = Duration(seconds: 5);
  static const _locationMaxAge = Duration(minutes: 5);
  static const _allowedClockSkew = Duration(seconds: 30);

  final DioClient _dioClient = sl<DioClient>();
  Timer? _locationRefreshTimer;
  bool _locationRequestInProgress = false;
  bool _loadingLocation = true;
  bool _locationIsSimulated = false;
  String? _locationError;
  String _locationState = '';
  LatLng? _location;
  DateTime? _locationUpdatedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadLocation());
    _startLocationRefresh();
  }

  void _startLocationRefresh() {
    _locationRefreshTimer ??= Timer.periodic(
      _locationRefreshInterval,
      (_) => unawaited(_loadLocation(showLoading: false)),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startLocationRefresh();
      unawaited(_loadLocation(showLoading: false));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _locationRefreshTimer?.cancel();
      _locationRefreshTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLocation({bool showLoading = true}) async {
    if (_locationRequestInProgress) return;
    _locationRequestInProgress = true;
    if (showLoading && mounted) {
      setState(() {
        _loadingLocation = true;
        _locationError = null;
      });
    }

    try {
      final response = await _dioClient.dio.get(
        CampaignAdminEndpoints.collectorLocations(widget.campaignId),
      );
      final body = response.data;
      final rawLocations = body is Map ? body['ubicaciones'] : null;
      if (rawLocations is! List) {
        throw const FormatException(
          'El servidor devolvió ubicaciones GPS no válidas.',
        );
      }

      Map? matchingLocation;
      DateTime? matchingCaptureDate;
      for (final raw in rawLocations.whereType<Map>()) {
        final collector = raw['recolector'];
        final point = raw['punto'];
        final collectorId = collector is Map
            ? (collector['_id'] ?? collector['id'])?.toString()
            : null;
        final pointId = point is Map
            ? (point['_id'] ?? point['id'])?.toString()
            : null;
        if (collectorId == widget.collector.id && pointId == widget.point.id) {
          final captureDate = DateTime.tryParse(
            (raw['capturadoEn'] ?? raw['actualizadoEn'])?.toString() ?? '',
          );
          if (matchingLocation == null ||
              (captureDate != null &&
                  (matchingCaptureDate == null ||
                      captureDate.isAfter(matchingCaptureDate)))) {
            matchingLocation = raw;
            matchingCaptureDate = captureDate;
          }
        }
      }

      if (matchingLocation != null) {
        final hasSimulatedLocation = matchingLocation['simulada'] == true;
        var state = matchingLocation['estado']?.toString() ?? '';
        var geofenceState =
            matchingLocation['estadoGeografico']?.toString() ?? '';
        if (hasSimulatedLocation && !gpsSimulatorEnabled) {
          state = 'sin_registro';
          geofenceState = 'sin_registro';
        }
        final updatedAt = hasSimulatedLocation && !gpsSimulatorEnabled
            ? null
            : DateTime.tryParse(
                (matchingLocation['capturadoEn'] ??
                            matchingLocation['actualizadoEn'])
                        ?.toString() ??
                    '',
              )?.toLocal();
        if (state == 'activo' &&
            (updatedAt == null ||
                DateTime.now().difference(updatedAt) > _locationMaxAge ||
                DateTime.now().difference(updatedAt) < -_allowedClockSkew)) {
          state = 'desactualizado';
          geofenceState = 'desactualizado';
        }
        final coordinates = matchingLocation['coordenadas'];
        LatLng? location;
        if (coordinates is Map) {
          final latitude = double.tryParse(
            coordinates['latitud']?.toString() ?? '',
          );
          final longitude = double.tryParse(
            coordinates['longitud']?.toString() ?? '',
          );
          if (latitude != null &&
              longitude != null &&
              latitude.isFinite &&
              longitude.isFinite &&
              latitude >= -90 &&
              latitude <= 90 &&
              longitude >= -180 &&
              longitude <= 180) {
            location = LatLng(latitude, longitude);
          }
        }
        if (mounted) {
          setState(() {
            _locationState = geofenceState.isNotEmpty ? geofenceState : state;
            _location = location;
            _locationUpdatedAt = updatedAt;
            _locationIsSimulated = gpsSimulatorEnabled && hasSimulatedLocation;
            _loadingLocation = false;
            _locationError = null;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _locationState = 'sin_registro';
          _location = null;
          _locationUpdatedAt = null;
          _loadingLocation = false;
          _locationError = null;
        });
      }
    } on DioException {
      if (mounted) {
        setState(() {
          _locationError = 'No se pudo consultar la ubicación del recolector.';
          _loadingLocation = false;
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _locationError = error.message;
          _loadingLocation = false;
        });
      }
    } finally {
      _locationRequestInProgress = false;
    }
  }

  Future<void> _openReassignment() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignAssignmentsPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaignName,
          campaignFinalized: widget.campaignFinalized,
          campaignSchedule: widget.campaignSchedule,
        ),
      ),
    );
  }

  String _formatLocationDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }

  String _formatLocationAge(DateTime date) {
    final age = DateTime.now().difference(date);
    if (age.isNegative) return 'la hora de captura está adelantada';
    if (age.inSeconds < 60) return 'hace ${age.inSeconds} s';
    if (age.inMinutes < 60) return 'hace ${age.inMinutes} min';
    return 'hace ${age.inHours} h';
  }

  @override
  Widget build(BuildContext context) {
    final collector = widget.collector;
    final location = _location;
    final isInsideCampus =
        location != null &&
        isInsideEpnCampus(location.latitude, location.longitude);

    return Scaffold(
      appBar: const DonatyAppBar(
        title: 'Perfil del recolector',
        subtitle: 'Información y ubicación registrada',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 42,
                    child: Icon(Icons.person_outline, size: 44),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No hay foto de perfil disponible en los datos del recolector.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  _ProfileLine(
                    label: 'Nombres y apellidos',
                    value: collector.fullName,
                  ),
                  _ProfileLine(
                    label: 'Correo electrónico',
                    value: _value(collector.email),
                  ),
                  _ProfileLine(
                    label: 'Teléfono',
                    value: _value(collector.telefono),
                  ),
                  _ProfileLine(
                    label: 'Dirección',
                    value: _value(collector.direccion),
                  ),
                  _ProfileLine(
                    label: 'Estado',
                    value: collector.activo == null
                        ? 'No informado'
                        : collector.activo!
                        ? 'Activo'
                        : 'Inactivo',
                  ),
                  _ProfileLine(
                    label: 'Aprobación',
                    value: collector.aprobado == null
                        ? 'No informada'
                        : collector.aprobado!
                        ? 'Aprobado'
                        : 'Pendiente',
                  ),
                  _ProfileLine(
                    label: 'Correo confirmado',
                    value: collector.correoConfirmado == null
                        ? 'No informado'
                        : collector.correoConfirmado!
                        ? 'Sí'
                        : 'No',
                  ),
                  _ProfileLine(
                    label: 'Campaña asignada',
                    value: widget.campaignName,
                  ),
                  _ProfileLine(
                    label: 'Punto asignado',
                    value: widget.point.label,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ubicación del recolector',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Actualizar ubicación',
                onPressed: _loadingLocation ? null : _loadLocation,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (_loadingLocation && location == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (_locationError != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(_locationError!),
                  trailing: IconButton(
                    tooltip: 'Reintentar',
                    onPressed: _loadLocation,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              ),
            if (location == null) ...[
              _LocationMessage(
                message:
                    '${_locationIsSimulated ? 'SIMULACIÓN DE DESARROLLO: no es GPS real. ' : ''}'
                    '${switch (_locationState) {
                      'desactualizado' => 'La última ubicación de esta asignación está desactualizada y no hay coordenadas válidas para mostrar.',
                      'inactivo' => 'No hay una ubicación GPS activa registrada para este punto.',
                      'activo' => 'El servidor indicó una ubicación activa, pero no entregó coordenadas válidas para mostrar.',
                      _ => 'El recolector aún no ha registrado coordenadas para este punto.',
                    }}',
              ),
              if (_locationUpdatedAt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Última ubicación recibida ${_formatLocationAge(_locationUpdatedAt!)} '
                    '(${_formatLocationDate(_locationUpdatedAt!)}).',
                  ),
                ),
            ] else ...[
              _LocationMessage(
                message: _locationIsSimulated
                    ? 'SIMULACIÓN DE DESARROLLO: estas coordenadas no son GPS real. '
                          '${isInsideCampus ? 'Escenario dentro del campus.' : 'Escenario fuera del área autorizada.'}'
                    : _locationState == 'desactualizado' ||
                          _locationState == 'impreciso'
                    ? 'Última ubicación recibida ${_locationUpdatedAt == null ? '' : '${_formatLocationAge(_locationUpdatedAt!)}. '}Se conserva en el mapa, pero no se considera una ubicación actual.'
                    : isInsideCampus
                    ? 'Las coordenadas recibidas corresponden al campus politécnico.'
                    : 'ALERTA: las coordenadas recibidas están fuera del área autorizada.',
                icon:
                    _locationState == 'desactualizado' ||
                        _locationState == 'impreciso'
                    ? Icons.history
                    : isInsideCampus
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_outlined,
              ),
              const SizedBox(height: 8),
              EpnGeofenceMap(
                location: location,
                markerLabel: _locationIsSimulated
                    ? 'Ubicación simulada (no es GPS real)'
                    : _locationState == 'desactualizado' ||
                          _locationState == 'impreciso'
                    ? 'Última ubicación recibida del recolector'
                    : 'Ubicación GPS del recolector',
                locationIsSimulated: _locationIsSimulated,
                height: 330,
                interactive: true,
                showCampusBoundary: isInsideCampus,
              ),
              const SizedBox(height: 8),
              Text(
                'Coordenadas registradas: ${location.latitude}, ${location.longitude}',
              ),
              if (_locationUpdatedAt != null)
                Text(
                  'Última ubicación recibida ${_formatLocationAge(_locationUpdatedAt!)} '
                  '(${_formatLocationDate(_locationUpdatedAt!)}).',
                ),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Mapa © OpenStreetMap contributors. Usa gestos para ampliar y desplazarte.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
          const SizedBox(height: 20),
          if (!widget.campaignFinalized)
            OutlinedButton.icon(
              onPressed: _openReassignment,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Reasignar recolector'),
            ),
        ],
      ),
    );
  }

  String _value(String value) => value.trim().isEmpty ? 'No registrado' : value;
}

class _ProfileLine extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 145,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _LocationMessage extends StatelessWidget {
  final String message;
  final IconData icon;

  const _LocationMessage({
    required this.message,
    this.icon = Icons.location_off_outlined,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
