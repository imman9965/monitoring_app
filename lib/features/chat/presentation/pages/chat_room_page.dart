import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/logic/bloc/auth_bloc.dart';
import '../../data/models/chat_model.dart';
import '../../logic/bloc/chat_room_bloc.dart';

class ChatRoomPage extends StatefulWidget {
  final int roomId;
  final String? title;
  final String? roomType;

  const ChatRoomPage({super.key, required this.roomId, this.title, this.roomType});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late final ChatRoomBloc _chatRoomBloc;

  @override
  void initState() {
    super.initState();
    _chatRoomBloc = context.read<ChatRoomBloc>();
    _chatRoomBloc.add(JoinRoom(widget.roomId));
    _chatRoomBloc.add(LoadInitialMessages(widget.roomId));

    _scrollCtrl.addListener(() {
      // When user scrolls near the top of the (reversed) list, load older.
      if (_scrollCtrl.position.pixels >=
          _scrollCtrl.position.maxScrollExtent - 100) {
        context.read<ChatRoomBloc>().add(LoadOlderMessages(widget.roomId));
      }
    });
  }

  @override
  void dispose() {
    _chatRoomBloc.add(LeaveRoom(widget.roomId));
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    context.read<ChatRoomBloc>().add(SendChatMessage(widget.roomId, text));
    _textCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthBloc>().state is AuthAuthenticated
        ? (context.read<AuthBloc>().state as AuthAuthenticated).user.id
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Chat'),
        actions: [
          if (widget.roomType == 'group')
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'Group info',
              onPressed: () => context.push('/chat/group/${widget.roomId}'),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<ChatRoomBloc, ChatRoomState>(
              builder: (context, state) {
                if (state is ChatRoomLoading || state is ChatRoomInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is ChatRoomError) {
                  return Center(child: Text(state.message));
                }
                if (state is ChatRoomLoaded) {
                  final messages = state.messages;
                  if (messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'No messages yet. Say hi!',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    );
                  }
                  // Reversed list (most recent at bottom)
                  final reversed = messages.reversed.toList();
                  return ListView.builder(
                    controller: _scrollCtrl,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: reversed.length + (state.loadingOlder ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (state.loadingOlder && i == reversed.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(
                              child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )),
                        );
                      }
                      final msg = reversed[i];
                      final mine = msg.isMine(me);
                      // Show date separator when day changes
                      final showDateSeparator = i == reversed.length - 1 ||
                          !_isSameDay(msg.createdAt, reversed[i + 1].createdAt);
                      return Column(
                        children: [
                          if (showDateSeparator) _DateSeparator(date: msg.createdAt),
                          _MessageBubble(message: msg, isMine: mine),
                        ],
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          _buildInput(),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _textCtrl,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            BlocBuilder<ChatRoomBloc, ChatRoomState>(
              builder: (context, state) {
                final sending = state is ChatRoomLoaded && state.sending;
                return Material(
                  color: AppTheme.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: sending ? null : _send,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: sending
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.send, color: Colors.white, size: 20),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  String get _label {
    final now = DateTime.now();
    final d = date.toLocal();
    if (now.year == d.year && now.month == d.month && now.day == d.day) {
      return 'Today';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (yesterday.year == d.year && yesterday.month == d.month && yesterday.day == d.day) {
      return 'Yesterday';
    }
    return DateFormat('MMM d, yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;

  const _MessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm').format(message.createdAt.toLocal());

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isMine ? AppTheme.primary : Colors.grey.shade100,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMine && message.senderName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    message.senderName!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: message.senderRole == 'admin'
                          ? AppTheme.warning
                          : AppTheme.primary,
                    ),
                  ),
                ),
              Text(
                message.content,
                style: TextStyle(
                  fontSize: 15,
                  color: isMine ? Colors.white : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: isMine ? Colors.white70 : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
