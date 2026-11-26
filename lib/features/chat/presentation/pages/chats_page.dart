// PANTALLA: Conversación de chat.
// FUNCIÓN: Mostrar mensajes y permitir la comunicación autorizada entre usuarios.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/chat/data/chat_remote_data_source.dart';
import 'package:donaty_movil/features/chat/domain/entities/chat_entities.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/presentation/bloc/users_bloc.dart';

const _chatInk = Color(0xFF2B3440);
const _chatMuted = Color(0xFF566575);
const _chatSurface = Color(0xFFF2F4F7);
const _chatBorder = Color(0xFF9AA6B2);

class ChatsPage extends StatefulWidget {
  final User user;

  const ChatsPage({super.key, required this.user});

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

Future<void> openDonationChat({
  required BuildContext context,
  required String donationId,
  required String contactName,
  required String contactRole,
  required String campaignName,
  required String donationReference,
  required String donationStatus,
  required String currentUserId,
  required String currentUserRole,
}) async {
  final normalizedStatus = donationStatus.trim().toLowerCase();
  final conversation = ChatConversation(
    id: donationId,
    roomId: donationId,
    type: 'donation',
    contactName: contactName,
    contactRole: contactRole,
    lastMessage: '',
    lastActivity: null,
    unreadCount: 0,
    readOnly: const {
      'entregada',
      'cancelada',
      'devuelta',
    }.contains(normalizedStatus),
    donationId: donationId,
    donationReference: donationReference,
    campaignName: campaignName,
    donationStatus: donationStatus,
  );
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ChatRoomPage(
        conversation: conversation,
        currentUserId: currentUserId,
        currentUserRole: currentUserRole,
        remote: sl<ChatRemoteDataSource>(),
      ),
    ),
  );
}

class _ChatsPageState extends State<ChatsPage> {
  final _remote = sl<ChatRemoteDataSource>();
  final _searchController = TextEditingController();
  List<ChatConversation> _conversations = [];
  String _query = '';
  bool _loading = true;
  bool _startingDirect = false;
  String? _error;

  bool get _isAdmin => AppRoles.normalize(widget.user.role) == AppRoles.admin;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final conversations = await _remote.getConversations();
      if (!mounted) return;
      setState(() {
        _conversations = conversations;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _startDirectChat() async {
    final usersState = context.read<UsersBloc>().state;
    final users = usersState is UsersLoaded
        ? usersState.users
              .where(
                (user) =>
                    user.isCollector && user.activo && user.aprobado == true,
              )
              .toList()
        : <ManagedUser>[];
    if (users.isEmpty) {
      AppDialog.message(context, 'No hay recolectores activos y aprobados.');
      return;
    }

    final collector = await showModalBottomSheet<ManagedUser>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Conversación con recolector',
                  style: TextStyle(
                    color: _chatInk,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return ListTile(
                      leading: CircleAvatar(child: Text(user.initials)),
                      title: Text(user.fullName),
                      subtitle: Text(user.email),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, user),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (collector == null || !mounted) return;

    setState(() => _startingDirect = true);
    try {
      final conversation = await _remote.openAdminCollectorChat(
        collectorId: collector.id,
        collectorName: collector.fullName,
        collectorRole: collector.roleLabel,
      );
      if (!mounted) return;
      await _openConversation(conversation);
      await _load();
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(context, _errorMessage(error));
    } finally {
      if (mounted) setState(() => _startingDirect = false);
    }
  }

  Future<void> _openConversation(ChatConversation conversation) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChatRoomPage(
          conversation: conversation,
          currentUserId: widget.user.id,
          currentUserRole: widget.user.role,
          remote: _remote,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFD1D7DE),
    floatingActionButton: _isAdmin
        ? FloatingActionButton.extended(
            onPressed: _startingDirect ? null : _startDirectChat,
            icon: _startingDirect
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.edit_outlined),
            label: Text(_startingDirect ? 'Abriendo...' : 'Nuevo chat'),
          )
        : null,
    body: SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ChatError(message: _error!, onRetry: _load)
          : _conversations.isEmpty
          ? _ChatEmpty(isAdmin: _isAdmin)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Buscar contacto o donación',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar búsqueda',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                      filled: true,
                      fillColor: _chatSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _chatBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final conversation in _filteredConversations) ...[
                    _ConversationTile(
                      conversation: conversation,
                      onTap: () => _openConversation(conversation),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_filteredConversations.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text('No hay conversaciones que coincidan.'),
                      ),
                    ),
                ],
              ),
            ),
    ),
  );

  List<ChatConversation> get _filteredConversations =>
      _conversations.where((conversation) {
        if (_query.isEmpty) return true;
        return '${conversation.contactName} ${conversation.contactRole} '
                '${conversation.donationReference} ${conversation.campaignName}'
            .toLowerCase()
            .contains(_query);
      }).toList();
}

class _ConversationTile extends StatelessWidget {
  final ChatConversation conversation;
  final VoidCallback onTap;

  const _ConversationTile({required this.conversation, required this.onTap});

  String get _activityLabel {
    final date = conversation.lastActivity;
    if (date == null) return '';
    final local = date.toLocal();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    final today = DateTime.now();
    if (local.year == today.year &&
        local.month == today.month &&
        local.day == today.day) {
      return time;
    }
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (conversation.contactRole.isNotEmpty) conversation.contactRole,
      if (conversation.donationReference.isNotEmpty)
        conversation.donationReference,
      if (conversation.campaignName.isNotEmpty) conversation.campaignName,
      if (conversation.donationStatus.isNotEmpty) conversation.donationStatus,
    ];
    return Material(
      color: _chatSurface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE0E9EF),
                foregroundColor: _chatInk,
                child: Text(
                  conversation.contactName.isEmpty
                      ? '?'
                      : conversation.contactName.characters.first.toUpperCase(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.contactName.isEmpty
                                ? 'Contacto'
                                : conversation.contactName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _chatInk,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (_activityLabel.isNotEmpty)
                          Text(
                            _activityLabel,
                            style: const TextStyle(
                              color: _chatMuted,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      conversation.lastMessage.isEmpty
                          ? 'Todavía no hay mensajes'
                          : conversation.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _chatMuted, fontSize: 13),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _chatMuted, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              if (conversation.unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF009F6E),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${conversation.unreadCount}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _chatMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatRoomPage extends StatefulWidget {
  final ChatConversation conversation;
  final String currentUserId;
  final String currentUserRole;
  final ChatRemoteDataSource remote;

  const ChatRoomPage({
    required this.conversation,
    required this.currentUserId,
    required this.currentUserRole,
    required this.remote,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _revoked = false;
  bool _socketError = false;
  bool _socketConnected = false;
  String? _error;

  bool get _readOnly => widget.conversation.readOnly || _revoked;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    widget.remote.leaveRoom();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final messages = await widget.remote.getMessages(
        widget.conversation.roomId,
      );
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _loading = false;
      });
      _scrollToEnd();
      await widget.remote.joinRoom(
        roomId: widget.conversation.roomId,
        onMessage: _receiveMessage,
        onAccessRevoked: () {
          if (mounted) {
            setState(() {
              _revoked = true;
              _messages = [];
            });
          }
        },
        onError: (_) {
          if (mounted) setState(() => _socketError = true);
        },
        onConnectionChanged: (connected) {
          if (mounted) {
            setState(() {
              _socketConnected = connected;
              if (connected) _socketError = false;
            });
          }
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  void _receiveMessage(ChatMessage message) {
    if (!mounted ||
        (message.id.isNotEmpty &&
            _messages.any((item) => item.id == message.id))) {
      return;
    }
    setState(() => _messages = [..._messages, message]);
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending || _readOnly) return;
    setState(() => _sending = true);
    try {
      final message = await widget.remote.sendMessage(
        widget.conversation.roomId,
        text,
      );
      if (!mounted) return;
      _messageController.clear();
      if (_isOwnMessage(message)) {
        _receiveMessage(message);
      } else {
        await _loadMessages();
      }
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(context, _errorMessage(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool _isOwnMessage(ChatMessage message) {
    if (message.senderId.isNotEmpty &&
        message.senderId == widget.currentUserId) {
      return true;
    }
    return message.senderRole.isNotEmpty &&
        AppRoles.normalize(message.senderRole) ==
            AppRoles.normalize(widget.currentUserRole);
  }

  String _timeLabel(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFD1D7DE),
    appBar: AppBar(
      automaticallyImplyLeading: false,
      leading: const DonatyBackButton(),
      backgroundColor: _chatInk,
      foregroundColor: Colors.white,
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.conversation.contactName.isEmpty
                ? 'Conversación'
                : widget.conversation.contactName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            [
              if (widget.conversation.contactRole.isNotEmpty)
                widget.conversation.contactRole,
              if (widget.conversation.campaignName.isNotEmpty)
                widget.conversation.campaignName,
              if (widget.conversation.donationReference.isNotEmpty)
                widget.conversation.donationReference,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (_readOnly || _revoked)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFF1D6),
              padding: const EdgeInsets.all(10),
              child: Text(
                _revoked
                    ? 'La asignación cambió. Ya no puedes enviar mensajes en este chat.'
                    : 'Esta conversación es de solo lectura.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _chatInk, fontSize: 12),
              ),
            ),
          if (_socketError)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Sin conexión en tiempo real; puedes actualizar para consultar nuevos mensajes.',
                style: TextStyle(color: _chatMuted, fontSize: 12),
              ),
            ),
          if (!_socketError && !_loading)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _socketConnected ? 'En línea' : 'Conectando…',
                style: TextStyle(
                  color: _socketConnected
                      ? const Color(0xFF009F6E)
                      : _chatMuted,
                  fontSize: 11,
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _ChatError(message: _error!, onRetry: _loadMessages)
                : _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Aún no hay mensajes. Puedes iniciar la conversación.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _chatMuted),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final mine = _isOwnMessage(message);
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                          ),
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
                          decoration: BoxDecoration(
                            color: mine
                                ? const Color(0xFFDCECE7)
                                : _chatSurface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  message.text,
                                  style: const TextStyle(color: _chatInk),
                                ),
                              ),
                              if (_timeLabel(message.createdAt).isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  _timeLabel(message.createdAt),
                                  style: const TextStyle(
                                    color: _chatMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (!_readOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje',
                        filled: true,
                        fillColor: _chatSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: _chatBorder),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar mensaje',
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _ChatEmpty extends StatelessWidget {
  final bool isAdmin;

  const _ChatEmpty({required this.isAdmin});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.forum_outlined, size: 44, color: _chatMuted),
          const SizedBox(height: 12),
          Text(
            isAdmin
                ? 'Aún no tienes conversaciones con recolectores.'
                : 'No tienes conversaciones disponibles.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _chatInk,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Los chats aparecen cuando el sistema autoriza una conversación.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _chatMuted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _ChatError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ChatError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 42, color: _chatMuted),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

String _errorMessage(Object error) =>
    error.toString().replaceFirst('Failure: ', '');
