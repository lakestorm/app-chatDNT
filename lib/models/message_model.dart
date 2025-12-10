enum MessageType { text, image, icon }
enum MessageStatus { sending, sent, seen }

class MessageModel {
  String? id;
  String chatRoomId;
  String senderId;
  MessageType type;
  String content; // text content or image URL or icon name
  MessageStatus status;
  DateTime createdAt;

  MessageModel({
    this.id,
    required this.chatRoomId,
    required this.senderId,
    required this.type,
    required this.content,
    this.status = MessageStatus.sending,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'chatRoomId': chatRoomId,
      'senderId': senderId,
      'type': type.toString().split('.').last, // 'text', 'image', 'icon'
      'content': content,
      'status': status.toString().split('.').last, // 'sending', 'sent', 'seen'
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MessageModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return MessageModel(
      id: id,
      chatRoomId: map['chatRoomId'] ?? '',
      senderId: map['senderId'] ?? '',
      type: _parseMessageType(map['type'] ?? 'text'),
      content: map['content'] ?? '',
      status: _parseMessageStatus(map['status'] ?? 'sending'),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }

  static MessageType _parseMessageType(String type) {
    switch (type) {
      case 'image':
        return MessageType.image;
      case 'icon':
        return MessageType.icon;
      default:
        return MessageType.text;
    }
  }

  static MessageStatus _parseMessageStatus(String status) {
    switch (status) {
      case 'sent':
        return MessageStatus.sent;
      case 'seen':
        return MessageStatus.seen;
      default:
        return MessageStatus.sending;
    }
  }
}


