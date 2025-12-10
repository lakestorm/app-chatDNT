class ChatRoomModel {
  String? id;
  List<String> participants; // User IDs
  DateTime createdAt;
  DateTime? lastMessageAt;
  String? lastMessage;
  bool isGroup;
  String? groupName;
  Map<String, DateTime>? lastSeen; // userId -> last seen time
  String? lastMessageSenderId;
  bool isDeleted;
  Map<String, DateTime>? clearedHistory; // userId -> cleared time

  ChatRoomModel({
    this.id,
    required this.participants,
    DateTime? createdAt,
    this.lastMessageAt,
    this.lastMessage,
    this.isGroup = false,
    this.groupName,
    this.lastSeen,
    this.lastMessageSenderId,
    this.isDeleted = false,
    this.clearedHistory,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'createdAt': createdAt.toIso8601String(),
      'lastMessageAt': lastMessageAt?.toIso8601String(),
      'lastMessage': lastMessage,
      'isGroup': isGroup,
      'groupName': groupName,
      'lastMessageSenderId': lastMessageSenderId,
      'isDeleted': isDeleted,
      'lastSeen': lastSeen?.map(
        (key, value) => MapEntry(key, value.toIso8601String()),
      ),
      'clearedHistory': clearedHistory?.map(
        (key, value) => MapEntry(key, value.toIso8601String()),
      ),
    };
  }

  factory ChatRoomModel.fromMap(String id, Map<dynamic, dynamic> map) {
    Map<String, DateTime>? parseLastSeen() {
      if (map['lastSeen'] == null) return null;
      final raw = map['lastSeen'] as Map<dynamic, dynamic>;
      final result = <String, DateTime>{};
      raw.forEach((key, value) {
        try {
          result[key.toString()] = DateTime.parse(value.toString());
        } catch (_) {}
      });
      return result.isEmpty ? null : result;
    }

    Map<String, DateTime>? parseCleared() {
      if (map['clearedHistory'] == null) return null;
      final raw = map['clearedHistory'] as Map<dynamic, dynamic>;
      final result = <String, DateTime>{};
      raw.forEach((key, value) {
        try {
          result[key.toString()] = DateTime.parse(value.toString());
        } catch (_) {}
      });
      return result.isEmpty ? null : result;
    }

    return ChatRoomModel(
      id: id,
      participants: List<String>.from(map['participants'] ?? []),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      lastMessageAt: map['lastMessageAt'] != null
          ? DateTime.parse(map['lastMessageAt'])
          : null,
      lastMessage: map['lastMessage'],
      isGroup: map['isGroup'] ?? false,
      groupName: map['groupName'],
      lastSeen: parseLastSeen(),
      lastMessageSenderId: map['lastMessageSenderId'],
      isDeleted: map['isDeleted'] ?? false,
      clearedHistory: parseCleared(),
    );
  }
}


