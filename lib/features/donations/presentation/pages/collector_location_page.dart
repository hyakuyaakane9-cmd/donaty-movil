// PANTALLA: Ubicación GPS del recolector.
// FUNCIÓN: Publica la ubicación solo para una asignación vigente del recolector autenticado.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:donaty_movil/core/config/app_environment.dart';
import 'package:donaty_movil/core/constants/donation_endpoints.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_service.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_policy.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/epn_geofence_map.dart';

class CollectorLocationPage extends StatefulWidget {
  final String? campaignId;

  const CollectorLocationPage({super.key, this.campaignId});

  @override
  State<CollectorLocationPage> createState() => _CollectorLocationPageState();
}

class _CollectorLocationAssignment {
  final String campaignId;
  final String campaignName;
  final String pointId;
  final String pointName;
  final String buildingId;
  final String buildingName;
  final String building;
  final String floor;
  final String classroom;
  final String address;
  final String references;
  final LatLng? pickupLocation;
  final DateTime? fechaAsignacion;

  const _CollectorLocationAssignment({
    required this.campaignId,
    required this.campaignName,
    required this.pointId,
    required this.pointName,
    required this.buildingId,
    required this.buildingName,
    required this.building,
    required this.floor,
    required this.classroom,
    required this.address,
    required this.references,
    required this.pickupLocation,
    required this.fechaAsignacion,
  });

  factory _CollectorLocationAssignment.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key]?.toString().trim() ?? '';
    final latitude = double.tryParse(read('latitud'));
    final longitude = double.tryParse(read('longitud'));
    final pickupLocation =
        latitude != null &&
            longitude != null &&
            latitude >= -90 &&
            latitude <= 90 &&
            longitude >= -180 &&
            longitude <= 180
        ? LatLng(latitude, longitude)
        : null;

    return _CollectorLocationAssignment(
      campaignId: read('campanaId'),
      campaignName: read('campanaNombre'),
      pointId: read('puntoRecoleccionId'),
      pointName: read('puntoNombre'),
      buildingId: read('edificioId'),
      buildingName: read('nombreEdificio'),
      building: read('edificio'),
      floor: read('piso'),
      classroom: read('aula'),
      address: read('direccion'),
      references: read('referenciasLugar'),
      pickupLocation: pickupLocation,
      fechaAsignacion: parseCollectorAssignmentDate(json['fechaAsignacion']),
    );
  }

  String get label => [
    campaignName,
    pointName,
    if (buildingId.isNotEmpty) 'Edificio $buildingId',
    if (buildingName.isNotEmpty) buildingName,
    if (buildingId.isEmpty && buildingName.isEmpty && building.isNotEmpty)
      building,
    if (floor.isNotEmpty) 'Piso $floor',
    if (classroom.isNotEmpty) 'Aula $classroom',
  ].where((part) => part.trim().isNotEmpty).join(' • ');
}

class _CollectorLocationPageState extends State<CollectorLocationPage>
    with WidgetsBindingObserver {
  static const _locationStatusRefreshInterval = Duration(seconds: 5);
  static const _locationFreshnessLimit = Duration(minutes: 5);
  final DioClient _dioClient = sl<DioClient>();
  final MapController _mapController = MapController();
  Timer? _locationStatusRefreshTimer;
  bool _loadingLocationStatus = false;
  bool _loadingTrackingStatus = false;
  bool? _backgroundTrackingRunning;
  bool _loadingAssignments = true;
  bool _sendingLocation = false;
  bool _registeringLocation = false;
  bool _locationServiceDisabled = false;
  bool _locationPermissionDenied = false;
  bool _backgroundLocationPermissionLimited = false;
  bool _batteryOptimizationExempt = false;
  bool _simulatorAvailable = false;
  bool _simulatorLoading = false;
  bool _simulationActive = false;
  String? _simulatorError;
  String _selectedSimulationScenario = 'dentro';
  LatLng? _simulationPosition;
  LatLng? _serverPosition;
  DateTime? _serverPositionUpdatedAt;
  DateTime? _serverPositionReceivedAt;
  CollectorLocationTrackingStatus? _localTrackingStatus;
  Position? _currentPosition;
  String _status = 'Preparando el estado GPS';
  List<_CollectorLocationAssignment> _assignments = const [];
  _CollectorLocationAssignment? _selectedAssignment;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startLocationStatusRefresh();
    unawaited(_loadAssignments());
    unawaited(_loadLocationStatus());
    unawaited(_loadTrackingStatus());
    if (gpsSimulatorEnabled) unawaited(_loadSimulatorAvailability());
    unawaited(_checkDeviceLocation());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startLocationStatusRefresh();
      unawaited(_checkDeviceLocation());
      unawaited(_loadLocationStatus());
      unawaited(_loadTrackingStatus());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _locationStatusRefreshTimer?.cancel();
      _locationStatusRefreshTimer = null;
    }
  }

  void _startLocationStatusRefresh() {
    _locationStatusRefreshTimer ??= Timer.periodic(
      _locationStatusRefreshInterval,
      (_) {
        unawaited(_loadLocationStatus());
        unawaited(_loadTrackingStatus());
      },
    );
  }

  bool _samePosition(LatLng? first, LatLng? second) =>
      first?.latitude == second?.latitude &&
      first?.longitude == second?.longitude;

  bool _sameTrackingStatus(
    CollectorLocationTrackingStatus? first,
    CollectorLocationTrackingStatus? second,
  ) =>
      first?.campaignId == second?.campaignId &&
      first?.pointId == second?.pointId &&
      first?.lastGpsFixAt == second?.lastGpsFixAt &&
      first?.lastGpsReadAt == second?.lastGpsReadAt &&
      first?.lastLocationSentAt == second?.lastLocationSentAt &&
      first?.lastGpsAccuracyMeters == second?.lastGpsAccuracyMeters &&
      first?.lastTrackingErrorAt == second?.lastTrackingErrorAt &&
      first?.lastTrackingError == second?.lastTrackingError;

  void _setStatus(String status) {
    if (mounted && _status != status) setState(() => _status = status);
  }

  Future<void> _loadTrackingStatus() async {
    if (_loadingTrackingStatus) return;
    _loadingTrackingStatus = true;
    try {
      final tracking = sl<CollectorLocationTrackingService>();
      final values = await Future.wait([
        tracking.readTrackingStatus(),
        tracking.isBackgroundServiceRunning(),
      ]);
      if (mounted) {
        final nextTrackingStatus =
            values[0] as CollectorLocationTrackingStatus?;
        final nextBackgroundTrackingRunning = values[1] as bool;
        if (!_sameTrackingStatus(_localTrackingStatus, nextTrackingStatus) ||
            _backgroundTrackingRunning != nextBackgroundTrackingRunning) {
          setState(() {
            _localTrackingStatus = nextTrackingStatus;
            _backgroundTrackingRunning = nextBackgroundTrackingRunning;
          });
        }
      }
    } on FormatException catch (error) {
      debugPrint('Estado local de seguimiento no válido: ${error.message}');
    } catch (error) {
      debugPrint('No se pudo leer el estado local del GPS: $error');
    } finally {
      _loadingTrackingStatus = false;
    }
  }

  Future<void> _loadLocationStatus() async {
    if (_loadingLocationStatus) return;
    _loadingLocationStatus = true;
    try {
      final response = await _dioClient.dio.get('/api/recolectores/ubicacion');
      final body = response.data;
      if (body is! Map) {
        throw const FormatException(
          'El servidor devolvió una respuesta de ubicación no válida.',
        );
      }

      final state = body['estadoGeografico']?.toString();
      final simulated = gpsSimulatorEnabled && body['simulada'] == true;
      final rawLocation = body['ubicacion'];
      LatLng? reportedPosition;
      DateTime? reportedAt;
      DateTime? receivedAt;
      if (rawLocation is Map) {
        final latitude = double.tryParse(
          rawLocation['latitud']?.toString() ?? '',
        );
        final longitude = double.tryParse(
          rawLocation['longitud']?.toString() ?? '',
        );
        if (latitude != null && longitude != null) {
          reportedPosition = LatLng(latitude, longitude);
        }
        reportedAt = _parseDate(
          rawLocation['capturadoEn'],
          rawLocation['actualizadoEn'],
        );
        receivedAt = _parseDate(rawLocation['actualizadoEn']);
      }
      if (!mounted) return;
      var nextStatus = _status;
      if (_currentPosition == null ||
          _isStale(_currentPosition!.timestamp.toLocal())) {
        final locationStatus = reportedPosition == null
            ? 'El servidor no tiene una ubicación GPS registrada para este recolector.'
            : reportedAt == null
            ? 'El servidor devolvió una ubicación sin fecha de captura válida.'
            : _isStale(reportedAt)
            ? 'La última ubicación registrada está desactualizada.'
            : switch (state) {
                'dentro' =>
                  'Última ubicación registrada; dentro del área autorizada.',
                'fuera' =>
                  'Última ubicación registrada; fuera del área autorizada.',
                'impreciso' =>
                  'La última ubicación registrada tiene precisión insuficiente.',
                _ => 'Última ubicación registrada.',
              };
        nextStatus = simulated
            ? 'SIMULACIÓN (${body['escenario'] ?? 'activa'}): $locationStatus'
            : reportedAt == null || reportedPosition == null
            ? locationStatus
            : '$locationStatus Captura hace ${_formatLocationAge(reportedAt)}.';
      }

      final nextSimulationPosition = simulated ? reportedPosition : null;
      final nextServerPosition = simulated ? null : reportedPosition;
      final nextServerPositionUpdatedAt = simulated ? null : reportedAt;
      final nextServerPositionReceivedAt = simulated ? null : receivedAt;
      if (_simulationActive != simulated ||
          !_samePosition(_simulationPosition, nextSimulationPosition) ||
          !_samePosition(_serverPosition, nextServerPosition) ||
          _serverPositionUpdatedAt != nextServerPositionUpdatedAt ||
          _serverPositionReceivedAt != nextServerPositionReceivedAt ||
          _status != nextStatus) {
        setState(() {
          _simulationActive = simulated;
          _simulationPosition = nextSimulationPosition;
          _serverPosition = nextServerPosition;
          _serverPositionUpdatedAt = nextServerPositionUpdatedAt;
          _serverPositionReceivedAt = nextServerPositionReceivedAt;
          _status = nextStatus;
        });
      }
    } on DioException catch (error) {
      if (!mounted) return;
      _setStatus(
        'No se pudo actualizar el estado del GPS. '
        '${_serverPositionUpdatedAt == null ? 'Se conserva la última ubicación conocida.' : 'Última ubicación recibida ${_formatLocationAge(_serverPositionUpdatedAt!)}.'} '
        'Se reintentará automáticamente.',
      );
      debugPrint(
        'Error consultando ubicación del recolector: ${error.message}',
      );
    } on FormatException catch (error) {
      _setStatus(error.message);
    } finally {
      _loadingLocationStatus = false;
    }
  }

  Future<void> _loadSimulatorAvailability() async {
    if (!gpsSimulatorEnabled) return;
    if (mounted) {
      setState(() {
        _simulatorLoading = true;
        _simulatorError = null;
      });
    }
    try {
      final response = await _dioClient.dio.get(
        '/api/recolectores/ubicacion/simulador',
      );
      final body = response.data;
      if (body is! Map || body['habilitado'] is! bool) {
        throw const FormatException(
          'El sistema devolvió un estado de simulación no válido.',
        );
      }
      if (!mounted) return;
      setState(() {
        _simulatorAvailable = body['habilitado'] == true;
        _simulatorLoading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _simulatorAvailable = false;
        _simulatorLoading = false;
        _simulatorError =
            'No se pudo consultar la ubicación de prueba: '
            '${error.message ?? 'error de conexión'}.';
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _simulatorAvailable = false;
        _simulatorLoading = false;
        _simulatorError = error.message;
      });
    }
  }

  Future<void> _applyLocationScenario() async {
    if (!gpsSimulatorEnabled) return;
    final assignment = _selectedAssignment;
    if (!_simulatorAvailable || assignment == null || _sendingLocation) return;

    setState(() {
      _sendingLocation = true;
      _simulatorError = null;
    });
    try {
      final response = await _dioClient.dio.post(
        '/api/recolectores/ubicacion/simulador',
        data: {
          'campanaId': assignment.campaignId,
          'puntoRecoleccionId': assignment.pointId,
          'escenario': _selectedSimulationScenario,
        },
      );
      final body = response.data;
      if (body is! Map || body['simulada'] != true) {
        throw const FormatException(
          'El sistema no confirmó la ubicación de prueba.',
        );
      }
      final rawLocation = body['ubicacion'];
      LatLng? simulationPosition;
      if (rawLocation is Map) {
        final latitude = double.tryParse(
          rawLocation['latitud']?.toString() ?? '',
        );
        final longitude = double.tryParse(
          rawLocation['longitud']?.toString() ?? '',
        );
        if (latitude != null && longitude != null) {
          simulationPosition = LatLng(latitude, longitude);
        }
      }
      final state = body['estadoGeografico']?.toString() ?? 'sin_registro';
      if (!mounted) return;
      setState(() {
        _simulationActive = true;
        _simulationPosition = simulationPosition;
        _status =
            'SIMULACIÓN: ${_simulationScenarioLabel(_selectedSimulationScenario)}. '
            '${_geographicStateLabel(state)}'
            '${body['alertaSimuladaGenerada'] == true ? ' Se generó una alerta de prueba para administración.' : ''}';
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final responseBody = error.response?.data;
      final serverMessage = responseBody is Map
          ? responseBody['msg']?.toString()
          : null;
      setState(() {
        _simulatorError =
            serverMessage ??
            'No se pudo aplicar la simulación: ${error.message ?? 'error de conexión'}.';
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _simulatorError = error.message);
    } finally {
      if (mounted) setState(() => _sendingLocation = false);
    }
  }

  Future<void> _clearLocationSimulation() async {
    if (!gpsSimulatorEnabled) return;
    if (!_simulatorAvailable || _sendingLocation) return;
    setState(() {
      _sendingLocation = true;
      _simulatorError = null;
    });
    try {
      await _dioClient.dio.delete('/api/recolectores/ubicacion/simulador');
      if (!mounted) return;
      setState(() {
        _simulationActive = false;
        _simulationPosition = null;
        _status =
            'Simulación eliminada. Se usará el último GPS real registrado.';
      });
      await _loadLocationStatus();
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _simulatorError =
            'No se pudo eliminar la simulación: ${error.message ?? 'error de conexión'}.';
      });
    } finally {
      if (mounted) setState(() => _sendingLocation = false);
    }
  }

  String _simulationScenarioLabel(String scenario) => switch (scenario) {
    'dentro' => 'dentro del campus',
    'fuera' => 'fuera del campus',
    'sin_gps' => 'GPS no disponible',
    'desactualizado' => 'ubicación desactualizada',
    _ => scenario,
  };

  String _geographicStateLabel(String state) => switch (state) {
    'dentro' => 'Operaciones habilitadas.',
    'fuera' => 'Operaciones bloqueadas.',
    'desactualizado' => 'La ubicación se considera desactualizada.',
    'sin_registro' => 'No hay coordenadas disponibles.',
    'inactivo' => 'La cuenta está inactiva.',
    _ => 'Estado geográfico: $state.',
  };

  String _formatLocationAge(DateTime date) {
    final age = DateTime.now().difference(date);
    if (age.isNegative) return 'con hora de captura futura';
    if (age.inSeconds < 60) return 'hace ${age.inSeconds} s';
    if (age.inMinutes < 60) return 'hace ${age.inMinutes} min';
    return 'hace ${age.inHours} h';
  }

  bool _isStale(DateTime? date) {
    if (date == null) return true;
    final age = DateTime.now().difference(date);
    return age > _locationFreshnessLimit || age < const Duration(seconds: -30);
  }

  DateTime? _parseDate(Object? primary, [Object? fallback]) {
    for (final value in [primary, fallback]) {
      final text = value?.toString().trim() ?? '';
      if (text.isEmpty) continue;
      final parsed = DateTime.tryParse(text);
      if (parsed != null) return parsed.toLocal();
    }
    return null;
  }

  Future<void> _loadAssignments() async {
    if (mounted) setState(() => _loadingAssignments = true);
    try {
      final response = await _dioClient.dio
          .get(DonationEndpoints.collectorAssignments)
          .timeout(const Duration(seconds: 20));
      final body = response.data;
      final rawItems = body is Map ? body['items'] : null;
      if (rawItems is! List) {
        throw const FormatException(
          'El servidor devolvió una respuesta de asignaciones no válida.',
        );
      }

      final requestedCampaign = widget.campaignId?.trim() ?? '';
      final assignments = rawItems
          .whereType<Map>()
          .map(
            (item) => _CollectorLocationAssignment.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where(
            (assignment) =>
                assignment.campaignId.isNotEmpty &&
                assignment.pointId.isNotEmpty &&
                (requestedCampaign.isEmpty ||
                    assignment.campaignId == requestedCampaign),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _assignments = assignments;
        _selectedAssignment = assignments.length == 1
            ? assignments.single
            : null;
        _loadingAssignments = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingAssignments = false;
      });
      debugPrint(
        'No se pudieron cargar puntos GPS opcionales: ${error.message}',
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingAssignments = false;
        _assignments = const [];
        _selectedAssignment = null;
      });
      debugPrint('La respuesta de puntos opcionales no es válida: $error');
    }
  }

  Future<bool> _sendLocation() async {
    if (_registeringLocation) return false;
    _registeringLocation = true;
    if (mounted) setState(() {});
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        if (mounted) {
          setState(() {
            _locationPermissionDenied = true;
            _status =
                'Se requiere permiso de ubicación para continuar. '
                'Habilítalo e inténtalo otra vez.';
          });
        }
        return false;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _locationServiceDisabled = true;
            _status = 'El servicio GPS del dispositivo está desactivado.';
          });
        }
        if (mounted) await _showLocationSettingsDialog();
        return false;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final previousFixAt = _localTrackingStatus?.lastGpsFixAt;
      if (!isFreshCollectorTrackingFix(
            capturedAt: position.timestamp,
            newerThan: previousFixAt,
          ) ||
          !isValidCollectorTrackingFix(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyMeters: position.accuracy,
            maxAccuracyMeters: maxAcceptedGpsAccuracyMeters,
          )) {
        if (mounted) {
          setState(() {
            _status =
                'Android no entregó una lectura GPS nueva y precisa. '
                'Comprueba el GPS e inténtalo otra vez.';
          });
        }
        return false;
      }
      if (!mounted) return false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmar ubicación'),
          content: Text(
            'Se registrará tu ubicación GPS actual, sin depender de campañas '
            'ni puntos de recolección.\n\n'
            'Latitud: ${position.latitude}\n'
            'Longitud: ${position.longitude}\n'
            'Precisión: ${position.accuracy.toStringAsFixed(1)} m',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirmar y registrar'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        if (mounted) {
          setState(() => _status = 'Registro cancelado; no se envió GPS.');
        }
        return false;
      }
      if (!isFreshCollectorTrackingFix(
        capturedAt: position.timestamp,
        newerThan: previousFixAt,
      )) {
        if (mounted) {
          setState(
            () => _status =
                'La lectura GPS venció durante la confirmación. Registra una nueva ubicación.',
          );
        }
        return false;
      }

      final response = await _dioClient.dio.post(
        '/api/recolectores/ubicacion',
        data: {
          'latitud': position.latitude,
          'longitud': position.longitude,
          'precisionMetros': position.accuracy,
          'capturadoEn': position.timestamp.toUtc().toIso8601String(),
        },
      );
      final body = response.data;
      final location = body is Map ? body['ubicacion'] : null;
      if (location is! Map) {
        throw const FormatException('El servidor no confirmó el registro GPS.');
      }
      final state = location['estadoGeografico']?.toString().trim() ?? '';
      if (state.isEmpty) {
        throw const FormatException(
          'El servidor no confirmó el estado del registro GPS.',
        );
      }
      final serverLatitude =
          double.tryParse(location['latitud']?.toString() ?? '') ??
          position.latitude;
      final serverLongitude =
          double.tryParse(location['longitud']?.toString() ?? '') ??
          position.longitude;
      final capturedAt =
          _parseDate(location['capturadoEn'], location['actualizadoEn']) ??
          position.timestamp.toLocal();
      if (!isValidCollectorTrackingFix(
        latitude: serverLatitude,
        longitude: serverLongitude,
        accuracyMeters: position.accuracy,
        maxAccuracyMeters: maxAcceptedGpsAccuracyMeters,
      )) {
        throw const FormatException(
          'La respuesta del servidor no contiene una ubicación confirmada válida.',
        );
      }
      final receivedAt = _parseDate(location['actualizadoEn']);

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _serverPosition = LatLng(serverLatitude, serverLongitude);
          _serverPositionUpdatedAt = capturedAt;
          _serverPositionReceivedAt = receivedAt;
          _simulationActive = false;
          _simulationPosition = null;
          _locationServiceDisabled = false;
          _locationPermissionDenied = false;
          _status = state == 'fuera'
              ? 'El servidor confirmó el registro GPS. La ubicación está fuera del área autorizada; esto no impide registrar ni actualizar el GPS.'
              : 'El servidor confirmó el registro GPS. Captura ${_formatLocationAge(capturedAt)}.';
        });
      }
      await sl<CollectorLocationTrackingService>().recordManualLocation(
        position,
      );
      await _loadTrackingStatus();
      return true;
    } on PermissionDeniedException catch (error) {
      if (mounted) {
        setState(() {
          _locationPermissionDenied = true;
          _status =
              'Se denegó el permiso de ubicación. Habilítalo en los ajustes para registrar el GPS.';
        });
      }
      debugPrint('Permiso GPS denegado al obtener ubicación: $error');
      return false;
    } on LocationServiceDisabledException catch (error) {
      if (mounted) {
        setState(() {
          _locationServiceDisabled = true;
          _status =
              'Activa la ubicación del dispositivo para registrar el GPS.';
        });
      }
      debugPrint('GPS desactivado durante el registro manual: $error');
      return false;
    } on TimeoutException catch (error) {
      if (mounted) {
        setState(
          () => _status =
              'Android no obtuvo una lectura GPS a tiempo. Se conserva la última ubicación; inténtalo otra vez.',
        );
      }
      debugPrint('Tiempo agotado al obtener GPS manualmente: $error');
      return false;
    } catch (error) {
      if (mounted) {
        final responseBody = error is DioException
            ? error.response?.data
            : null;
        final code = responseBody is Map
            ? responseBody['code']?.toString()
            : null;
        if (code == 'LOCATION_ACCURACY_INSUFFICIENT') {
          setState(() {
            _status =
                'La ubicación no tiene suficiente precisión. '
                'Activa el GPS y vuelve a intentar.';
          });
        } else if (code == 'LOCATION_CAPTURE_STALE') {
          setState(() {
            _status =
                'La lectura GPS llegó desactualizada. Obtén y confirma una nueva ubicación.';
          });
        } else {
          final message = responseBody is Map
              ? responseBody['msg']?.toString()
              : null;
          setState(
            () => _status =
                'No se pudo registrar la ubicación${message == null || message.isEmpty ? '. Revisa tu conexión e inténtalo otra vez.' : ': $message'}',
          );
        }
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _registeringLocation = false);
      } else {
        _registeringLocation = false;
      }
    }
  }

  Future<void> _checkDeviceLocation() async {
    if (!mounted) return;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      if (!enabled ||
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        if (mounted) {
          setState(() {
            _currentPosition = null;
            _locationServiceDisabled = !enabled;
            _locationPermissionDenied =
                permission == LocationPermission.denied ||
                permission == LocationPermission.deniedForever ||
                permission == LocationPermission.unableToDetermine;
            _status = !enabled
                ? 'Activa el servicio GPS cuando quieras registrar tu ubicación.'
                : 'Habilita el permiso de ubicación cuando quieras registrarla.';
          });
        }
        return;
      }
      if (mounted) {
        final alwaysPermission = defaultTargetPlatform == TargetPlatform.android
            ? await Permission.locationAlways.status
            : null;
        final batteryPermission =
            defaultTargetPlatform == TargetPlatform.android
            ? await Permission.ignoreBatteryOptimizations.status
            : null;
        setState(() {
          _locationServiceDisabled = false;
          _locationPermissionDenied = false;
          _backgroundLocationPermissionLimited =
              permission == LocationPermission.whileInUse &&
              alwaysPermission?.isGranted != true;
          _batteryOptimizationExempt = batteryPermission?.isGranted == true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currentPosition = null;
          _status = 'No se pudo comprobar el GPS. Vuelve a intentarlo.';
        });
      }
    }
  }

  Future<void> _showLocationSettingsDialog() async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activa la ubicación'),
        content: const Text(
          'Debes activar el servicio GPS del dispositivo para compartir tu ubicación.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Abrir ajustes'),
          ),
        ],
      ),
    );
    if (openSettings == true) {
      await Geolocator.openLocationSettings();
      if (mounted) await _checkDeviceLocation();
    }
  }

  Future<void> _openRequiredSettings() async {
    if (defaultTargetPlatform == TargetPlatform.android &&
        !_locationPermissionDenied) {
      final alwaysPermission = await Permission.locationAlways.status;
      if (!alwaysPermission.isGranted) {
        await Permission.locationAlways.request();
      }
      final batteryPermission =
          await Permission.ignoreBatteryOptimizations.status;
      if (!batteryPermission.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }
    }
    if (mounted) await _checkDeviceLocation();
    if (_locationPermissionDenied ||
        _backgroundLocationPermissionLimited ||
        !_batteryOptimizationExempt) {
      await Geolocator.openAppSettings();
    } else {
      await Geolocator.openLocationSettings();
    }
    if (mounted) await _checkDeviceLocation();
  }

  Future<void> _centerMapOnCurrentGps() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        if (mounted) {
          setState(() {
            _locationPermissionDenied = true;
            _status = 'Habilita el permiso GPS para centrar el mapa.';
          });
        }
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          setState(() {
            _locationServiceDisabled = true;
            _status = 'Activa el GPS para centrar el mapa en tu ubicación.';
          });
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (_isStale(position.timestamp.toLocal()) ||
          !isValidCollectorTrackingFix(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyMeters: position.accuracy,
            maxAccuracyMeters: maxAcceptedGpsAccuracyMeters,
          )) {
        throw const FormatException(
          'La lectura GPS no es reciente o no tiene precisión suficiente.',
        );
      }
      if (!mounted) return;
      final location = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = position;
        _locationPermissionDenied = false;
        _locationServiceDisabled = false;
      });
      _mapController.move(location, 17);
    } on PermissionDeniedException {
      if (mounted) {
        setState(() {
          _locationPermissionDenied = true;
          _status = 'Se denegó el permiso GPS. Puedes recuperarlo en ajustes.';
        });
      }
    } on LocationServiceDisabledException {
      if (mounted) {
        setState(() {
          _locationServiceDisabled = true;
          _status = 'Activa el GPS para centrar el mapa en tu ubicación.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _status = 'No se pudo obtener una ubicación GPS actual: $error',
        );
      }
    }
  }

  Future<void> _openNavigation(_CollectorLocationAssignment? assignment) async {
    if (assignment == null) return;
    final destination = assignment.pickupLocation != null
        ? '${assignment.pickupLocation!.latitude.toStringAsFixed(7)},'
              '${assignment.pickupLocation!.longitude.toStringAsFixed(7)}'
        : [
            assignment.address,
            assignment.pointName,
            assignment.buildingName,
            assignment.building,
          ].where((value) => value.trim().isNotEmpty).join(', ');
    if (destination.trim().isEmpty) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination='
      '${Uri.encodeComponent(destination)}&travelmode=driving',
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        setState(
          () => _status = 'No se pudo abrir la aplicación de navegación.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _status = 'No se pudo abrir la aplicación de navegación.',
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationStatusRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assignment = _selectedAssignment;
    final localTrackingStatus = _localTrackingStatus;
    final currentGpsPositionIsStale =
        _currentPosition == null ||
        _isStale(_currentPosition!.timestamp.toLocal());
    final actualPosition = currentGpsPositionIsStale
        ? _serverPosition
        : LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    final serverPositionIsStale = _isStale(_serverPositionUpdatedAt);
    return Scaffold(
      appBar: const DonatyAppBar(
        title: 'Ubicación GPS',
        subtitle: 'Verificación de ubicación del recolector',
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Seguimiento automático de ubicación',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cuando el seguimiento está habilitado, la aplicación comparte '
                      'automáticamente una ubicación GPS cada 60 segundos '
                      'sin depender de campañas. En Android se utiliza el '
                      'servicio de ubicación en primer plano; el sistema '
                      'puede retrasar ciclos si restringe el servicio o la batería.',
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Android puede limitar el seguimiento si se deniega '
                      'la ubicación en segundo plano o el fabricante restringe '
                      'la batería. Mantén activa la notificación GPS y revisa '
                      'los ajustes de batería si deja de actualizarse.',
                      style: TextStyle(fontSize: 12),
                    ),
                    if (_assignments.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<_CollectorLocationAssignment>(
                        key: ValueKey(
                          _assignments.map((item) => item.pointId).join(','),
                        ),
                        initialValue: _selectedAssignment,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Punto de recolección (opcional)',
                          border: OutlineInputBorder(),
                        ),
                        items: _assignments
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  item.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _sendingLocation || _registeringLocation
                            ? null
                            : (value) => setState(() {
                                _selectedAssignment = value;
                                if (value != null) {
                                  _status =
                                      'Punto de referencia seleccionado. '
                                      'No condiciona el registro ni el seguimiento GPS.';
                                }
                              }),
                      ),
                    ],
                    if (assignment != null) ...[
                      Text(
                        'Fecha de asignación: '
                        '${formatCollectorAssignmentDate(assignment.fechaAsignacion)}',
                      ),
                      const SizedBox(height: 12),
                      if (assignment.address.isNotEmpty)
                        Text('Dirección: ${assignment.address}'),
                      if (assignment.references.isNotEmpty)
                        Text('Referencia: ${assignment.references}'),
                    ],
                    const SizedBox(height: 12),
                    EpnGeofenceMap(
                      controller: _mapController,
                      location: gpsSimulatorEnabled && _simulationActive
                          ? _simulationPosition
                          : actualPosition,
                      locationIsSimulated:
                          gpsSimulatorEnabled && _simulationActive,
                      realLocation:
                          gpsSimulatorEnabled &&
                              _simulationActive &&
                              actualPosition != null
                          ? actualPosition
                          : null,
                      pickupLocation: assignment?.pickupLocation,
                      pickupLocationLabel:
                          assignment?.pointName.isNotEmpty == true
                          ? assignment!.pointName
                          : 'Punto de recolección asignado',
                      fitLocations: true,
                      interactive: true,
                      markerLabel: gpsSimulatorEnabled && _simulationActive
                          ? 'Ubicación simulada (no es GPS real)'
                          : serverPositionIsStale && currentGpsPositionIsStale
                          ? 'Última ubicación conocida (desactualizada)'
                          : 'Mi ubicación GPS',
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _centerMapOnCurrentGps,
                            icon: const Icon(Icons.my_location),
                            label: const Text('Centrar en mi ubicación'),
                          ),
                          if (assignment != null)
                            FilledButton.icon(
                              onPressed: () => _openNavigation(assignment),
                              icon: const Icon(Icons.directions),
                              label: const Text('Abrir navegación'),
                            ),
                        ],
                      ),
                    ),
                    if (gpsSimulatorEnabled && _simulationActive) ...[
                      const SizedBox(height: 8),
                      const Chip(
                        avatar: Icon(Icons.science_outlined),
                        label: Text(
                          'SIMULACIÓN DE DESARROLLO · no es GPS real',
                        ),
                      ),
                    ],
                    if (_serverPositionUpdatedAt != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Captura GPS más reciente registrada en el servidor: '
                        '${_formatLocationAge(_serverPositionUpdatedAt!)}'
                        '${serverPositionIsStale ? ' (desactualizada; no es actual).' : '.'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (_serverPositionReceivedAt != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Último registro recibido por el servidor: '
                        '${_formatLocationAge(_serverPositionReceivedAt!)}.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (localTrackingStatus?.lastGpsFixAt != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Hora de medición del último fix GPS: '
                        '${_formatLocationAge(localTrackingStatus!.lastGpsFixAt!)}.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (localTrackingStatus?.lastGpsReadAt != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Última lectura GPS obtenida por esta app: '
                        '${_formatLocationAge(localTrackingStatus!.lastGpsReadAt!)}'
                        '${localTrackingStatus.lastGpsAccuracyMeters == null ? '' : ' (precisión ±${localTrackingStatus.lastGpsAccuracyMeters!.toStringAsFixed(0)} m).'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (localTrackingStatus?.lastLocationSentAt != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Último envío GPS confirmado por la app: '
                        '${_formatLocationAge(localTrackingStatus!.lastLocationSentAt!)}.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (localTrackingStatus?.lastTrackingError != null &&
                        !_simulationActive) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Último error GPS (${_formatLocationAge(localTrackingStatus!.lastTrackingErrorAt ?? DateTime.now())}): '
                        '${localTrackingStatus.lastTrackingError}. Se reintentará en el siguiente ciclo.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    if (defaultTargetPlatform == TargetPlatform.android &&
                        _backgroundTrackingRunning != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _backgroundTrackingRunning! &&
                                localTrackingStatus?.lastGpsReadAt == null
                            ? 'Servicio GPS de Android activo; todavía no hay una lectura GPS.'
                            : _backgroundTrackingRunning! &&
                                  localTrackingStatus?.lastGpsReadAt != null &&
                                  DateTime.now().difference(
                                        localTrackingStatus!.lastGpsReadAt!,
                                      ) >
                                      _locationFreshnessLimit
                            ? 'Servicio Android activo, pero no hay una lectura GPS reciente.'
                            : _backgroundTrackingRunning!
                            ? 'Servicio GPS de Android: activo.'
                            : 'Servicio GPS de Android: inactivo; '
                                  'el supervisor volverá a intentarlo.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    if (_backgroundLocationPermissionLimited) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'El permiso está limitado a cuando la app está '
                        'en uso. Para mayor continuidad si Android detiene '
                        'el servicio, habilita “Permitir siempre” en ajustes.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                    if (defaultTargetPlatform == TargetPlatform.android &&
                        !_batteryOptimizationExempt) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Para ayudar a cumplir el envío cada 5 minutos, '
                        'desactiva la optimización de batería para Donaty. '
                        'Android o el fabricante pueden limitar el GPS.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                    if ((localTrackingStatus?.lastGpsAccuracyMeters ?? 0) >
                        maxAcceptedGpsAccuracyMeters) ...[
                      const SizedBox(height: 4),
                      Text(
                        'La última lectura local excede la precisión '
                        'permitida (±${localTrackingStatus!.lastGpsAccuracyMeters!.toStringAsFixed(0)} m) y no se envía al servidor.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text(
                      'El mapa muestra el polígono geográfico de la EPN. '
                      'Puedes explorar el mapa sin cambiar el seguimiento GPS.',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Text(_status),
                    if (_locationServiceDisabled ||
                        _locationPermissionDenied ||
                        _backgroundLocationPermissionLimited ||
                        (defaultTargetPlatform == TargetPlatform.android &&
                            !_batteryOptimizationExempt))
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: _openRequiredSettings,
                          icon: const Icon(Icons.settings_outlined),
                          label: Text(
                            _locationPermissionDenied
                                ? 'Abrir ajustes de la aplicación'
                                : _locationServiceDisabled
                                ? 'Abrir ajustes de ubicación'
                                : 'Permitir siempre y revisar batería',
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _registeringLocation ? null : _sendLocation,
                      icon: _registeringLocation
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: const Text('Registrar ubicación actual'),
                    ),
                    if (gpsSimulatorEnabled) ...[
                      const SizedBox(height: 18),
                      const Divider(),
                      const Text(
                        'Simulación GPS (solo desarrollo)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Prueba estados desde este teléfono. Las coordenadas '
                        'se guardan en un registro separado, marcado como '
                        'simulación, y nunca sustituyen el GPS real.',
                        style: TextStyle(fontSize: 12),
                      ),
                      if (_simulatorLoading)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (!_simulatorAvailable)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _simulatorError ??
                                'No disponible. Actívalo solo en el entorno de pruebas.',
                            style: const TextStyle(color: Colors.deepOrange),
                          ),
                        )
                      else ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedSimulationScenario,
                          decoration: const InputDecoration(
                            labelText: 'Escenario de prueba',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'dentro',
                              child: Text('Dentro del campus'),
                            ),
                            DropdownMenuItem(
                              value: 'fuera',
                              child: Text('Fuera del campus'),
                            ),
                            DropdownMenuItem(
                              value: 'sin_gps',
                              child: Text('GPS no disponible'),
                            ),
                            DropdownMenuItem(
                              value: 'desactualizado',
                              child: Text('Ubicación desactualizada'),
                            ),
                          ],
                          onChanged: _sendingLocation
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(
                                      () => _selectedSimulationScenario = value,
                                    );
                                  }
                                },
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed:
                              assignment == null ||
                                  _sendingLocation ||
                                  _registeringLocation ||
                                  _loadingAssignments
                              ? null
                              : _applyLocationScenario,
                          icon: const Icon(Icons.science_outlined),
                          label: const Text('Simular escenario'),
                        ),
                        if (_simulationActive)
                          TextButton.icon(
                            onPressed: _sendingLocation
                                ? null
                                : _clearLocationSimulation,
                            icon: const Icon(Icons.restart_alt),
                            label: const Text(
                              'Limpiar simulación y volver a GPS real',
                            ),
                          ),
                        if (_simulatorError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _simulatorError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ],
                    if (_assignments.isEmpty) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loadAssignments,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Volver a consultar asignaciones'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
