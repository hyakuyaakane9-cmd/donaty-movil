import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';

class _MemoryTokenStorage extends TokenStorage {
  String? accessToken = 'expired-access';
  String? refreshToken = 'refresh-1';
  String? role = 'donante';

  _MemoryTokenStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> read() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<Map<String, dynamic>?> readProfile({String? role}) async => null;

  @override
  Future<void> save(String token) async => accessToken = token;

  @override
  Future<void> saveSession({
    required String token,
    required String role,
    String? refreshToken,
    String? userId,
    String? userName,
    String? userEmail,
    bool? pendingApproval,
    bool? active,
  }) async {
    accessToken = token;
    this.refreshToken = refreshToken;
    this.role = role;
  }

  @override
  Future<void> clear({String? role}) async {
    accessToken = null;
    refreshToken = null;
    this.role = null;
  }
}

class _RefreshAdapter implements HttpClientAdapter {
  int protectedRequests = 0;
  int refreshRequests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path == '/api/protected') {
      protectedRequests++;
      final authorization = options.headers['Authorization'];
      if (authorization == 'Bearer expired-access') {
        return _jsonResponse(401, {'msg': 'Access token expired'});
      }
      if (authorization == 'Bearer access-2') {
        return _jsonResponse(200, {'ok': true});
      }
      return _jsonResponse(401, {'msg': 'Invalid access token'});
    }

    if (options.uri.path == '/api/donante/refresh') {
      refreshRequests++;
      return _jsonResponse(200, {
        'token': 'access-2',
        'refreshToken': 'refresh-2',
        'rol': 'donante',
      });
    }

    return _jsonResponse(404, {'msg': 'Not found'});
  }

  ResponseBody _jsonResponse(int statusCode, Object body) =>
      ResponseBody.fromString(
        jsonEncode(body),
        statusCode,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  dotenv.testLoad(fileInput: 'API_BASE_URL=https://test.example');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (_) async => <String>['wifi'],
      );

  test(
    '401 refreshes both tokens once and retries the original request',
    () async {
      final storage = _MemoryTokenStorage();
      final adapter = _RefreshAdapter();
      final client = DioClient(
        storage,
        dioFactory: (options) => Dio(options)..httpClientAdapter = adapter,
      );
      addTearDown(client.dispose);

      final response = await client.dio.get<Map<String, dynamic>>(
        '/api/protected',
      );

      expect(response.data, {'ok': true});
      expect(adapter.protectedRequests, 2);
      expect(adapter.refreshRequests, 1);
      expect(storage.accessToken, 'access-2');
      expect(storage.refreshToken, 'refresh-2');
    },
  );
}
