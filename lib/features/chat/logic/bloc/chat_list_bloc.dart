import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/socket_service.dart';
import '../../data/models/chat_model.dart';
import '../../data/repositories/chat_repository_impl.dart';

abstract class ChatListEvent extends Equatable {
  const ChatListEvent();
  @override
  List<Object?> get props => [];
}

class LoadRooms extends ChatListEvent {}

class LoadContacts extends ChatListEvent {}

class OpenDirectChat extends ChatListEvent {
  final int peerId;
  const OpenDirectChat(this.peerId);
  @override
  List<Object?> get props => [peerId];
}

class CreateGroupChat extends ChatListEvent {
  final String name;
  final List<int> memberIds;
  const CreateGroupChat(this.name, this.memberIds);
  @override
  List<Object?> get props => [name, memberIds];
}

class DeleteGroupChat extends ChatListEvent {
  final int roomId;
  const DeleteGroupChat(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class _IncomingMessageAtList extends ChatListEvent {
  final ChatMessageModel message;
  const _IncomingMessageAtList(this.message);
  @override
  List<Object?> get props => [message];
}

class _RoomChanged extends ChatListEvent {}

abstract class ChatListState extends Equatable {
  const ChatListState();
  @override
  List<Object?> get props => [];
}

class ChatListInitial extends ChatListState {}

class ChatListLoading extends ChatListState {}

class ChatRoomsLoaded extends ChatListState {
  final List<ChatRoomModel> rooms;
  const ChatRoomsLoaded(this.rooms);
  @override
  List<Object?> get props => [rooms];
}

class ChatContactsLoaded extends ChatListState {
  final List<ChatContact> contacts;
  const ChatContactsLoaded(this.contacts);
  @override
  List<Object?> get props => [contacts];
}

class DirectRoomOpened extends ChatListState {
  final int roomId;
  const DirectRoomOpened(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class GroupRoomCreated extends ChatListState {
  final int roomId;
  const GroupRoomCreated(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class GroupRoomDeleted extends ChatListState {}

class ChatListError extends ChatListState {
  final String message;
  const ChatListError(this.message);
  @override
  List<Object?> get props => [message];
}

class ChatListBloc extends Bloc<ChatListEvent, ChatListState> {
  final ChatRepository _repository;
  final SocketService _socket;

  final List<void Function()> _unsubs = [];

  ChatListBloc(this._repository, this._socket) : super(ChatListInitial()) {
    on<LoadRooms>(_onLoadRooms);
    on<LoadContacts>(_onLoadContacts);
    on<OpenDirectChat>(_onOpenDirect);
    on<CreateGroupChat>(_onCreateGroup);
    on<DeleteGroupChat>(_onDeleteGroup);
    on<_IncomingMessageAtList>(_onIncoming);
    on<_RoomChanged>((_, __) => add(LoadRooms()));

    _socket.ensureConnected();
    _unsubs.add(_socket.subscribe('chat:new_message', (data) {
      try {
        final msg = ChatMessageModel.fromJson(Map<String, dynamic>.from(data));
        add(_IncomingMessageAtList(msg));
      } catch (_) {}
    }));
    _unsubs.add(_socket.subscribe('chat:room_updated', (_) => add(_RoomChanged())));
    _unsubs.add(_socket.subscribe('chat:room_removed', (_) => add(_RoomChanged())));
  }

  @override
  Future<void> close() {
    for (final unsub in _unsubs) {
      unsub();
    }
    _unsubs.clear();
    return super.close();
  }

  Future<void> _onLoadRooms(LoadRooms e, Emitter<ChatListState> emit) async {
    emit(ChatListLoading());
    final result = await _repository.getRooms();
    result.fold(
      (f) => emit(ChatListError(f.message)),
      (rooms) => emit(ChatRoomsLoaded(rooms)),
    );
  }

  Future<void> _onLoadContacts(LoadContacts e, Emitter<ChatListState> emit) async {
    emit(ChatListLoading());
    final result = await _repository.getContacts();
    result.fold(
      (f) => emit(ChatListError(f.message)),
      (list) => emit(ChatContactsLoaded(list)),
    );
  }

  Future<void> _onOpenDirect(OpenDirectChat e, Emitter<ChatListState> emit) async {
    emit(ChatListLoading());
    final result = await _repository.openDirectRoom(e.peerId);
    result.fold(
      (f) => emit(ChatListError(f.message)),
      (id) => emit(DirectRoomOpened(id)),
    );
  }

  Future<void> _onCreateGroup(CreateGroupChat e, Emitter<ChatListState> emit) async {
    emit(ChatListLoading());
    final result = await _repository.createGroup(e.name, e.memberIds);
    result.fold(
      (f) => emit(ChatListError(f.message)),
      (id) => emit(GroupRoomCreated(id)),
    );
  }

  Future<void> _onDeleteGroup(DeleteGroupChat e, Emitter<ChatListState> emit) async {
    final result = await _repository.deleteRoom(e.roomId);
    result.fold(
      (f) => emit(ChatListError(f.message)),
      (_) => emit(GroupRoomDeleted()),
    );
  }

  void _onIncoming(_IncomingMessageAtList e, Emitter<ChatListState> emit) {
    if (state is! ChatRoomsLoaded) return;
    final rooms = (state as ChatRoomsLoaded).rooms;
    final updated = rooms.map((r) {
      if (r.id == e.message.roomId) {
        return r.copyWith(
          lastMessage: e.message,
          unreadCount: r.unreadCount + 1,
          updatedAt: e.message.createdAt,
        );
      }
      return r;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    emit(ChatRoomsLoaded(updated));
  }
}
