import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/chat_model.dart';
import '../../data/repositories/chat_repository_impl.dart';

abstract class GroupInfoEvent extends Equatable {
  const GroupInfoEvent();
  @override
  List<Object?> get props => [];
}

class LoadGroupInfo extends GroupInfoEvent {
  final int roomId;
  const LoadGroupInfo(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

class AddGroupMembers extends GroupInfoEvent {
  final int roomId;
  final List<int> memberIds;
  const AddGroupMembers(this.roomId, this.memberIds);
  @override
  List<Object?> get props => [roomId, memberIds];
}

class RemoveGroupMember extends GroupInfoEvent {
  final int roomId;
  final int userId;
  const RemoveGroupMember(this.roomId, this.userId);
  @override
  List<Object?> get props => [roomId, userId];
}

class DeleteGroupRoom extends GroupInfoEvent {
  final int roomId;
  const DeleteGroupRoom(this.roomId);
  @override
  List<Object?> get props => [roomId];
}

abstract class GroupInfoState extends Equatable {
  const GroupInfoState();
  @override
  List<Object?> get props => [];
}

class GroupInfoInitial extends GroupInfoState {}

class GroupInfoLoading extends GroupInfoState {}

class GroupInfoLoaded extends GroupInfoState {
  final ChatRoomDetail detail;
  final bool busy;
  const GroupInfoLoaded(this.detail, {this.busy = false});
  @override
  List<Object?> get props => [detail, busy];
}

class GroupInfoDeleted extends GroupInfoState {}

class GroupInfoError extends GroupInfoState {
  final String message;
  const GroupInfoError(this.message);
  @override
  List<Object?> get props => [message];
}

class GroupInfoBloc extends Bloc<GroupInfoEvent, GroupInfoState> {
  final ChatRepository _repository;

  GroupInfoBloc(this._repository) : super(GroupInfoInitial()) {
    on<LoadGroupInfo>(_onLoad);
    on<AddGroupMembers>(_onAdd);
    on<RemoveGroupMember>(_onRemove);
    on<DeleteGroupRoom>(_onDelete);
  }

  Future<void> _onLoad(LoadGroupInfo e, Emitter<GroupInfoState> emit) async {
    emit(GroupInfoLoading());
    final result = await _repository.getRoomDetails(e.roomId);
    result.fold(
      (f) => emit(GroupInfoError(f.message)),
      (d) => emit(GroupInfoLoaded(d)),
    );
  }

  Future<void> _onAdd(AddGroupMembers e, Emitter<GroupInfoState> emit) async {
    if (state is GroupInfoLoaded) {
      emit(GroupInfoLoaded((state as GroupInfoLoaded).detail, busy: true));
    }
    final result = await _repository.addMembers(e.roomId, e.memberIds);
    await result.fold(
      (f) async => emit(GroupInfoError(f.message)),
      (_) async => add(LoadGroupInfo(e.roomId)),
    );
  }

  Future<void> _onRemove(RemoveGroupMember e, Emitter<GroupInfoState> emit) async {
    if (state is GroupInfoLoaded) {
      emit(GroupInfoLoaded((state as GroupInfoLoaded).detail, busy: true));
    }
    final result = await _repository.removeMember(e.roomId, e.userId);
    await result.fold(
      (f) async => emit(GroupInfoError(f.message)),
      (_) async => add(LoadGroupInfo(e.roomId)),
    );
  }

  Future<void> _onDelete(DeleteGroupRoom e, Emitter<GroupInfoState> emit) async {
    final result = await _repository.deleteRoom(e.roomId);
    result.fold(
      (f) => emit(GroupInfoError(f.message)),
      (_) => emit(GroupInfoDeleted()),
    );
  }
}
