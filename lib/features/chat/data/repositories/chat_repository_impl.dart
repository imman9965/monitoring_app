import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../datasources/chat_remote_datasource.dart';
import '../models/chat_model.dart';

abstract class ChatRepository {
  Future<Either<Failure, List<ChatRoomModel>>> getRooms();
  Future<Either<Failure, List<ChatContact>>> getContacts();
  Future<Either<Failure, int>> openDirectRoom(int peerId);
  Future<Either<Failure, int>> createGroup(String name, List<int> memberIds);
  Future<Either<Failure, ChatRoomDetail>> getRoomDetails(int roomId);
  Future<Either<Failure, void>> addMembers(int roomId, List<int> memberIds);
  Future<Either<Failure, void>> removeMember(int roomId, int userId);
  Future<Either<Failure, void>> deleteRoom(int roomId);
  Future<Either<Failure, List<ChatMessageModel>>> getMessages(int roomId, {DateTime? before});
  Future<Either<Failure, ChatMessageModel>> sendMessage(int roomId, String content);
}

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource _remote;
  ChatRepositoryImpl(this._remote);

  Future<Either<Failure, T>> _run<T>(Future<T> Function() block) async {
    try {
      return Right(await block());
    } catch (e) {
      return Left(ServerFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Either<Failure, List<ChatRoomModel>>> getRooms() => _run(_remote.getRooms);

  @override
  Future<Either<Failure, List<ChatContact>>> getContacts() => _run(_remote.getContacts);

  @override
  Future<Either<Failure, int>> openDirectRoom(int peerId) => _run(() => _remote.openDirectRoom(peerId));

  @override
  Future<Either<Failure, int>> createGroup(String name, List<int> memberIds) =>
      _run(() => _remote.createGroup(name, memberIds));

  @override
  Future<Either<Failure, ChatRoomDetail>> getRoomDetails(int roomId) =>
      _run(() => _remote.getRoomDetails(roomId));

  @override
  Future<Either<Failure, void>> addMembers(int roomId, List<int> memberIds) =>
      _run(() => _remote.addMembers(roomId, memberIds));

  @override
  Future<Either<Failure, void>> removeMember(int roomId, int userId) =>
      _run(() => _remote.removeMember(roomId, userId));

  @override
  Future<Either<Failure, void>> deleteRoom(int roomId) => _run(() => _remote.deleteRoom(roomId));

  @override
  Future<Either<Failure, List<ChatMessageModel>>> getMessages(int roomId, {DateTime? before}) =>
      _run(() => _remote.getMessages(roomId, before: before));

  @override
  Future<Either<Failure, ChatMessageModel>> sendMessage(int roomId, String content) =>
      _run(() => _remote.sendMessage(roomId, content));
}
