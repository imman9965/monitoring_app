import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/chat_model.dart';

abstract class ChatRemoteDataSource {
  Future<List<ChatRoomModel>> getRooms();
  Future<List<ChatContact>> getContacts();
  Future<int> openDirectRoom(int peerId);
  Future<int> createGroup(String name, List<int> memberIds);
  Future<ChatRoomDetail> getRoomDetails(int roomId);
  Future<void> addMembers(int roomId, List<int> memberIds);
  Future<void> removeMember(int roomId, int userId);
  Future<void> deleteRoom(int roomId);
  Future<List<ChatMessageModel>> getMessages(int roomId, {DateTime? before, int limit = 50});
  Future<ChatMessageModel> sendMessage(int roomId, String content);
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final ApiClient _client;
  ChatRemoteDataSourceImpl(this._client);

  @override
  Future<List<ChatRoomModel>> getRooms() async {
    final res = await _client.dio.get(ApiPaths.chatRooms);
    return (res.data['data'] as List)
        .map((e) => ChatRoomModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ChatContact>> getContacts() async {
    final res = await _client.dio.get(ApiPaths.chatContacts);
    return (res.data['data'] as List)
        .map((e) => ChatContact.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<int> openDirectRoom(int peerId) async {
    final res = await _client.dio.post(ApiPaths.chatDirectRoom, data: {'peerId': peerId});
    return res.data['data']['roomId'] as int;
  }

  @override
  Future<int> createGroup(String name, List<int> memberIds) async {
    final res = await _client.dio.post(
      ApiPaths.chatCreateGroup,
      data: {'name': name, 'memberIds': memberIds},
    );
    return res.data['data']['roomId'] as int;
  }

  @override
  Future<ChatRoomDetail> getRoomDetails(int roomId) async {
    final res = await _client.dio.get(ApiPaths.chatRoomDetail(roomId));
    return ChatRoomDetail.fromJson(Map<String, dynamic>.from(res.data['data']));
  }

  @override
  Future<void> addMembers(int roomId, List<int> memberIds) async {
    await _client.dio.post(
      ApiPaths.chatRoomMembers(roomId),
      data: {'memberIds': memberIds},
    );
  }

  @override
  Future<void> removeMember(int roomId, int userId) async {
    await _client.dio.delete(ApiPaths.chatRoomMember(roomId, userId));
  }

  @override
  Future<void> deleteRoom(int roomId) async {
    await _client.dio.delete(ApiPaths.chatRoomDetail(roomId));
  }

  @override
  Future<List<ChatMessageModel>> getMessages(int roomId,
      {DateTime? before, int limit = 50}) async {
    final res = await _client.dio.get(
      ApiPaths.chatMessages(roomId),
      queryParameters: {
        if (before != null) 'before': before.toIso8601String(),
        'limit': limit,
      },
    );
    return (res.data['data'] as List)
        .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ChatMessageModel> sendMessage(int roomId, String content) async {
    final res = await _client.dio.post(
      ApiPaths.chatMessages(roomId),
      data: {'content': content},
    );
    return ChatMessageModel.fromJson(Map<String, dynamic>.from(res.data['data']));
  }
}
