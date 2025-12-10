class FriendRequestModel {
  String? id;
  String fromUserId;
  String toUserId;
  String status; // 'pending', 'accepted', 'rejected'
  DateTime createdAt;

  FriendRequestModel({
    this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.status,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FriendRequestModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return FriendRequestModel(
      id: id,
      fromUserId: map['fromUserId'] ?? '',
      toUserId: map['toUserId'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }
}


