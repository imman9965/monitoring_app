import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/logic/bloc/auth_bloc.dart';
import '../../data/models/chat_model.dart';
import '../../logic/bloc/chat_list_bloc.dart';
import '../../logic/bloc/group_info_bloc.dart';

class GroupInfoPage extends StatefulWidget {
  final int roomId;
  const GroupInfoPage({super.key, required this.roomId});

  @override
  State<GroupInfoPage> createState() => _GroupInfoPageState();
}

class _GroupInfoPageState extends State<GroupInfoPage> {
  @override
  void initState() {
    super.initState();
    context.read<GroupInfoBloc>().add(LoadGroupInfo(widget.roomId));
  }

  bool get _isAdmin {
    final state = context.read<AuthBloc>().state;
    return state is AuthAuthenticated && state.user.isAdmin;
  }

  Future<void> _addMembers(ChatRoomDetail detail) async {
    // Lazily fetch contacts first
    context.read<ChatListBloc>().add(LoadContacts());

    final existingIds = detail.members.map((m) => m.id).toSet();

    final picked = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddMembersSheet(existingIds: existingIds),
    );
    if (picked == null || picked.isEmpty) return;
    if (!mounted) return;
    context.read<GroupInfoBloc>().add(AddGroupMembers(widget.roomId, picked));
  }

  Future<void> _confirmRemoveMember(int userId, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove member?'),
        content: Text('Remove $name from this group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<GroupInfoBloc>().add(RemoveGroupMember(widget.roomId, userId));
  }

  Future<void> _confirmDeleteGroup(String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this group?'),
        content: Text('"$name" and all its messages will be permanently deleted. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<GroupInfoBloc>().add(DeleteGroupRoom(widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group info')),
      body: BlocConsumer<GroupInfoBloc, GroupInfoState>(
        listener: (context, state) {
          if (state is GroupInfoDeleted) {
            // Pop to chat list
            context.go('/chat');
          } else if (state is GroupInfoError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.danger),
            );
          }
        },
        builder: (context, state) {
          if (state is GroupInfoLoading || state is GroupInfoInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is GroupInfoError) {
            return Center(child: Text(state.message));
          }
          if (state is GroupInfoLoaded) {
            final detail = state.detail;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.primary.withOpacity(0.15),
                    child: const Icon(Icons.groups, size: 40, color: AppTheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    detail.name ?? 'Group',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    '${detail.members.length} members',
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    const Text(
                      'Members',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    if (_isAdmin)
                      TextButton.icon(
                        onPressed: state.busy ? null : () => _addMembers(detail),
                        icon: const Icon(Icons.person_add, size: 18),
                        label: const Text('Add'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: List.generate(detail.members.length, (i) {
                      final m = detail.members[i];
                      final isCreator = m.id == detail.createdBy;
                      return Column(
                        children: [
                          if (i > 0) const Divider(height: 1, indent: 70),
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: m.role == 'admin'
                                  ? AppTheme.warning.withOpacity(0.15)
                                  : AppTheme.primary.withOpacity(0.15),
                              child: Text(
                                m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: m.role == 'admin'
                                      ? AppTheme.warning
                                      : AppTheme.primary,
                                ),
                              ),
                            ),
                            title: Text(m.name),
                            subtitle: Text(m.email ?? ''),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCreator)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.warning.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'CREATOR',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.warning,
                                      ),
                                    ),
                                  )
                                else if (_isAdmin)
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline,
                                        color: AppTheme.danger, size: 20),
                                    tooltip: 'Remove',
                                    onPressed: state.busy
                                        ? null
                                        : () => _confirmRemoveMember(m.id, m.name),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
                if (_isAdmin) ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.danger,
                      side: const BorderSide(color: AppTheme.danger),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    label: const Text('Delete group'),
                    onPressed: state.busy
                        ? null
                        : () => _confirmDeleteGroup(detail.name ?? 'this group'),
                  ),
                ],
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

/// Bottom sheet that lists employees not yet in the group, multi-select.
class _AddMembersSheet extends StatefulWidget {
  final Set<int> existingIds;
  const _AddMembersSheet({required this.existingIds});

  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  final Set<int> _picked = {};

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Add members',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: BlocBuilder<ChatListBloc, ChatListState>(
                  builder: (context, state) {
                    if (state is ChatContactsLoaded) {
                      final available = state.contacts
                          .where((c) => !widget.existingIds.contains(c.id))
                          .toList();
                      if (available.isEmpty) {
                        return const Center(
                          child: Text('Everyone is already a member',
                              style: TextStyle(color: AppTheme.textMuted)),
                        );
                      }
                      return ListView.separated(
                        controller: scrollCtrl,
                        itemCount: available.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (_, i) {
                          final c = available[i];
                          final selected = _picked.contains(c.id);
                          return CheckboxListTile(
                            value: selected,
                            onChanged: (_) => setState(() {
                              if (selected) {
                                _picked.remove(c.id);
                              } else {
                                _picked.add(c.id);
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
                            subtitle: Text(c.email ?? ''),
                          );
                        },
                      );
                    }
                    return const Center(child: CircularProgressIndicator());
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _picked.isEmpty
                          ? null
                          : () => Navigator.pop(context, _picked.toList()),
                      child: Text(
                        _picked.isEmpty
                            ? 'Pick employees to add'
                            : 'Add ${_picked.length} member${_picked.length == 1 ? '' : 's'}',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
