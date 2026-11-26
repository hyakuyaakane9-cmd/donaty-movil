import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:donaty_movil/core/config/app_environment.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';
import 'package:donaty_movil/core/constants/donation_endpoints.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'collector_location_tracking_policy.dart';

const _trackingNotificationId = 7304;
const _trackingApiBaseUrlKey = 'collector_location_api_base_url';
const _trackingStatusStorageKey = 'collector_location_tracking_status';
const _trackingStateRefreshInterval = Duration(seconds: 15);
const _locationUpdateInterval = collectorLocationUpdateInterval;
const _locationRequestTimeout = Duration(seconds: 25);
const _locationUpdatePath = '/api/recolectores/ubicacion';

class CollectorLocationTrackingStatus {
  final String campaignId;
  final String pointId;
  final DateTime? lastGpsFixAt;
  final DateTime? lastGpsReadAt;
  final DateTime? lastLocationSentAt;
  final double? lastGpsAccuracyMeters;
  final DateTime? lastTrackingErrorAt;
  final String? lastTrackingError;

  const CollectorLocationTrackingStatus({
    this.campaignId = '',
    this.pointId = '',
    this.lastGpsFixAt,
    this.lastGpsReadAt,
    this.lastLocationSentAt,
    this.lastGpsAccuracyMeters,
    this.lastTrackingErrorAt,
    this.lastTrackingError,
  });

  factory CollectorLocationTrackingStatus.fromJson(Map<dynamic, dynamic> json) {
    DateTime? date(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '')?.toLocal();
    final accuracy = double.tryParse(
      json['lastGpsAccuracyMeters']?.toString() ?? '',
    );
    return CollectorLocationTrackingStatus(
      campaignId: json['campaignId']?.toString() ?? '',
      pointId: json['pointId']?.toString() ?? '',
      lastGpsFixAt: date('lastGpsFixAt'),
      lastGpsReadAt: date('lastGpsReadAt'),
      lastLocationSentAt: date('lastLocationSentAt'),
      lastGpsAccuracyMeters: accuracy?.isFinite == true ? accuracy : null,
      lastTrackingErrorAt: date('lastTrackingErrorAt'),
      lastTrackingError: json['lastTrackingError']?.toString(),
    );
  }
}

class _TrackingStatusRecorder {
  final FlutterSecureStorage storage;
  Map<String, dynamic> _values = {};
  bool _loaded = false;
  Future<void> _writeQueue = Future<void>.value();

  _TrackingStatusRecorder(this.storage);

  Future<void> recordFix(Position position) => _serialize(() async {
    try {
      await _load();
      _values['campaignId'] = '';
      _values['pointId'] = '';
      _values['lastGpsFixAt'] = position.timestamp.toUtc().toIso8601String();
      _values['lastGpsReadAt'] = DateTime.now().toUtc().toIso8601String();
      _values['lastGpsAccuracyMeters'] = position.accuracy;
      await _persist();
    } catch (error, stackTrace) {
      debugPrint('No se pudo persistir la lectura GPS local: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  });

  Future<void> recordSent() => _serialize(() async {
    try {
      await _load();
      _values['campaignId'] = '';
      _values['pointId'] = '';
      _values['lastLocationSentAt'] = DateTime.now().toUtc().toIso8601String();
      _values.remove('lastTrackingError');
      _values.remove('lastTrackingErrorAt');
      await _persist();
    } catch (error, stackTrace) {
      debugPrint('No se pudo persistir la última ubicación enviada: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  });

  Future<void> recordError(String message) => _serialize(() async {
    try {
      await _load();
      _values['lastTrackingError'] = message;
      _values['lastTrackingErrorAt'] = DateTime.now().toUtc().toIso8601String();
      await _persist();
    } catch (error, stackTrace) {
      debugPrint('No se pudo persistir el error del seguimiento GPS: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  });

  Future<void> _serialize(Future<void> Function() action) {
    final next = _writeQueue.then((_) => action());
    _writeQueue = next.catchError((Object error, StackTrace stackTrace) {
      debugPrint('Error en la cola del estado GPS: $error');
    });
    return next;
  }

  Future<void> _load() async {
    if (_loaded) return;
    final raw = await storage.read(key: _trackingStatusStorageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) _values = Map<String, dynamic>.from(decoded);
    }
    _loaded = true;
  }

  Future<DateTime?> lastGpsFixAt() async {
    await _load();
    return DateTime.tryParse(_values['lastGpsFixAt']?.toString() ?? '');
  }

  Future<void> _persist() async {
    await storage.write(
      key: _trackingStatusStorageKey,
      value: jsonEncode(_values),
    );
  }
}

Future<void> configureCollectorLocationBackgroundService() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  final configured = await FlutterBackgroundService().configure(
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: collectorLocationServiceOnStart,
    ),
    androidConfiguration: AndroidConfiguration(
      onStart: collectorLocationServiceOnStart,
      autoStart: false,
      autoStartOnBoot: false,
      isForegroundMode: true,
      initialNotificationTitle: 'Seguimiento de ubicación',
      initialNotificationContent: 'Preparando el GPS del recolector',
      foregroundServiceNotificationId: _trackingNotificationId,
      foregroundServiceTypes: const [AndroidForegroundType.location],
    ),
  );
  if (!configured) {
    throw StateError('No se pudo configurar el servicio Android de ubicación.');
  }
}

class CollectorLocationTrackingService {
  final DioClient _dioClient;
  final FlutterBackgroundService _backgroundService =
      FlutterBackgroundService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Timer? _supervisor;
  Timer? _foregroundLocationTimer;
  bool _syncing = false;
  bool _permissionRequested = false;
  bool _backgroundPermissionRequested = false;
  bool _foregroundCycleRunning = false;
  DateTime? _lastForegroundFixAt;
  final _trackingStatus = _TrackingStatusRecorder(const FlutterSecureStorage());

  CollectorLocationTrackingService(this._dioClient);

  Future<CollectorLocationTrackingStatus?> readTrackingStatus() async {
    final raw = await _secureStorage.read(key: _trackingStatusStorageKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('El estado local del GPS no es válido.');
    }
    return CollectorLocationTrackingStatus.fromJson(decoded);
  }

  Future<bool> isBackgroundServiceRunning() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    return _backgroundService.isRunning();
  }

  Future<void> start() async {
    _supervisor ??= Timer.periodic(
      _trackingStateRefreshInterval,
      (_) => unawaited(_synchronize()),
    );
    await _synchronize();
  }

  Future<void> stop() async {
    _supervisor?.cancel();
    _supervisor = null;
    _stopForegroundLocationCycles();
    if (defaultTargetPlatform == TargetPlatform.android &&
        await _backgroundService.isRunning()) {
      _backgroundService.invoke('stop');
    }
  }

  Future<void> _synchronize() async {
    if (_syncing) return;
    _syncing = true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android &&
          await _backgroundService.isRunning()) {
        return;
      }
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint(
          'Seguimiento GPS pausado: el servicio de ubicación está desactivado.',
        );
        _stopForegroundLocationCycles();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && !_permissionRequested) {
        _permissionRequested = true;
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        debugPrint(
          'Seguimiento GPS pausado: falta permiso de ubicación del dispositivo.',
        );
        _stopForegroundLocationCycles();
        return;
      }

      if (permission == LocationPermission.whileInUse &&
          !_backgroundPermissionRequested) {
        _backgroundPermissionRequested = true;
        final backgroundPermission = await Permission.locationAlways.request();
        if (backgroundPermission.isGranted) {
          permission = LocationPermission.always;
        } else {
          debugPrint(
            'El seguimiento GPS puede limitarse en segundo plano: falta '
            'Permitir siempre.',
          );
        }
      }

      final response = await _dioClient.dio.get(
        DonationEndpoints.collectorAssignments,
      );
      if (parseCollectorTrackingAssignments(response.data).isEmpty) {
        debugPrint(
          'Seguimiento GPS pausado: no hay campañas activas asignadas.',
        );
        _stopForegroundLocationCycles();
        return;
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        await _secureStorage.write(
          key: _trackingApiBaseUrlKey,
          value: ApiConstants.baseUrl,
        );
        try {
          if (!await _backgroundService.isRunning()) {
            final started = await _backgroundService.startService();
            if (!started) {
              debugPrint(
                'No se pudo iniciar el servicio Android de seguimiento GPS; '
                'se usará el seguimiento en primer plano.',
              );
              await _startForegroundTracking();
              return;
            }
          }
          _stopForegroundLocationCycles();
          debugPrint(
            'Servicio GPS de Android activo; ciclo objetivo: 5 minutos.',
          );
        } on PlatformException catch (error) {
          debugPrint(
            'No se pudo iniciar el servicio Android de seguimiento GPS: '
            '${error.message}. Se usará el seguimiento en primer plano.',
          );
          await _startForegroundTracking();
        }
      } else {
        await _startForegroundTracking();
      }
    } on PlatformException catch (error) {
      debugPrint('No se pudo iniciar el seguimiento GPS: ${error.message}');
    } catch (error, stackTrace) {
      debugPrint('Error inesperado en el supervisor GPS: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _syncing = false;
    }
  }

  void _stopForegroundLocationCycles() {
    _foregroundLocationTimer?.cancel();
    _foregroundLocationTimer = null;
    _lastForegroundFixAt = null;
  }

  Future<void> _startForegroundTracking() async {
    if (_foregroundLocationTimer != null) return;
    _stopForegroundLocationCycles();
    _lastForegroundFixAt = await _trackingStatus.lastGpsFixAt();
    unawaited(_runForegroundLocationCycle());
    _foregroundLocationTimer = Timer.periodic(
      _locationUpdateInterval,
      (_) => unawaited(_runForegroundLocationCycle()),
    );
  }

  Future<void> _runForegroundLocationCycle() async {
    if (_foregroundCycleRunning) return;
    _foregroundCycleRunning = true;
    try {
      final position = await _getFreshCurrentPosition(
        newerThan: _lastForegroundFixAt,
      );
      _lastForegroundFixAt = position.timestamp;
      await _trackingStatus.recordFix(position);
      if (!isValidCollectorTrackingFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
      )) {
        await _trackingStatus.recordError(
          'Precisión GPS insuficiente para registrar la ubicación.',
        );
        debugPrint(
          'Lectura GPS obtenida, pero no enviada: precisión '
          '±${position.accuracy.toStringAsFixed(0)} m; el límite es 50 m.',
        );
        return;
      }
      final response = await _dioClient.dio.post(
        _locationUpdatePath,
        data: _locationPayload(position),
        options: Options(
          sendTimeout: _locationRequestTimeout,
          receiveTimeout: _locationRequestTimeout,
        ),
      );
      if (!_hasLocationRegistrationConfirmation(response.data)) {
        throw const FormatException(
          'El servidor no confirmó el registro GPS automático.',
        );
      }
      await _trackingStatus.recordSent();
    } on TimeoutException catch (error) {
      debugPrint('Tiempo agotado al obtener una lectura GPS: $error');
      await _trackingStatus.recordError('Tiempo agotado al obtener GPS.');
    } on LocationServiceDisabledException catch (error) {
      debugPrint('No se pudo obtener GPS: servicio desactivado: $error');
      await _trackingStatus.recordError('El servicio GPS está desactivado.');
    } on PermissionDeniedException catch (error) {
      debugPrint('No se pudo obtener GPS: permiso denegado: $error');
      await _trackingStatus.recordError('Permiso de ubicación denegado.');
    } on DioException catch (error) {
      debugPrint(
        'No se pudo enviar la ubicación; el siguiente ciclo reintentará: '
        '${error.message ?? error.type.name}.',
      );
      await _trackingStatus.recordError(
        'El servidor no confirmó el registro GPS (${error.response?.statusCode ?? 'sin conexión'}).',
      );
    } catch (error, stackTrace) {
      debugPrint('Error en el ciclo GPS automático: $error');
      debugPrintStack(stackTrace: stackTrace);
      await _trackingStatus.recordError(
        'Error inesperado durante el ciclo GPS.',
      );
    } finally {
      _foregroundCycleRunning = false;
    }
  }

  Future<void> recordManualLocation(Position position) async {
    await _trackingStatus.recordFix(position);
    await _trackingStatus.recordSent();
  }
}

Future<Position> _getFreshCurrentPosition({DateTime? newerThan}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError('El servicio GPS está desactivado.');
  }
  final permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever ||
      permission == LocationPermission.unableToDetermine) {
    throw StateError('No hay permiso de ubicación suficiente.');
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: _locationRequestTimeout,
    ),
  );
  if (!isFreshCollectorTrackingFix(
    capturedAt: position.timestamp,
    newerThan: newerThan,
  )) {
    throw StateError(
      'Android devolvió un fix GPS antiguo o repetido; no se registró.',
    );
  }
  return position;
}

@pragma('vm:entry-point')
void collectorLocationServiceOnStart(ServiceInstance service) {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  unawaited(
    _runBackgroundLocationTracking(service).catchError((
      Object error,
      StackTrace stackTrace,
    ) async {
      debugPrint('Falló el servicio GPS en segundo plano: $error');
      debugPrintStack(stackTrace: stackTrace);
      await service.stopSelf();
    }),
  );
}

Future<void> _runBackgroundLocationTracking(ServiceInstance service) async {
  final secureStorage = const FlutterSecureStorage();
  final trackingStatus = _TrackingStatusRecorder(secureStorage);
  final tokenStorage = TokenStorage(secureStorage);
  final apiBaseUrl = await secureStorage.read(key: _trackingApiBaseUrlKey);
  if (apiBaseUrl == null || apiBaseUrl.trim().isEmpty) {
    debugPrint('Seguimiento GPS en segundo plano: falta la URL de API.');
    await service.stopSelf();
    return;
  }

  final api = _BackgroundLocationApi(
    baseUrl: apiBaseUrl,
    tokenStorage: tokenStorage,
  );
  Timer? locationCycleTimer;
  Timer? stateRefreshTimer;
  bool refreshingState = false;
  bool locationCycleRunning = false;
  DateTime? lastAutomaticFixAt;
  DateTime? lastGpsWarningAt;
  bool simulatedLocationActive = false;
  var stopped = false;

  Future<void> notifyGpsWarning(String message) async {
    final now = DateTime.now();
    if (lastGpsWarningAt != null &&
        now.difference(lastGpsWarningAt!) < const Duration(seconds: 15)) {
      return;
    }
    lastGpsWarningAt = now;
    await _updateTrackingNotification(service, message);
  }

  Future<void> stopTracking() async {
    if (stopped) return;
    stopped = true;
    stateRefreshTimer?.cancel();
    locationCycleTimer?.cancel();
    locationCycleTimer = null;
    service.stopSelf();
  }

  Future<void> runLocationCycle() async {
    if (stopped || locationCycleRunning || simulatedLocationActive) {
      return;
    }
    locationCycleRunning = true;
    try {
      final position = await _getFreshCurrentPosition(
        newerThan: lastAutomaticFixAt,
      );
      if (stopped || simulatedLocationActive) return;
      lastAutomaticFixAt = position.timestamp;
      await trackingStatus.recordFix(position);
      if (!isValidCollectorTrackingFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
      )) {
        await trackingStatus.recordError(
          'Precisión GPS insuficiente para registrar la ubicación.',
        );
        await notifyGpsWarning(
          'GPS impreciso (±${position.accuracy.toStringAsFixed(0)} m); '
          'se requiere una precisión de 50 m o mejor.',
        );
        return;
      }
      final response = await api.post(
        _locationUpdatePath,
        data: _locationPayload(position),
      );
      if (!_hasLocationRegistrationConfirmation(response)) {
        throw const FormatException(
          'El servidor no confirmó el registro GPS automático.',
        );
      }
      await trackingStatus.recordSent();
      await _updateTrackingNotification(
        service,
        'Seguimiento GPS activo · último registro confirmado ahora',
      );
    } on DioException catch (error) {
      debugPrint(
        'No se pudo enviar la ubicación GPS; se reintentará en el siguiente '
        'ciclo: ${error.message ?? error.type.name}.',
      );
      if (gpsSimulatorEnabled &&
          error.response?.statusCode == 409 &&
          error.response?.data is Map &&
          error.response?.data['code'] == 'LOCATION_SIMULATION_ACTIVE') {
        simulatedLocationActive = true;
        locationCycleTimer?.cancel();
        locationCycleTimer = null;
        await _updateTrackingNotification(
          service,
          'GPS real en pausa: hay una simulación activa',
        );
      } else if (error.response == null) {
        await notifyGpsWarning(
          'Sin conexión con el servidor; se conserva la última ubicación y '
          'se reintentará en el siguiente ciclo.',
        );
      }
      await trackingStatus.recordError(
        'El servidor no confirmó el registro GPS (${error.response?.statusCode ?? 'sin conexión'}).',
      );
    } on TimeoutException catch (error) {
      debugPrint('No se pudo obtener ubicación en este ciclo: $error');
      await trackingStatus.recordError('Tiempo agotado al obtener GPS.');
      await notifyGpsWarning(
        'No se obtuvo una lectura GPS a tiempo; se reintentará en 5 minutos.',
      );
    } on StateError catch (error) {
      debugPrint('Ciclo GPS omitido: $error');
      await trackingStatus.recordError(error.message);
      await notifyGpsWarning(
        'Seguimiento GPS pausado: $error. Se volverá a comprobar el permiso y '
        'el GPS.',
      );
    } catch (error, stackTrace) {
      debugPrint('Error inesperado en el ciclo GPS en segundo plano: $error');
      debugPrintStack(stackTrace: stackTrace);
      final message = error is FormatException
          ? error.message
          : 'Error inesperado durante el ciclo GPS.';
      await trackingStatus.recordError(message);
      await notifyGpsWarning(
        'No se pudo registrar la ubicación; se reintentará en 5 minutos.',
      );
    } finally {
      locationCycleRunning = false;
    }
  }

  Future<void> refreshTrackingState() async {
    if (refreshingState || stopped) return;
    refreshingState = true;
    try {
      if (gpsSimulatorEnabled) {
        try {
          final status = await api.get(_locationUpdatePath);
          simulatedLocationActive = status is Map && status['simulada'] == true;
        } on DioException catch (error) {
          debugPrint(
            'No se pudo consultar el estado de simulación GPS: '
            '${error.message ?? error.type.name}.',
          );
        }
      }

      if (simulatedLocationActive) {
        locationCycleTimer?.cancel();
        locationCycleTimer = null;
        await _updateTrackingNotification(
          service,
          'GPS real en pausa: hay una simulación activa',
        );
        return;
      }

      final assignmentResponse = await api.get(
        DonationEndpoints.collectorAssignments,
      );
      if (parseCollectorTrackingAssignments(assignmentResponse).isEmpty) {
        locationCycleTimer?.cancel();
        locationCycleTimer = null;
        await _updateTrackingNotification(
          service,
          'Seguimiento GPS pausado: no hay campañas activas asignadas',
        );
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      if (!serviceEnabled ||
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        locationCycleTimer?.cancel();
        locationCycleTimer = null;
        await _updateTrackingNotification(
          service,
          serviceEnabled
              ? 'GPS en pausa: falta el permiso de ubicación'
              : 'GPS en pausa: activa la ubicación del dispositivo',
        );
        return;
      }

      simulatedLocationActive = false;
      if (locationCycleTimer == null) {
        lastAutomaticFixAt = await trackingStatus.lastGpsFixAt();
        unawaited(runLocationCycle());
        locationCycleTimer = Timer.periodic(
          _locationUpdateInterval,
          (_) => unawaited(runLocationCycle()),
        );
      }
      await _updateTrackingNotification(
        service,
        permission == LocationPermission.whileInUse
            ? 'GPS activo cada 5 min; Android puede limitarlo en segundo plano '
                  'porque el permiso es solo durante el uso.'
            : 'Seguimiento GPS activo; ciclo de actualización: 5 min.',
      );
    } on DioException catch (error) {
      debugPrint(
        'No se pudo comprobar el estado del servicio GPS en segundo plano: '
        '${error.message ?? error.type.name}.',
      );
      await _updateTrackingNotification(
        service,
        'No se pudo verificar el servicio GPS; se reintentará.',
      );
    } on FormatException catch (error) {
      debugPrint(
        'Respuesta inválida del estado GPS en segundo plano: '
        '${error.message}',
      );
    } finally {
      refreshingState = false;
    }
  }

  service.on('stop').listen((_) => unawaited(stopTracking()));
  await _updateTrackingNotification(
    service,
    'Comprobando permiso y GPS del dispositivo',
  );
  await refreshTrackingState();
  if (!stopped) {
    stateRefreshTimer = Timer.periodic(
      _trackingStateRefreshInterval,
      (_) => unawaited(refreshTrackingState()),
    );
  }
}

Map<String, dynamic> _locationPayload(Position position) => {
  'origenSeguimiento': 'automatico',
  'latitud': position.latitude,
  'longitud': position.longitude,
  'precisionMetros': position.accuracy,
  'capturadoEn': position.timestamp.toUtc().toIso8601String(),
};

bool _hasLocationRegistrationConfirmation(dynamic response) {
  if (response is! Map || response['ubicacion'] is! Map) return false;
  final location = response['ubicacion'] as Map;
  return location['estadoGeografico']?.toString().trim().isNotEmpty == true;
}

Future<void> _updateTrackingNotification(
  ServiceInstance service,
  String message,
) async {
  if (service is AndroidServiceInstance) {
    await service.setForegroundNotificationInfo(
      title: 'Seguimiento de ubicación',
      content: message,
    );
  }
}

class _BackgroundLocationApi {
  final String baseUrl;
  final TokenStorage tokenStorage;
  final Dio _dio;

  _BackgroundLocationApi({required this.baseUrl, required this.tokenStorage})
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: const {'Content-Type': 'application/json'},
        ),
      );

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, {required Object data}) =>
      _request('POST', path, data: data);

  Future<dynamic> _request(String method, String path, {Object? data}) async {
    var token = await tokenStorage.read();
    if (token == null || token.trim().isEmpty) {
      throw StateError('No hay una sesión disponible para enviar el GPS.');
    }
    try {
      return await _send(method, path, token, data: data);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      token = await _refreshToken(token);
      return _send(method, path, token, data: data);
    }
  }

  Future<dynamic> _send(
    String method,
    String path,
    String token, {
    Object? data,
  }) async {
    final response = await _dio.request<dynamic>(
      path,
      data: data,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    return response.data;
  }

  Future<String> _refreshToken(String rejectedAccessToken) async {
    final refreshToken = await tokenStorage.readRefreshToken();
    final role = await tokenStorage.readRole();
    if (refreshToken == null || refreshToken.isEmpty || role == null) {
      throw StateError('No hay un refresh token para renovar la sesión GPS.');
    }

    try {
      final response =
          await Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const {'Content-Type': 'application/json'},
            ),
          ).post<dynamic>(
            ApiConstants.refreshPathFor(role),
            data: {'refreshToken': refreshToken},
          );
      final root = response.data is Map && response.data['data'] is Map
          ? Map<dynamic, dynamic>.from(response.data['data'] as Map)
          : response.data is Map
          ? Map<dynamic, dynamic>.from(response.data as Map)
          : const <dynamic, dynamic>{};
      final nextAccessToken = root['token']?.toString() ?? '';
      final nextRefreshToken = root['refreshToken']?.toString() ?? '';
      if (nextAccessToken.isEmpty || nextRefreshToken.isEmpty) {
        throw const FormatException(
          'Respuesta incompleta al renovar la sesión GPS.',
        );
      }
      await tokenStorage.saveSession(
        token: nextAccessToken,
        refreshToken: nextRefreshToken,
        role: root['rol']?.toString() ?? role,
      );
      return nextAccessToken;
    } on DioException {
      final latestAccessToken = await tokenStorage.read();
      if (latestAccessToken != null &&
          latestAccessToken.isNotEmpty &&
          latestAccessToken != rejectedAccessToken) {
        return latestAccessToken;
      }
      rethrow;
    }
  }
}
