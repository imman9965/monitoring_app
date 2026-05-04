import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/logic/bloc/auth_bloc.dart';
import '../../data/models/chat_model.dart';
import '../../logic/bloc/chat_list_bloc.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  @override
  void initState() {
    super.initState();
    context.read<ChatListBloc>().add(LoadRooms());
  }

  bool get _isAdmin {
    final state = context.read<AuthBloc>().state;
    return state is AuthAuthenticated && state.user.isAdmin;
  }

  String _formatTime(DateTime t) {
    final now = DateTime.now();
    final local = t.toLocal();
    if (now.difference(local).inDays == 0 && now.day == local.day) {
      return DateFormat('HH:mm').format(local);
    }
    if (now.difference(local).inDays < 7) {
      return DateFormat('EEE').format(local);
    }
    return DateFormat('MMM d').format(local);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      // Only admins can start new conversations
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/chat/new'),
              icon: const Icon(Icons.group_add),
              label: const Text('New chat'),
            )
          : null,
      body: BlocConsumer<ChatListBloc, ChatListState>(
        listener: (context, state) {
          if (state is DirectRoomOpened) {
            context.push('/chat/room/${state.roomId}');
            context.read<ChatListBloc>().add(LoadRooms());
          } else if (state is GroupRoomCreated) {
            context.push('/chat/room/${state.roomId}');
            context.read<ChatListBloc>().add(LoadRooms());
          } else if (state is ChatListError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.danger),
            );
          }
        },
        builder: (context, state) {
          if (state is ChatListLoading || state is ChatListInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ChatListError) {
            return Center(child: Text(state.message));
          }
          if (state is ChatRoomsLoaded) {
            if (state.rooms.isEmpty) return _buildEmpty();
            return RefreshIndicator(
              onRefresh: () async {
                context.read<ChatListBloc>().add(LoadRooms());
                await Future.delayed(const Duration(milliseconds: 600));
              },
              child: ListView.separated(
                itemCount: state.rooms.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                itemBuilder: (_, i) => _buildRoomTile(state.rooms[i]),
              ),
            );
          }
          return _buildEmpty();
        },
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.chat_bubble_outline, size: 64, color: AppTheme.textMuted),
          const SizedBox(height: 16),
          Text(
            _isAdmin ? 'No conversations yet' : 'Your admin will add you to chats',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 16),
          ),
          if (_isAdmin) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.group_add),
              label: const Text('Create group'),
              onPressed: () => context.push('/chat/new'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoomTile(ChatRoomModel room) {
    final last = room.lastMessage;
    final IconData icon;
    final Color iconColor;
    if (room.isBroadcast) {
      icon = Icons.campaign;
      iconColor = AppTheme.warning;
    } else if (room.isGroup) {
      icon = Icons.groups;
      iconColor = AppTheme.primary;
    } else {
      icon = Icons.person;
      iconColor = AppTheme.primary;
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: iconColor.withOpacity(0.15),
        child: Icon(icon, color: iconColor),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              room.displayName,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            _formatTime(room.updatedAt),
            style: TextStyle(
              fontSize: 12,
              color: room.unreadCount > 0 ? AppTheme.primary : AppTheme.textMuted,
              fontWeight: room.unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                last == null
                    ? (room.subtitle ?? 'No messages yet')
                    : (last.senderName != null && room.isGroup
                        ? '${last.senderName!.split(' ').first}: ${last.content}'
                        : last.content),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: room.unreadCount > 0 ? AppTheme.textDark : AppTheme.textMuted,
                  fontWeight:
                      room.unreadCount > 0 ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            if (room.unreadCount > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Text(
                  room.unreadCount > 99 ? '99+' : '${room.unreadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
      onTap: () async {
        await context.push(
          '/chat/room/${room.id}',
          extra: {'title': room.displayName, 'roomType': room.roomType},
        );
        if (mounted) context.read<ChatListBloc>().add(LoadRooms());
      },
    );
  }
}
