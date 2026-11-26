import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/core/storage/offline_store.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';

class OfflineSyncState {
  final bool connected;
  final bool syncing;
  final int pendingOperations;
  final String error;
  final DateTime? lastSuccessfulSync;

  const OfflineSyncState({
    this.connected = true,
    this.syncing = false,
    this.pendingOperations = 0,
    this.error = '',
    this.lastSuccessfulSync,
  });

  bool get showIndicator =>
      !connected || syncing || pendingOperations > 0 || error.isNotEmpty;
}

Dio _createDio(BaseOptions options) => Dio(options);

class DioClient {
  static const _authRetryKey = 'auth_retry_done';
  static const _offlinePayloadKey = 'offlinePayload';

  final Dio dio;
  final Dio Function(BaseOptions) _dioFactory;
  final TokenStorage _tokenStorage;
  final OfflineStore _offlineStore;
  final ValueNotifier<OfflineSyncState> offlineState = ValueNotifier(
    const OfflineSyncState(),
  );
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Future<String>? _refreshFuture;
  Future<void>? _syncFuture;

  DioClient(
    this._tokenStorage, {
    OfflineStore? offlineStore,
    Dio Function(BaseOptions)? dioFactory,
  }) : _dioFactory = dioFactory ?? _createDio,
       _offlineStore =
           offlineStore ?? OfflineStore(const FlutterSecureStorage()),
       dio = (dioFactory ?? _createDio)(
         BaseOptions(
           baseUrl: ApiConstants.baseUrl,
           connectTimeout: const Duration(seconds: 15),
           sendTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 75),
           headers: {'Content-Type': 'application/json'},
         ),
       ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.read();
          if (token != null && token.trim().isNotEmpty) {
            options.headers['Authorization'] = 'Bearer ${token.trim()}';
          }
          final connected = await _checkConnectivity();
          if (!connected) {
            if (options.method.toUpperCase() == 'GET') {
              await _serveCachedGet(options, handler);
              return;
            }
            if (_supportsOfflineQueue(options)) {
              await _queueOfflineRequest(options, handler);
              return;
            }
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
                message:
                    'Esta operación necesita conexión y no se guardó localmente.',
              ),
            );
            return;
          }
          if (_supportsOfflineQueue(options)) {
            options.headers.putIfAbsent(
              'Idempotency-Key',
              _offlineStore.newOperationId,
            );
          }
          handler.next(options);
        },
        onResponse: (response, handler) async {
          if (response.requestOptions.method.toUpperCase() == 'GET') {
            await _cacheSuccessfulGet(response);
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          if (_supportsOfflineQueue(request) &&
              request.extra['offlineSyncOperation'] != true &&
              request.extra['offlineQueued'] != true &&
              _isConnectionFailure(error)) {
            try {
              await _persistOfflineRequest(request);
              request.extra['offlineQueued'] = true;
              await _refreshOfflineState();
              handler.reject(
                DioException(
                  requestOptions: request,
                  type: DioExceptionType.unknown,
                  error: const OfflineOperationQueued(),
                ),
              );
            } catch (queueError, stackTrace) {
              debugPrint(
                'No se pudo guardar la operación pendiente: $queueError',
              );
              debugPrintStack(stackTrace: stackTrace);
              handler.next(error);
            }
            return;
          }
          if (!_canRefresh(error)) {
            handler.next(error);
            return;
          }

          try {
            final token = await _refreshAccessToken();
            request.headers['Authorization'] = 'Bearer ${token.trim()}';
            request.extra[_authRetryKey] = true;
            handler.resolve(await dio.fetch<Object?>(request));
          } on DioException catch (refreshError) {
            final code = refreshError.response?.statusCode;
            if (code == 400 || code == 401 || code == 403) {
              await _tokenStorage.clear();
            }
            handler.next(error);
          } on StateError {
            await _tokenStorage.clear();
            handler.next(error);
          } on FormatException {
            await _tokenStorage.clear();
            handler.next(error);
          } catch (_) {
            handler.next(error);
          }
        },
      ),
    );

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (results) {
        final previous = offlineState.value;
        final connected = _hasConnection(results);
        offlineState.value = OfflineSyncState(
          connected: connected,
          syncing: previous.syncing,
          pendingOperations: previous.pendingOperations,
          error: previous.error,
          lastSuccessfulSync: previous.lastSuccessfulSync,
        );
        if (connected) unawaited(syncPendingOperations());
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('No se pudo detectar el estado de conexión: $error');
        debugPrintStack(stackTrace: stackTrace);
        offlineState.value = OfflineSyncState(
          connected: false,
          pendingOperations: offlineState.value.pendingOperations,
          error: offlineState.value.error,
          lastSuccessfulSync: offlineState.value.lastSuccessfulSync,
        );
      },
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          requestHeader: false,
          responseHeader: false,
        ),
      );
    }
  }

  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    offlineState.dispose();
    dio.close(force: true);
  }

  Future<bool> _checkConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final connected = _hasConnection(results);
      if (offlineState.value.connected != connected) {
        final previous = offlineState.value;
        offlineState.value = OfflineSyncState(
          connected: connected,
          syncing: previous.syncing,
          pendingOperations: previous.pendingOperations,
          error: previous.error,
          lastSuccessfulSync: previous.lastSuccessfulSync,
        );
      }
      return connected;
    } catch (error, stackTrace) {
      debugPrint('No se pudo comprobar la conexión: $error');
      debugPrintStack(stackTrace: stackTrace);
      return true;
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  bool _supportsOfflineQueue(RequestOptions options) {
    final method = options.method.toUpperCase();
    final path = options.uri.path;
    if (method == 'POST' &&
        (path == '/api/donacion' ||
            path == '/api/donacion/registrar-por-recolector' ||
            RegExp(r'^/api/donacion/[^/]+/evidencias$').hasMatch(path) ||
            RegExp(
              r'^/api/campanas/[^/]+/entrega(-general)?$',
            ).hasMatch(path))) {
      return true;
    }
    return method == 'PATCH' &&
        RegExp(
          r'^/api/donacion/[^/]+/(asignar|pendiente-recoleccion|recolectar|clasificar|iniciar-entrega|devolucion|confirmar-devolucion|entregar)$',
        ).hasMatch(path);
  }

  Future<void> _serveCachedGet(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final owner = await _activeOwner();
      if (owner == null) {
        throw const FormatException(
          'No hay una cuenta activa para consultar datos guardados.',
        );
      }
      final cached = await _offlineStore.readCache(
        userId: owner.$1,
        role: owner.$2,
        requestKey: _requestKey(options),
      );
      if (cached == null) {
        handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            message: 'No hay datos guardados para esta pantalla.',
          ),
        );
        return;
      }
      handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          data: cached,
          statusCode: 200,
          extra: const {'offlineCache': true},
        ),
      );
    } on FormatException catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: error.message,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('No se pudieron leer los datos guardados: $error');
      debugPrintStack(stackTrace: stackTrace);
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: 'No se pudieron leer los datos guardados.',
        ),
      );
    }
  }

  Future<void> _queueOfflineRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final operation = await _persistOfflineRequest(options);
      options.extra['offlineQueued'] = true;
      await _refreshOfflineState();
      debugPrint('Operación offline guardada: ${operation.id}');
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: const OfflineOperationQueued(),
        ),
      );
    } on FormatException catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: error.message,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('No se pudo guardar la operación pendiente: $error');
      debugPrintStack(stackTrace: stackTrace);
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: 'No se pudo guardar la operación para enviarla después.',
        ),
      );
    }
  }

  Future<OfflineOperation> _persistOfflineRequest(
    RequestOptions options,
  ) async {
    final owner = await _activeOwner();
    if (owner == null) {
      throw const FormatException(
        'Inicia sesión con la cuenta que realizará esta operación.',
      );
    }
    final idempotencyKey =
        _header(options.headers, 'Idempotency-Key') ??
        _offlineStore.newOperationId();
    options.headers['Idempotency-Key'] = idempotencyKey;
    final payload = options.extra[_offlinePayloadKey];
    final body = payload is Map && payload['body'] is Map
        ? Map<String, dynamic>.from(payload['body'] as Map)
        : options.data is Map
        ? Map<String, dynamic>.from(options.data as Map)
        : <String, dynamic>{};
    final files = payload is Map && payload['files'] is List
        ? (payload['files'] as List)
              .whereType<Map>()
              .map((file) => Map<String, String>.from(file))
              .toList()
        : <Map<String, String>>[];
    if (options.data is FormData && payload is! Map) {
      throw const FormatException(
        'No se pudo preparar la información para guardarla sin conexión.',
      );
    }
    return _offlineStore.enqueue(
      id: idempotencyKey,
      userId: owner.$1,
      role: owner.$2,
      method: options.method,
      path: options.path,
      query: Map<String, dynamic>.from(options.queryParameters),
      body: body,
      files: files,
      idempotencyKey: idempotencyKey,
    );
  }

  bool _isConnectionFailure(DioException error) =>
      error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout;

  Future<void> _cacheSuccessfulGet(Response<dynamic> response) async {
    if ((response.statusCode ?? 500) < 200 ||
        (response.statusCode ?? 500) >= 300) {
      return;
    }
    try {
      final owner = await _activeOwner();
      if (owner == null) return;
      await _offlineStore.saveCache(
        userId: owner.$1,
        role: owner.$2,
        requestKey: _requestKey(response.requestOptions),
        data: response.data,
      );
    } catch (error, stackTrace) {
      debugPrint('No se pudo actualizar la copia local de la consulta: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  String _requestKey(RequestOptions options) {
    final query = Map<String, dynamic>.from(options.queryParameters);
    final sortedKeys = query.keys.toList()..sort();
    return '${options.method.toUpperCase()}:${options.uri.path}'
        '?${jsonEncode({for (final key in sortedKeys) key: query[key]})}';
  }

  String? _header(Map<String, dynamic> headers, String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) {
        return entry.value?.toString();
      }
    }
    return null;
  }

  Future<(String, String)?> _activeOwner() async {
    final role = await _tokenStorage.readRole();
    if (role == null || role.isEmpty) return null;
    final profile = await _tokenStorage.readProfile(role: role);
    final userId = profile?['id']?.toString().trim() ?? '';
    if (userId.isEmpty) return null;
    return (userId, role);
  }

  Future<void> _refreshOfflineState({bool? syncing, String? error}) async {
    final owner = await _activeOwner();
    final operations = await _offlineStore.readOperations();
    final pending = owner == null
        ? 0
        : operations
              .where(
                (operation) =>
                    operation.userId == owner.$1 &&
                    operation.role == owner.$2 &&
                    operation.status != 'synced',
              )
              .length;
    final previous = offlineState.value;
    offlineState.value = OfflineSyncState(
      connected: previous.connected,
      syncing: syncing ?? previous.syncing,
      pendingOperations: pending,
      error: error ?? previous.error,
      lastSuccessfulSync: previous.lastSuccessfulSync,
    );
  }

  Future<void> syncPendingOperations() {
    final active = _syncFuture;
    if (active != null) return active;
    final future = _performSync();
    _syncFuture = future;
    return future.whenComplete(() {
      if (identical(_syncFuture, future)) _syncFuture = null;
    });
  }

  Future<void> refreshOfflineStatus() => _refreshOfflineState(syncing: false);

  Future<void> _performSync() async {
    if (!await _checkConnectivity()) {
      await _refreshOfflineState(error: '');
      return;
    }
    final owner = await _activeOwner();
    if (owner == null) {
      await _refreshOfflineState(syncing: false);
      return;
    }
    await _refreshOfflineState(syncing: true, error: '');
    final operations = await _offlineStore.readOperations();
    for (var operation in operations) {
      if (operation.userId != owner.$1 ||
          operation.role != owner.$2 ||
          operation.status == 'synced' ||
          operation.status == 'requires_validation') {
        continue;
      }
      operation = operation.copyWith(
        status: 'sending',
        attempts: operation.attempts + 1,
        lastError: '',
      );
      await _offlineStore.saveOperation(operation);
      try {
        final requestData = operation.files.isEmpty
            ? operation.body
            : await _buildMultipartBody(operation);
        final response = await dio.request<dynamic>(
          operation.path,
          data: requestData,
          queryParameters: operation.query,
          options: Options(
            method: operation.method,
            headers: {'Idempotency-Key': operation.idempotencyKey},
            extra: {'offlineSyncOperation': true},
          ),
        );
        if (!_confirmedByServer(response.data)) {
          await _offlineStore.saveOperation(
            operation.copyWith(
              status: 'requires_validation',
              lastError:
                  'El servidor no confirmó el resultado de la operación.',
            ),
          );
          await _refreshOfflineState(
            syncing: false,
            error: 'Una operación requiere revisión.',
          );
          return;
        }
        await _offlineStore.saveOperation(
          operation.copyWith(status: 'synced', lastError: ''),
        );
        await _offlineStore.deleteEvidence(operation);
        offlineState.value = OfflineSyncState(
          connected: true,
          syncing: true,
          pendingOperations: offlineState.value.pendingOperations,
          lastSuccessfulSync: DateTime.now(),
        );
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        final requiresValidation =
            status == 400 || status == 403 || status == 409 || status == 422;
        await _offlineStore.saveOperation(
          operation.copyWith(
            status: requiresValidation ? 'requires_validation' : 'error',
            lastError: _syncErrorMessage(error),
          ),
        );
        await _refreshOfflineState(
          syncing: false,
          error: requiresValidation
              ? 'Una operación requiere revisión.'
              : 'No se pudieron enviar todos los cambios.',
        );
        return;
      } catch (error, stackTrace) {
        debugPrint('Error sincronizando operación ${operation.id}: $error');
        debugPrintStack(stackTrace: stackTrace);
        await _offlineStore.saveOperation(
          operation.copyWith(
            status: 'error',
            lastError: 'No se pudo enviar la operación.',
          ),
        );
        await _refreshOfflineState(
          syncing: false,
          error: 'No se pudieron enviar todos los cambios.',
        );
        return;
      }
    }
    await _refreshOfflineState(syncing: false, error: '');
  }

  Future<FormData> _buildMultipartBody(OfflineOperation operation) async {
    final form = FormData();
    operation.body.forEach((key, value) {
      form.fields.add(
        MapEntry(
          key,
          value is String || value is num || value is bool
              ? value.toString()
              : jsonEncode(value),
        ),
      );
    });
    for (final file in operation.files) {
      final path = file['path'];
      final field = file['field'];
      if (path == null || field == null) {
        throw const FormatException('La evidencia pendiente está incompleta.');
      }
      form.files.add(
        MapEntry(
          field,
          await MultipartFile.fromFile(path, filename: file['name']),
        ),
      );
    }
    return form;
  }

  bool _confirmedByServer(dynamic data) {
    if (data is! Map) return false;
    final sync = data['sincronizacion'];
    if (sync is! Map) return false;
    final state = sync['estado']?.toString();
    return state == 'created' || state == 'already_processed';
  }

  String _syncErrorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['msg'] ?? data['message'];
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
    }
    final status = error.response?.statusCode;
    return status == null
        ? 'No se pudo conectar con el servidor.'
        : 'El servidor no aceptó la operación (HTTP $status).';
  }

  bool _canRefresh(DioException error) {
    final request = error.requestOptions;
    if (error.response?.statusCode != 401 ||
        request.extra[_authRetryKey] == true ||
        request.extra['skipAuthRefresh'] == true ||
        !request.headers.containsKey('Authorization')) {
      return false;
    }
    final path = request.path.toLowerCase();
    return !path.endsWith('/login') &&
        !path.endsWith('/refresh') &&
        !path.contains('/google') &&
        !path.contains('/registro') &&
        !path.contains('/confirmar/') &&
        !path.contains('/reenviar-confirmacion') &&
        !path.contains('/recuperarpassword') &&
        !path.contains('/nuevopassword');
  }

  Future<String> _refreshAccessToken() async {
    final activeRefresh = _refreshFuture;
    if (activeRefresh != null) return activeRefresh;

    final future = _performRefresh();
    _refreshFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshFuture, future)) _refreshFuture = null;
    }
  }

  Future<String> _performRefresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    final role = await _tokenStorage.readRole();
    if (refreshToken == null ||
        refreshToken.isEmpty ||
        role == null ||
        role.isEmpty) {
      throw StateError('No hay refresh token o rol para renovar la sesión.');
    }

    final refreshDio = _dioFactory(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 75),
        headers: {'Content-Type': 'application/json'},
      ),
    );
    try {
      final response = await refreshDio.post<Object?>(
        ApiConstants.refreshPathFor(role),
        data: {'refreshToken': refreshToken},
      );
      final responseBody = response.data;
      final body = responseBody is Map && responseBody['data'] is Map
          ? Map<String, dynamic>.from(responseBody['data'] as Map)
          : responseBody is Map
          ? Map<String, dynamic>.from(responseBody)
          : <String, dynamic>{};
      final accessToken = body['token']?.toString() ?? '';
      final nextRefreshToken = body['refreshToken']?.toString() ?? '';
      if (accessToken.isEmpty || nextRefreshToken.isEmpty) {
        throw const FormatException('Respuesta de renovación incompleta.');
      }

      await _tokenStorage.saveSession(
        token: accessToken,
        refreshToken: nextRefreshToken,
        role: body['rol']?.toString() ?? role,
      );
      return accessToken;
    } finally {
      refreshDio.close(force: true);
    }
  }
}
