import 'package:equatable/equatable.dart';

class ChatRoomModel extends Equatable {
  final int id;
  final String roomType; // 'direct' | 'group' | 'broadcast'
  final String? name;
  final int? createdBy;
  final ChatMessageModel? lastMessage;
  final int unreadCount;
  final int memberCount;
  final ChatPeer? peer; // present for direct rooms only
  final DateTime updatedAt;

  const ChatRoomModel({
    required this.id,
    required this.roomType,
    this.name,
    this.createdBy,
    this.lastMessage,
    this.unreadCount = 0,
    this.memberCount = 0,
    this.peer,
    required this.updatedAt,
  });

  bool get isBroadcast => roomType == 'broadcast';
  bool get isDirect => roomType == 'direct';
  bool get isGroup => roomType == 'group';

  String get displayName {
    if (isBroadcast) return name ?? 'Announcements';
    if (isDirect) return peer?.name ?? 'Direct chat';
    return name ?? 'Group';
  }

  /// Subtitle shown under the room name in lists.
  String? get subtitle {
    if (isGroup) return '$memberCount members';
    if (isBroadcast) return 'Company-wide';
    return null;
  }

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) {
    return ChatRoomModel(
      id: json['id'] as int,
      roomType: json['room_type'] ?? 'direct',
      name: json['name'] as String?,
      createdBy: json['created_by'] as int?,
      unreadCount: int.tryParse(json['unread_count']?.toString() ?? '0') ?? 0,
      memberCount: int.tryParse(json['member_count']?.toString() ?? '0') ?? 0,
      lastMessage: json['last_message'] != null
          ? ChatMessageModel.fromJson(Map<String, dynamic>.from(json['last_message']))
          : null,
      peer: json['peer'] != null
          ? ChatPeer.fromJson(Map<String, dynamic>.from(json['peer']))
          : null,
      updatedAt: DateTime.parse(json['updated_at'].toString()),
    );
  }

  ChatRoomModel copyWith({
    ChatMessageModel? lastMessage,
    int? unreadCount,
    int? memberCount,
    DateTime? updatedAt,
  }) {
    return ChatRoomModel(
      id: id,
      roomType: roomType,
      name: name,
      createdBy: createdBy,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      memberCount: memberCount ?? this.memberCount,
      peer: peer,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, lastMessage, unreadCount, memberCount, updatedAt];
}

class ChatPeer extends Equatable {
  final int id;
  final String name;
  final String? email;
  final String role;

  const ChatPeer({required this.id, required this.name, this.email, required this.role});

  factory ChatPeer.fromJson(Map<String, dynamic> json) => ChatPeer(
        id: json['id'] as int,
        name: json['name'] ?? '',
        email: json['email'] as String?,
        role: json['role'] ?? 'employee',
      );

  @override
  List<Object?> get props => [id, name, role];
}

class ChatMessageModel extends Equatable {
  final int id;
  final int roomId;
  final int senderId;
  final String? senderName;
  final String? senderRole;
  final String content;
  final String messageType;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    this.senderName,
    this.senderRole,
    required this.content,
    this.messageType = 'text',
    required this.createdAt,
  });

  bool isMine(int currentUserId) => senderId == currentUserId;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      roomId: int.tryParse(json['room_id'].toString()) ?? 0,
      senderId: int.tryParse(json['sender_id'].toString()) ?? 0,
      senderName: json['sender_name'] as String?,
      senderRole: json['sender_role'] as String?,
      content: json['content'] ?? '',
      messageType: json['message_type'] ?? 'text',
      createdAt: DateTime.parse(json['created_at'].toString()),
    );
  }

  @override
  List<Object?> get props => [id, roomId, senderId, content, createdAt];
}

class ChatContact extends Equatable {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String role;

  const ChatContact({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    required this.role,
  });

  factory ChatContact.fromJson(Map<String, dynamic> json) => ChatContact(
        id: json['id'] as int,
        name: json['name'] ?? '',
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        role: json['role'] ?? 'employee',
      );

  @override
  List<Object?> get props => [id, name, role];
}

/// Full room detail with members — used by group info screen.
class ChatRoomDetail extends Equatable {
  final int id;
  final String roomType;
  final String? name;
  final int? createdBy;
  final List<ChatPeer> members;

  const ChatRoomDetail({
    required this.id,
    required this.roomType,
    this.name,
    this.createdBy,
    required this.members,
  });

  factory ChatRoomDetail.fromJson(Map<String, dynamic> json) {
    return ChatRoomDetail(
      id: json['id'] as int,
      roomType: json['room_type'] ?? 'direct',
      name: json['name'] as String?,
      createdBy: json['created_by'] as int?,
      members: ((json['members'] ?? []) as List)
          .map((m) => ChatPeer.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, members];
}
