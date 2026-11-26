class ChatConversation {
  final String id;
  final String roomId;
  final String type;
  final String contactName;
  final String contactRole;
  final String lastMessage;
  final DateTime? lastActivity;
  final int unreadCount;
  final bool readOnly;
  final String donationId;
  final String donationReference;
  final String campaignName;
  final String donationStatus;

  const ChatConversation({
    required this.id,
    required this.roomId,
    required this.type,
    required this.contactName,
    required this.contactRole,
    required this.lastMessage,
    required this.lastActivity,
    required this.unreadCount,
    required this.readOnly,
    required this.donationId,
    required this.donationReference,
    required this.campaignName,
    required this.donationStatus,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final contact = json['contacto'];
    final donation = json['donacion'];
    final donationMap = donation is Map ? donation : const <String, dynamic>{};
    final campaign = donationMap['campana'];
    final campaignMap = campaign is Map ? campaign : const <String, dynamic>{};
    final type = _string(json['type']);
    final donationId = _string(
      donationMap['_id'] ?? donationMap['id'] ?? donationMap['donacionId'],
    );
    final id = _string(json['id'] ?? json['_id']);

    return ChatConversation(
      id: id,
      roomId: donationId.isNotEmpty ? donationId : id,
      type: type,
      contactName: contact is Map
          ? [
              _string(contact['nombre'] ?? contact['name']),
              _string(contact['apellido']),
            ].where((part) => part.isNotEmpty).join(' ')
          : _string(contact),
      contactRole: contact is Map
          ? _string(contact['rol'] ?? contact['role'])
          : '',
      lastMessage: _messageText(json['ultimoMensaje']),
      lastActivity: _date(json['ultimaActividad']),
      unreadCount: _integer(json['noLeidos']),
      readOnly: json['soloLectura'] == true,
      donationId: donationId,
      donationReference: _string(
        donationMap['descripcion'] ?? donationMap['referencia'] ?? donationId,
      ),
      campaignName: _string(
        campaignMap['nombre'] ??
            campaignMap['titulo'] ??
            donationMap['campanaNombre'],
      ),
      donationStatus: _string(donationMap['estado']),
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final String senderId;
  final String senderRole;
  final DateTime? createdAt;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.senderId,
    required this.senderRole,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'] ?? json['remitente'] ?? json['emisor'];
    return ChatMessage(
      id: _string(json['_id'] ?? json['id']),
      text: _messageText(json['text'] ?? json['mensaje'] ?? json['contenido']),
      senderId: sender is Map
          ? _string(sender['_id'] ?? sender['id'])
          : _string(sender ?? json['senderId'] ?? json['remitenteId']),
      senderRole: _string(json['senderRol'] ?? json['senderRole']),
      createdAt: _date(json['createdAt'] ?? json['fecha']),
    );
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

String _messageText(dynamic value) {
  if (value is Map)
    return _string(value['text'] ?? value['mensaje'] ?? value['contenido']);
  return _string(value);
}

int _integer(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? parseChatDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is! String || value.trim().isEmpty) return null;

  final normalized = value.trim();
  final hasTimeZone = RegExp(
    r'(?:[zZ]|[+-]\d{2}:?\d{2})$',
  ).hasMatch(normalized);
  // Server timestamps are UTC; older ISO strings without a zone are UTC too.
  return DateTime.tryParse(hasTimeZone ? normalized : '${normalized}Z');
}

DateTime? _date(dynamic value) => parseChatDate(value);
