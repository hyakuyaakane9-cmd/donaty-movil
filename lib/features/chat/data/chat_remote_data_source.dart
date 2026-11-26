import 'package:dio/dio.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/features/chat/domain/entities/chat_entities.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class ChatRemoteDataSource {
  final Dio dio;
  final TokenStorage tokenStorage;
  IO.Socket? _socket;
  String? _joinedRoomId;

  ChatRemoteDataSource({required this.dio, required this.tokenStorage});

  Future<List<ChatConversation>> getConversations() async {
    try {
      final response = await dio.get('/api/chat/conversations');
      final body = response.data;
      final items = body is Map ? body['items'] : null;
      if (items is! List) {
        throw const Failure('La respuesta de conversaciones no es válida.');
      }
      return items
          .whereType<Map>()
          .map(
            (item) =>
                ChatConversation.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró la ruta de chats.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('No se pudieron interpretar las conversaciones.');
    }
  }

  Future<List<ChatMessage>> getMessages(String roomId) async {
    try {
      final response = await dio.get(
        '/api/chat/${Uri.encodeComponent(roomId)}',
        queryParameters: const {'limit': 50},
      );
      final body = response.data;
      final list = body is List
          ? body
          : body is Map
          ? body['items'] ?? body['messages'] ?? body['mensajes']
          : null;
      if (list is! List) {
        throw const Failure('La respuesta de mensajes no es válida.');
      }
      return list
          .whereType<Map>()
          .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)))
          .toList()
        ..sort((first, second) {
          final firstTime = first.createdAt;
          final secondTime = second.createdAt;
          if (firstTime == null || secondTime == null) return 0;
          return firstTime.compareTo(secondTime);
        });
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró esta conversación.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('No se pudieron interpretar los mensajes.');
    }
  }

  Future<ChatMessage> sendMessage(String roomId, String text) async {
    try {
      final response = await dio.post(
        '/api/chat/${Uri.encodeComponent(roomId)}/messages',
        data: {'text': text},
      );
      final body = response.data;
      final rawMessage = body is Map
          ? body['message'] ?? body['item'] ?? body['mensaje']
          : null;
      if (rawMessage is Map) {
        return ChatMessage.fromJson(Map<String, dynamic>.from(rawMessage));
      }
      throw const Failure(
        'El servidor no devolvió la fecha del mensaje enviado.',
      );
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró esta conversación.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('No se pudo enviar el mensaje.');
    }
  }

  Future<ChatConversation> openAdminCollectorChat({
    required String collectorId,
    required String collectorName,
    required String collectorRole,
  }) async {
    try {
      final response = await dio.post(
        '/api/chat/direct/${Uri.encodeComponent(collectorId)}',
      );
      final body = response.data;
      final rawConversation = body is Map
          ? body['conversacion'] ?? body['conversation'] ?? body['item'] ?? body
          : null;
      if (rawConversation is! Map) {
        throw const Failure('El servidor no devolvió la conversación directa.');
      }
      final json = Map<String, dynamic>.from(rawConversation);
      final roomId = _string(json['roomId'] ?? json['id'] ?? json['_id']);
      if (roomId.isEmpty) {
        throw const Failure('La conversación directa no tiene identificador.');
      }
      final contact = json['contacto'];
      final contactName = contact is Map
          ? [
              _string(contact['nombre'] ?? contact['name']),
              _string(contact['apellido']),
            ].where((part) => part.isNotEmpty).join(' ')
          : collectorName;
      return ChatConversation(
        id: _string(json['id'] ?? json['_id']).isEmpty
            ? roomId
            : _string(json['id'] ?? json['_id']),
        roomId: roomId,
        type: _string(json['type']).isEmpty ? 'direct' : _string(json['type']),
        contactName: contactName.isEmpty ? collectorName : contactName,
        contactRole: contact is Map
            ? _string(contact['rol'] ?? contact['role'])
            : collectorRole,
        lastMessage: _string(json['ultimoMensaje']),
        lastActivity: parseChatDate(json['ultimaActividad']),
        unreadCount: 0,
        readOnly: json['soloLectura'] == true,
        donationId: '',
        donationReference: '',
        campaignName: '',
        donationStatus: '',
      );
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró el inicio de chat directo.',
      );
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('No se pudo abrir la conversación directa.');
    }
  }

  Future<void> joinRoom({
    required String roomId,
    required void Function(ChatMessage message) onMessage,
    required void Function() onAccessRevoked,
    required void Function(String message) onError,
    required void Function(bool connected) onConnectionChanged,
  }) async {
    final token = await tokenStorage.read();
    if (token == null || token.isEmpty) {
      throw const Failure('Tu sesión expiró. Inicia sesión nuevamente.');
    }
    leaveRoom();

    final socket = IO.io(
      ApiConstants.baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .build(),
    );
    _socket = socket;
    _joinedRoomId = roomId;

    socket.onConnect((_) {
      onConnectionChanged(true);
      socket.emit('joinRoom', {'roomId': roomId});
    });
    socket.onDisconnect((_) => onConnectionChanged(false));
    socket.on('joinedRoom', (_) => onConnectionChanged(true));
    socket.on('message', (data) {
      if (data is Map) {
        onMessage(ChatMessage.fromJson(Map<String, dynamic>.from(data)));
      }
    });
    socket.on('roomAccessRevoked', (_) => onAccessRevoked());
    socket.on('error', (data) => onError(_message(data)));
    socket.onConnectError((data) => onError(_message(data)));
    socket.connect();
  }

  void leaveRoom() {
    final socket = _socket;
    if (socket != null) {
      final roomId = _joinedRoomId;
      if (roomId != null) socket.emit('leaveRoom', {'roomId': roomId});
      socket.disconnect();
      socket.dispose();
    }
    _socket = null;
    _joinedRoomId = null;
  }
}

String _string(dynamic value) {
  if (value == null) return '';
  if (value is Map)
    return _string(
      value['nombre'] ?? value['name'] ?? value['_id'] ?? value['id'],
    );
  return value.toString().trim();
}

String _message(dynamic value) {
  if (value is Map) return _string(value['msg'] ?? value['message']);
  return _string(value);
}
