import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/chat_model.dart';
import '../../logic/bloc/chat_list_bloc.dart';

/// Admin-only page to start a new conversation.
///
/// - Pick one member → opens a direct chat
/// - Pick multiple members → creates a group (asks for a name first)
class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final Set<int> _selected = {};
  String _search = '';

  @override
  void initState() {
    super.initState();
    context.read<ChatListBloc>().add(LoadContacts());
  }

  Future<void> _proceed(List<ChatContact> contacts) async {
    if (_selected.isEmpty) return;

    if (_selected.length == 1) {
      // Direct chat
      context.read<ChatListBloc>().add(OpenDirectChat(_selected.first));
      return;
    }

    // Group — ask for a name
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name your group'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'e.g. Field Team, Q4 Project',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;
    if (!mounted) return;
    context.read<ChatListBloc>().add(CreateGroupChat(name, _selected.toList()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selected.isEmpty
            ? 'New chat'
            : '${_selected.length} selected'),
        actions: [
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selected.clear()),
              child: const Text('Clear', style: TextStyle(color: AppTheme.primary)),
            ),
        ],
      ),
      body: BlocConsumer<ChatListBloc, ChatListState>(
        listener: (context, state) {
          if (state is DirectRoomOpened) {
            context.pushReplacement('/chat/room/${state.roomId}');
          } else if (state is GroupRoomCreated) {
            context.pushReplacement('/chat/room/${state.roomId}');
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
          if (state is ChatContactsLoaded) {
            if (state.contacts.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No employees available to chat with.',
                    style: TextStyle(color: AppTheme.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final filtered = _search.isEmpty
                ? state.contacts
                : state.contacts
                    .where((c) =>
                        c.name.toLowerCase().contains(_search) ||
                        (c.email?.toLowerCase().contains(_search) ?? false))
                    .toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search employees...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  ),
                ),
                if (_selected.length >= 2)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    color: AppTheme.primary.withOpacity(0.05),
                    child: Row(
                      children: [
                        const Icon(Icons.groups, color: AppTheme.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Group of ${_selected.length} — you\'ll add a name on the next step',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, i) {
                      final c = filtered[i];
                      final isSel = _selected.contains(c.id);
                      return CheckboxListTile(
                        value: isSel,
                        onChanged: (_) => setState(() {
                          if (isSel) {
                            _selected.remove(c.id);
                          } else {
                            _selected.add(c.id);
                          }
                        }),
                        controlAffinity: ListTileControlAffinity.trailing,
                        secondary: CircleAvatar(
                          backgroundColor: AppTheme.primary.withOpacity(0.15),
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(c.name),
                        subtitle: Text(c.email ?? c.phone ?? ''),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(_selected.length > 1
                            ? Icons.group_add
                            : Icons.chat_bubble),
                        label: Text(
                          _selected.isEmpty
                              ? 'Pick at least one employee'
                              : _selected.length == 1
                                  ? 'Start direct chat'
                                  : 'Create group of ${_selected.length}',
                        ),
                        onPressed: _selected.isEmpty
                            ? null
                            : () => _proceed(state.contacts),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
