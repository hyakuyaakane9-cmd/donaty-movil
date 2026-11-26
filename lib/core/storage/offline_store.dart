import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

class OfflineOperation {
  final String id;
  final String userId;
  final String role;
  final String method;
  final String path;
  final Map<String, dynamic> query;
  final Map<String, dynamic> body;
  final List<Map<String, String>> files;
  final String status;
  final int attempts;
  final String lastError;
  final String createdAt;
  final String idempotencyKey;

  const OfflineOperation({
    required this.id,
    required this.userId,
    required this.role,
    required this.method,
    required this.path,
    required this.query,
    required this.body,
    required this.files,
    required this.status,
    required this.attempts,
    required this.lastError,
    required this.createdAt,
    required this.idempotencyKey,
  });

  factory OfflineOperation.fromJson(Map<String, dynamic> json) =>
      OfflineOperation(
        id: _string(json['id']),
        userId: _string(json['userId']),
        role: _string(json['role']),
        method: _string(json['method']),
        path: _string(json['path']),
        query: _map(json['query']),
        body: _map(json['body']),
        files: _maps(json['files'])
            .map((file) => file.map((key, value) => MapEntry(key, '$value')))
            .toList(),
        status: _string(json['status'], fallback: 'pending'),
        attempts: _int(json['attempts']),
        lastError: _string(json['lastError']),
        createdAt: _string(json['createdAt']),
        idempotencyKey: _string(json['idempotencyKey']),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'role': role,
    'method': method,
    'path': path,
    'query': query,
    'body': body,
    'files': files,
    'status': status,
    'attempts': attempts,
    'lastError': lastError,
    'createdAt': createdAt,
    'idempotencyKey': idempotencyKey,
  };

  OfflineOperation copyWith({
    String? status,
    int? attempts,
    String? lastError,
  }) => OfflineOperation(
    id: id,
    userId: userId,
    role: role,
    method: method,
    path: path,
    query: query,
    body: body,
    files: files,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError ?? this.lastError,
    createdAt: createdAt,
    idempotencyKey: idempotencyKey,
  );
}

class OfflineStore {
  static const _operationPrefix = 'offline_operation_';
  static const _cacheFolderName = 'offline_cache';
  static const _evidenceFolderName = 'offline_evidence';

  final FlutterSecureStorage _storage;

  OfflineStore(this._storage);

  Future<OfflineOperation> enqueue({
    required String id,
    required String userId,
    required String role,
    required String method,
    required String path,
    required Map<String, dynamic> query,
    required Map<String, dynamic> body,
    required List<Map<String, String>> files,
    required String idempotencyKey,
  }) async {
    final persistedFiles = <Map<String, String>>[];
    if (files.isNotEmpty) {
      final directory = await _evidenceDirectory(id);
      for (var index = 0; index < files.length; index++) {
        final sourcePath = files[index]['path'];
        final field = files[index]['field'];
        if (sourcePath == null || field == null) {
          throw const FormatException(
            'La evidencia pendiente no está completa.',
          );
        }
        final source = File(sourcePath);
        if (!await source.exists() || await source.length() == 0) {
          throw const FileSystemException(
            'La evidencia seleccionada no está disponible.',
          );
        }
        final extension = _safeExtension(sourcePath);
        final destination = File(
          '${directory.path}${Platform.pathSeparator}$index$extension',
        );
        await source.copy(destination.path);
        persistedFiles.add({
          'field': field,
          'path': destination.path,
          'name': _fileName(sourcePath),
        });
      }
    }

    final operation = OfflineOperation(
      id: id,
      userId: userId,
      role: role,
      method: method,
      path: path,
      query: query,
      body: body,
      files: persistedFiles,
      status: 'pending',
      attempts: 0,
      lastError: '',
      createdAt: DateTime.now().toUtc().toIso8601String(),
      idempotencyKey: idempotencyKey,
    );
    try {
      await _writeOperation(operation);
    } catch (_) {
      await deleteEvidence(operation);
      rethrow;
    }
    return operation;
  }

  Future<List<OfflineOperation>> readOperations() async {
    final values = await _storage.readAll();
    final operations = <OfflineOperation>[];
    for (final entry in values.entries) {
      if (!entry.key.startsWith(_operationPrefix)) continue;
      final decoded = jsonDecode(entry.value);
      if (decoded is! Map) {
        throw const FormatException(
          'Hay una operación local con formato inválido.',
        );
      }
      operations.add(
        OfflineOperation.fromJson(Map<String, dynamic>.from(decoded)),
      );
    }
    operations.sort((left, right) => left.createdAt.compareTo(right.createdAt));
    return operations;
  }

  Future<void> saveOperation(OfflineOperation operation) =>
      _writeOperation(operation);

  Future<void> deleteEvidence(OfflineOperation operation) async {
    for (final file in operation.files) {
      final path = file['path'];
      if (path == null) continue;
      final evidence = File(path);
      if (await evidence.exists()) await evidence.delete();
    }
    if (operation.files.isNotEmpty) {
      final folder = await _evidenceDirectory(operation.id);
      if (await folder.exists()) await folder.delete();
    }
  }

  Future<void> saveCache({
    required String userId,
    required String role,
    required String requestKey,
    required dynamic data,
  }) async {
    final directory = await _cacheDirectory();
    final key = _cacheKey(userId, role, requestKey);
    final file = File('${directory.path}${Platform.pathSeparator}$key.json');
    await file.writeAsString(
      jsonEncode({
        'storedAt': DateTime.now().toUtc().toIso8601String(),
        'data': data,
      }),
      flush: true,
    );
  }

  Future<dynamic> readCache({
    required String userId,
    required String role,
    required String requestKey,
  }) async {
    final directory = await _cacheDirectory();
    final key = _cacheKey(userId, role, requestKey);
    final file = File('${directory.path}${Platform.pathSeparator}$key.json');
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map || !decoded.containsKey('data')) {
      throw const FormatException(
        'La copia local de una consulta no es válida.',
      );
    }
    return decoded['data'];
  }

  Future<void> _writeOperation(OfflineOperation operation) => _storage.write(
    key: '$_operationPrefix${operation.id}',
    value: jsonEncode(operation.toJson()),
  );

  Future<Directory> _cacheDirectory() async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}$_cacheFolderName',
    );
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<Directory> _evidenceDirectory(String id) async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}$_evidenceFolderName'
      '${Platform.pathSeparator}$id',
    );
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  String _cacheKey(String userId, String role, String requestKey) {
    final input = '$role:$userId:$requestKey';
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(input)) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  String newOperationId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  String _safeExtension(String path) {
    final name = _fileName(path);
    final dot = name.lastIndexOf('.');
    if (dot < 0) return '';
    final extension = name.substring(dot);
    return RegExp(r'^\.[a-zA-Z0-9]{1,10}$').hasMatch(extension)
        ? extension
        : '';
  }

  String _fileName(String path) => path.split(Platform.pathSeparator).last;
}

String _string(dynamic value, {String fallback = ''}) =>
    value == null ? fallback : value.toString();

int _int(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(dynamic value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
    : <Map<String, dynamic>>[];
