import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/chat/domain/entities/chat_entities.dart';

void main() {
  test('parses donation conversation using donation ID as its room', () {
    final conversation = ChatConversation.fromJson({
      'id': 'conversation-id',
      'type': 'donation',
      'contacto': {
        'nombre': 'Recolector',
        'apellido': 'Uno',
        'rol': 'recolector',
      },
      'ultimoMensaje': {'text': 'Voy a pasar mañana'},
      'ultimaActividad': '2026-10-29T12:30:00.000Z',
      'noLeidos': 2,
      'soloLectura': true,
      'donacion': {
        '_id': 'donation-id',
        'descripcion': 'Caja de víveres',
        'estado': 'entregada',
        'campana': {'nombre': 'Apoyo comunitario'},
      },
    });

    expect(conversation.roomId, 'donation-id');
    expect(conversation.contactName, 'Recolector Uno');
    expect(conversation.contactRole, 'recolector');
    expect(conversation.lastMessage, 'Voy a pasar mañana');
    expect(conversation.unreadCount, 2);
    expect(conversation.readOnly, isTrue);
    expect(conversation.campaignName, 'Apoyo comunitario');
    expect(conversation.donationStatus, 'entregada');
    expect(conversation.lastActivity?.isUtc, isTrue);
  });

  test('parses admin direct room ID and message sender', () {
    final conversation = ChatConversation.fromJson({
      'id': 'admin:admin-1:recolector:collector-2',
      'type': 'direct',
      'contacto': {'name': 'Recolector Dos', 'role': 'recolector'},
      'soloLectura': false,
    });
    final message = ChatMessage.fromJson({
      '_id': 'message-1',
      'text': 'Hola',
      'senderId': 'admin-1',
      'senderRol': 'admin',
      'createdAt': '2026-10-29T12:31:00.000Z',
    });

    expect(conversation.roomId, 'admin:admin-1:recolector:collector-2');
    expect(conversation.contactName, 'Recolector Dos');
    expect(message.text, 'Hola');
    expect(message.senderId, 'admin-1');
    expect(message.senderRole, 'admin');
  });

  test('preserves server timestamps and handles UTC offsets consistently', () {
    final utcMessage = ChatMessage.fromJson({
      'text': 'UTC',
      'createdAt': '2026-10-29T12:31:00.000Z',
    });
    final offsetMessage = ChatMessage.fromJson({
      'text': 'offset',
      'createdAt': '2026-10-29T07:31:00.000-05:00',
    });
    final zoneLessMessage = ChatMessage.fromJson({
      'text': 'zone-less',
      'createdAt': '2026-10-29T12:31:00.000',
    });

    expect(utcMessage.createdAt?.isUtc, isTrue);
    expect(offsetMessage.createdAt?.toUtc(), utcMessage.createdAt);
    expect(zoneLessMessage.createdAt?.isUtc, isTrue);
    expect(zoneLessMessage.createdAt, utcMessage.createdAt);
  });
}
