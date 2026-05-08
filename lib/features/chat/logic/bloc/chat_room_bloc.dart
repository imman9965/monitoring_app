import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/socket_service.dart';
import '../../data/models/chat_model.dart';
import '../../data/repositories/chat_repository_impl.dart';

abstract class ChatRoomEvent extends Equatable {
  const ChatRoomEvent();
  @override
  List<Object?> get props => [];
}

class JoinRoom extends ChatRoomEvent {
  final int roomId;
  const JoinRoom(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class LeaveRoom extends ChatRoomEvent {
  final int roomId;
  const LeaveRoom(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class LoadInitialMessages extends ChatRoomEvent {
  final int roomId;
  const LoadInitialMessages(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class LoadOlderMessages extends ChatRoomEvent {
  final int roomId;
  const LoadOlderMessages(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class SendChatMessage extends ChatRoomEvent {
  final int roomId;
  final String content;
  const SendChatMessage(this.roomId, this.content);
  @override
  List<Object?> get props => [roomId, content];
}

class _IncomingMessage extends ChatRoomEvent {
  final ChatMessageModel message;
  const _IncomingMessage(this.message);
  @override
  List<Object?> get props => [message];
}

abstract class ChatRoomState extends Equatable {
  const ChatRoomState();
  @override
  List<Object?> get props => [];
}

class ChatRoomInitial extends ChatRoomState {}

class ChatRoomLoading extends ChatRoomState {}

class ChatRoomLoaded extends ChatRoomState {
  final int roomId;
  final List<ChatMessageModel> messages;
  final bool sending;
  final bool loadingOlder;
  final bool reachedTop;

  const ChatRoomLoaded({
    required this.roomId,
    required this.messages,
    this.sending = false,
    this.loadingOlder = false,
    this.reachedTop = false,
  });

  ChatRoomLoaded copyWith({
    List<ChatMessageModel>? messages,
    bool? sending,
    bool? loadingOlder,
    bool? reachedTop,
  }) {
    return ChatRoomLoaded(
      roomId: roomId,
      messages: messages ?? this.messages,
      sending: sending ?? this.sending,
      loadingOlder: loadingOlder ?? this.loadingOlder,
      reachedTop: reachedTop ?? this.reachedTop,
    );
  }

  @override
  List<Object?> get props => [roomId, messages, sending, loadingOlder, reachedTop];
}

class ChatRoomError extends ChatRoomState {
  final String message;
  const ChatRoomError(this.message);
  @override
  List<Object?> get props => [message];
}

class ChatRoomBloc extends Bloc<ChatRoomEvent, ChatRoomState> {
  final ChatRepository _repository;
  final SocketService _socket;

  int? _activeRoomId;
  void Function()? _unsubscribe;

  ChatRoomBloc(this._repository, this._socket) : super(ChatRoomInitial()) {
    on<JoinRoom>(_onJoin);
    on<LeaveRoom>(_onLeave);
    on<LoadInitialMessages>(_onLoadInitial);
    on<LoadOlderMessages>(_onLoadOlder);
    on<SendChatMessage>(_onSend);
    on<_IncomingMessage>(_onIncoming);
  }

  Future<void> _onJoin(JoinRoom e, Emitter<ChatRoomState> emit) async {
    _activeRoomId = e.roomId;
    await _socket.ensureConnected();
    _socket.emit('chat:join_room', e.roomId);
    // Replace any previous subscription
    _unsubscribe?.call();
    _unsubscribe = _socket.subscribe('chat:new_message', _onSocketMessage);
  }

  void _onLeave(LeaveRoom e, Emitter<ChatRoomState> emit) {
    _socket.emit('chat:leave_room', e.roomId);
    _unsubscribe?.call();
    _unsubscribe = null;
    _activeRoomId = null;
  }

  void _onSocketMessage(dynamic data) {
    try {
      final msg = ChatMessageModel.fromJson(Map<String, dynamic>.from(data));
      // Only push to this bloc if the message belongs to the room we're viewing
      if (msg.roomId == _activeRoomId) {
        add(_IncomingMessage(msg));
      }
    } catch (_) {}
  }

  Future<void> _onLoadInitial(LoadInitialMessages e, Emitter<ChatRoomState> emit) async {
    emit(ChatRoomLoading());
    final result = await _repository.getMessages(e.roomId);
    result.fold(
      (f) => emit(ChatRoomError(f.message)),
      (msgs) => emit(ChatRoomLoaded(
        roomId: e.roomId,
        messages: msgs,
        reachedTop: msgs.length < 50,
      )),
    );
  }

  Future<void> _onLoadOlder(LoadOlderMessages e, Emitter<ChatRoomState> emit) async {
    if (state is! ChatRoomLoaded) return;
    final s = state as ChatRoomLoaded;
    if (s.loadingOlder || s.reachedTop || s.messages.isEmpty) return;

    emit(s.copyWith(loadingOlder: true));
    final oldest = s.messages.first.createdAt;
    final result = await _repository.getMessages(e.roomId, before: oldest);
    result.fold(
      (f) => emit(ChatRoomError(f.message)),
      (older) {
        final merged = [...older, ...s.messages];
        emit(s.copyWith(
          messages: merged,
          loadingOlder: false,
          reachedTop: older.length < 50,
        ));
      },
    );
  }

  Future<void> _onSend(SendChatMessage e, Emitter<ChatRoomState> emit) async {
    if (state is! ChatRoomLoaded) return;
    final s = state as ChatRoomLoaded;
    emit(s.copyWith(sending: true));
    final result = await _repository.sendMessage(e.roomId, e.content);
    // Read state AFTER the await — a socket echo may have already appended
    // the message via _onIncoming concurrently. Using the captured `s` would
    // overwrite that append and the message would disappear from the UI.
    final cur = state;
    if (cur is! ChatRoomLoaded) return;
    result.fold(
      (f) => emit(cur.copyWith(sending: false)),
      (msg) {
        final hasIt = cur.messages.any((m) => m.id == msg.id);
        emit(cur.copyWith(
          sending: false,
          messages: hasIt ? cur.messages : [...cur.messages, msg],
        ));
      },
    );
  }

  void _onIncoming(_IncomingMessage e, Emitter<ChatRoomState> emit) {
    if (state is! ChatRoomLoaded) return;
    final s = state as ChatRoomLoaded;
    if (s.messages.any((m) => m.id == e.message.id)) return;
    emit(s.copyWith(messages: [...s.messages, e.message]));
  }

  @override
  Future<void> close() {
    if (_activeRoomId != null) {
      _socket.emit('chat:leave_room', _activeRoomId);
    }
    _unsubscribe?.call();
    return super.close();
  }
}
