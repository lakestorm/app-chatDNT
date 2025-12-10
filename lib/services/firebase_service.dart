// lib/services/firebase_service.dart
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/user_model.dart';
import '../models/friend_request_model.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

// KHÔNG CẦN import 'firebase_auth.dart'

class FirebaseService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  Future<String?> registerUser(UserModel user) async {
    try {
      // Kiểm tra email trùng hoặc bị ban
      DataSnapshot snapshot = await _database.child('users').get();
      if (snapshot.exists) {
        Map<dynamic, dynamic> users = snapshot.value as Map<dynamic, dynamic>;
        for (var key in users.keys) {
          var userMap = users[key] as Map<dynamic, dynamic>;
          String emailLower =
              (userMap['email'] ?? '').toString().trim().toLowerCase();
          if (emailLower == user.email.trim().toLowerCase()) {
            if (userMap['isBanned'] == true) {
              throw Exception(
                  'Email này đã bị khóa, không thể tạo tài khoản mới.');
            } else {
              throw Exception('Email đã được sử dụng.');
            }
          }
        }
      }

      // Mật khẩu sẽ được lưu dưới dạng plaintext theo user.toMap()
      DatabaseReference newUserRef = _database.child('users').push();
      await newUserRef.set(user.toMap());

      return newUserRef.key; // Trả về ID (key) mới
    } catch (e) {
      print('Error registering user: $e');
      // Ném lỗi ra để UI (register_screen) bắt
      throw Exception('Lỗi khi đăng ký: $e');
    }
  }

  // Login user (ĐÃ VIẾT LẠI - SỬA LỖI TÌM KIẾM)
  Future<UserModel?> loginUser(String email, String password) async {
    try {
      // Normalize email: trim và lowercase để so sánh chính xác
      String normalizedEmail = email.trim().toLowerCase();
      String normalizedPassword = password.trim();

      // 1. Lấy tất cả users (vì orderByChild có thể cần index)
      DataSnapshot snapshot = await _database.child('users').get();

      if (!snapshot.exists) {
        debugPrint('Không có user nào trong database');
        return null;
      }

      Map<dynamic, dynamic> users = snapshot.value as Map<dynamic, dynamic>;
      
      // 2. Tìm user có email khớp (case-insensitive, trim)
      for (var key in users.keys) {
        var userMap = users[key] as Map<dynamic, dynamic>;
        String userEmail = (userMap['email'] ?? '').toString().trim().toLowerCase();
        String userPassword = (userMap['password'] ?? '').toString().trim();
        bool isBanned = userMap['isBanned'] == true;
        
        // So sánh email (case-insensitive)
        if (userEmail == normalizedEmail) {
          if (isBanned) {
            throw Exception('Tài khoản đã bị khóa');
          }
          // Email khớp, kiểm tra password
          if (userPassword == normalizedPassword) {
            // Đúng cả email và password!
            debugPrint('Đăng nhập thành công: $userEmail');
            return UserModel.fromMap(key.toString(), userMap);
          } else {
            debugPrint('Sai mật khẩu cho email: $userEmail');
            debugPrint('Password nhập vào: "$normalizedPassword"');
            debugPrint('Password trong DB: "$userPassword"');
            return null; // Sai mật khẩu
          }
        }
      }

      debugPrint('Không tìm thấy email: $normalizedEmail');
      return null; // Không tìm thấy email
    } catch (e) {
      debugPrint('Error logging in: $e');
      rethrow; // để UI hiển thị thông báo cụ thể (ví dụ bị khóa)
    }
  }

  // Get all users (Admin only) - Giữ nguyên
  Stream<List<UserModel>> getAllUsers() {
    return _database.child('users').onValue.map((event) {
      List<UserModel> users = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> usersMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        usersMap.forEach((key, value) {
          users.add(UserModel.fromMap(key, value as Map<dynamic, dynamic>));
        });
      }
      return users;
    });
  }

  Future<bool> updateUser(String userId, UserModel user) async {
    try {
      // Chỉ cập nhật các trường này
      // Mật khẩu sẽ KHÔNG bị ghi đè
      Map<String, dynamic> updates = {
        'username': user.username,
        'email': user.email,
        'isAdmin': user.isAdmin,
        'imageUrl': user.imageUrl,
        'isOnline': user.isOnline,
        'isBanned': user.isBanned,
      };

      await _database.child('users').child(userId).update(updates);
      return true;
    } catch (e) {
      print('Error updating user: $e');
      return false;
    }
  }

  /// User tự cập nhật hồ sơ (không đổi email)
  Future<bool> updateUserProfile(
    String userId, {
    String? username,
    String? password,
    String? imageUrl,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      if (username != null && username.trim().isNotEmpty) {
        updates['username'] = username.trim();
      }
      if (password != null && password.trim().isNotEmpty) {
        updates['password'] = password.trim();
      }
      if (imageUrl != null && imageUrl.isNotEmpty) {
        updates['imageUrl'] = imageUrl;
      }

      if (updates.isEmpty) {
        debugPrint('No profile updates to apply');
        return false;
      }

      await _database.child('users').child(userId).update(updates);
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return false;
    }
  }

  /// Đặt lại mật khẩu theo email (case-insensitive)
  Future<bool> resetPasswordByEmail(String email, String newPassword) async {
    try {
      String normalizedEmail = email.trim().toLowerCase();
      DataSnapshot snapshot = await _database.child('users').get();
      if (!snapshot.exists) return false;

      Map<dynamic, dynamic> users = snapshot.value as Map<dynamic, dynamic>;
      for (var key in users.keys) {
        var userMap = users[key] as Map<dynamic, dynamic>;
        String userEmail =
            (userMap['email'] ?? '').toString().trim().toLowerCase();
        if (userEmail == normalizedEmail) {
          await _database
              .child('users')
              .child(key)
              .update({'password': newPassword.trim()});
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('Error resetting password: $e');
      return false;
    }
  }

  // Cập nhật lastSeen cho phòng chat
  Future<void> updateRoomLastSeen(String roomId, String userId) async {
    try {
      await _database
          .child('chatRooms')
          .child(roomId)
          .child('lastSeen')
          .child(userId)
          .set(DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Error update lastSeen: $e');
    }
  }

  // Delete user (ĐÃ SỬA - Xóa hoàn toàn)
  Future<bool> deleteUser(String userId) async {
    try {
      // Vì không còn Auth, chỉ cần xóa khỏi RTDB là xong
      await _database.child('users').child(userId).remove();
      return true;
    } catch (e) {
      print('Error deleting user: $e');
      return false;
    }
  }

  // ========== CHAT & FRIENDS FUNCTIONALITY ==========

  // Search users by username or email
  Future<List<UserModel>> searchUsers(String query) async {
    try {
      DataSnapshot snapshot = await _database.child('users').get();
      List<UserModel> results = [];

      if (snapshot.exists) {
        Map<dynamic, dynamic> usersMap =
            snapshot.value as Map<dynamic, dynamic>;
        String lowerQuery = query.toLowerCase();

        usersMap.forEach((key, value) {
          var userMap = value as Map<dynamic, dynamic>;
          String username = (userMap['username'] ?? '').toLowerCase();
          String email = (userMap['email'] ?? '').toLowerCase();

          if (username.contains(lowerQuery) || email.contains(lowerQuery)) {
            results.add(UserModel.fromMap(key, userMap));
          }
        });
      }

      return results;
    } catch (e) {
      print('Error searching users: $e');
      return [];
    }
  }

  // Get user by ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      DataSnapshot snapshot =
          await _database.child('users').child(userId).get();
      if (snapshot.exists) {
        return UserModel.fromMap(
            userId, snapshot.value as Map<dynamic, dynamic>);
      }
      return null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  // Send friend request (ĐÃ SỬA - Kiểm tra đầy đủ)
  Future<bool> sendFriendRequest(String fromUserId, String toUserId) async {
    try {
      // Validate input
      if (fromUserId.isEmpty || toUserId.isEmpty || fromUserId == toUserId) {
        debugPrint('Invalid friend request: fromUserId=$fromUserId, toUserId=$toUserId');
        return false;
      }

      // 1. Kiểm tra đã là bạn bè chưa
      DataSnapshot friendsSnapshot = await _database
          .child('friends')
          .child(fromUserId)
          .child(toUserId)
          .get();
      
      if (friendsSnapshot.exists && friendsSnapshot.value == true) {
        debugPrint('Đã là bạn bè rồi');
        return false; // Đã là bạn bè
      }

      // 2. Lấy tất cả friend requests (tránh dùng orderByChild cần index)
      DataSnapshot requestsSnapshot = await _database
          .child('friendRequests')
          .get();

      if (requestsSnapshot.exists) {
        Map<dynamic, dynamic> requests =
            requestsSnapshot.value as Map<dynamic, dynamic>;
        
        // Kiểm tra tất cả requests (cả 2 chiều)
        for (var key in requests.keys) {
          var request = requests[key] as Map<dynamic, dynamic>;
          String reqFromUserId = request['fromUserId']?.toString() ?? '';
          String reqToUserId = request['toUserId']?.toString() ?? '';
          String status = request['status']?.toString() ?? '';
          
          // Kiểm tra request đã tồn tại (cả 2 chiều)
          if ((reqFromUserId == fromUserId && reqToUserId == toUserId) ||
              (reqFromUserId == toUserId && reqToUserId == fromUserId)) {
            if (status == 'pending') {
              debugPrint('Đã có lời mời kết bạn pending');
              return false; // Request already exists
            }
            if (status == 'accepted') {
              debugPrint('Đã chấp nhận lời mời rồi');
              return false; // Already accepted
            }
          }
        }
      }

      // 3. Tạo request mới
      DatabaseReference newRequestRef =
          _database.child('friendRequests').push();
      await newRequestRef.set({
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
      });

      debugPrint('Đã gửi lời mời kết bạn thành công');
      return true;
    } catch (e) {
      debugPrint('Error sending friend request: $e');
      return false;
    }
  }

  // Get friend requests for a user
  Stream<List<FriendRequestModel>> getFriendRequests(String userId) {
    return _database
        .child('friendRequests')
        .orderByChild('toUserId')
        .equalTo(userId)
        .onValue
        .map((event) {
      List<FriendRequestModel> requests = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> requestsMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        requestsMap.forEach((key, value) {
          var requestMap = value as Map<dynamic, dynamic>;
          if (requestMap['status'] == 'pending') {
            requests.add(FriendRequestModel.fromMap(key, requestMap));
          }
        });
      }
      return requests;
    });
  }

  // Accept friend request
  Future<bool> acceptFriendRequest(String requestId, String fromUserId,
      String toUserId) async {
    try {
      // Update request status
      await _database.child('friendRequests').child(requestId).update({
        'status': 'accepted',
      });

      // Add to friends list for both users
      await _database
          .child('friends')
          .child(toUserId)
          .child(fromUserId)
          .set(true);
      await _database
          .child('friends')
          .child(fromUserId)
          .child(toUserId)
          .set(true);

      return true;
    } catch (e) {
      print('Error accepting friend request: $e');
      return false;
    }
  }

  // Reject friend request
  Future<bool> rejectFriendRequest(String requestId) async {
    try {
      await _database.child('friendRequests').child(requestId).update({
        'status': 'rejected',
      });
      return true;
    } catch (e) {
      print('Error rejecting friend request: $e');
      return false;
    }
  }

  // Get friends list
  Stream<List<String>> getFriends(String userId) {
    return _database.child('friends').child(userId).onValue.map((event) {
      List<String> friends = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> friendsMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        friendsMap.forEach((key, value) {
          if (value == true) {
            friends.add(key);
          }
        });
      }
      return friends;
    });
  }

  // Remove friend
  Future<bool> removeFriend(String userId, String friendId) async {
    try {
      await _database.child('friends').child(userId).child(friendId).remove();
      await _database.child('friends').child(friendId).child(userId).remove();
      return true;
    } catch (e) {
      print('Error removing friend: $e');
      return false;
    }
  }

  // Get or create chat room
  Future<String?> getOrCreateChatRoom(String userId1, String userId2) async {
    try {
      // Check if room already exists
      DataSnapshot snapshot = await _database.child('chatRooms').get();
      if (snapshot.exists) {
        Map<dynamic, dynamic> roomsMap =
            snapshot.value as Map<dynamic, dynamic>;
        for (var key in roomsMap.keys) {
          var roomMap = roomsMap[key] as Map<dynamic, dynamic>;
          List<String> participants =
              List<String>.from(roomMap['participants'] ?? []);
          if (participants.contains(userId1) &&
              participants.contains(userId2) &&
              participants.length == 2) {
            return key; // Room exists
          }
        }
      }

      // Create new room
      DatabaseReference newRoomRef = _database.child('chatRooms').push();
      await newRoomRef.set({
        'participants': [userId1, userId2],
        'createdAt': DateTime.now().toIso8601String(),
      });

      return newRoomRef.key;
    } catch (e) {
      print('Error getting/creating chat room: $e');
      return null;
    }
  }

  // Get chat rooms for a user (only rooms with messages)
  Stream<List<ChatRoomModel>> getChatRooms(String userId) {
    return _database.child('chatRooms').onValue.map((event) {
      List<ChatRoomModel> rooms = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> roomsMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        roomsMap.forEach((key, value) {
          var roomMap = value as Map<dynamic, dynamic>;
          List<String> participants =
              List<String>.from(roomMap['participants'] ?? []);
          if (participants.contains(userId)) {
            // Check if room has messages
            // We'll check this in the UI by checking if lastMessage exists
            if (roomMap['lastMessage'] != null) {
              rooms.add(ChatRoomModel.fromMap(key, roomMap));
            }
          }
        });
      }
      // Sort by lastMessageAt descending
      rooms.sort((a, b) {
        if (a.lastMessageAt == null) return 1;
        if (b.lastMessageAt == null) return -1;
        return b.lastMessageAt!.compareTo(a.lastMessageAt!);
      });
      return rooms;
    });
  }

  // Send message
  Future<String?> sendMessage(MessageModel message) async {
    try {
      DatabaseReference newMessageRef =
          _database.child('messages').child(message.chatRoomId).push();
      await newMessageRef.set(message.toMap());

      // Update chat room last message
      await _database.child('chatRooms').child(message.chatRoomId).update({
        'lastMessage': message.content,
        'lastMessageAt': DateTime.now().toIso8601String(),
        'lastMessageSenderId': message.senderId,
      });

      // Update message status to sent
      await _database
          .child('messages')
          .child(message.chatRoomId)
          .child(newMessageRef.key!)
          .update({'status': 'sent'});

      return newMessageRef.key;
    } catch (e) {
      print('Error sending message: $e');
      return null;
    }
  }

  // Get messages for a chat room (limit 30)
  Stream<List<MessageModel>> getMessages(String chatRoomId) {
    return _database
        .child('messages')
        .child(chatRoomId)
        .orderByChild('createdAt')
        .limitToLast(30)
        .onValue
        .map((event) {
      List<MessageModel> messages = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> messagesMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        messagesMap.forEach((key, value) {
          messages.add(MessageModel.fromMap(key, value as Map<dynamic, dynamic>));
        });
      }
      // Sort by createdAt ascending
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return messages;
    });
  }

  // Tạo group chat
  Future<String?> createGroupChat(
    String creatorId,
    String creatorName,
    String groupName,
    List<String> memberIds,
  ) async {
    try {
      final participants = {
        creatorId,
        ...memberIds,
      }.toList();
      if (participants.length < 3) return null;

      DatabaseReference newRoomRef = _database.child('chatRooms').push();
      final nowIso = DateTime.now().toIso8601String();
      final creationMessage = 'Nhóm đã được tạo bởi $creatorName';
      await newRoomRef.set({
        'participants': participants,
        'createdAt': nowIso,
        'isGroup': true,
        'groupName': groupName.trim().isEmpty ? 'Nhóm mới' : groupName.trim(),
        'lastMessage': creationMessage,
        'lastMessageAt': nowIso,
        'lastMessageSenderId': creatorId,
      });

      // Ghi tin nhắn hệ thống tạo nhóm
      await _database.child('messages').child(newRoomRef.key!).push().set({
        'chatRoomId': newRoomRef.key,
        'senderId': creatorId,
        'type': 'text',
        'content': creationMessage,
        'status': 'sent',
        'createdAt': nowIso,
      });
      return newRoomRef.key;
    } catch (e) {
      debugPrint('Error create group chat: $e');
      return null;
    }
  }

  // Rời group
  Future<bool> leaveGroup(String roomId, String userId) async {
    try {
      DataSnapshot snapshot =
          await _database.child('chatRooms').child(roomId).get();
      if (!snapshot.exists) return false;

      Map<dynamic, dynamic> roomMap = snapshot.value as Map<dynamic, dynamic>;
      List<String> participants =
          List<String>.from(roomMap['participants'] ?? []);
      participants.remove(userId);

      if (participants.isEmpty) {
        await _database.child('chatRooms').child(roomId).remove();
        await _database.child('messages').child(roomId).remove();
        return true;
      }

      // Nếu nhóm còn <=2 người: đánh dấu hủy
      if (participants.length < 3) {
        final nowIso = DateTime.now().toIso8601String();
        const destroyMsg = 'Nhóm đã bị hủy (không đủ thành viên)';
        await _database.child('chatRooms').child(roomId).update({
          'participants': participants,
          'isDeleted': true,
          'lastMessage': destroyMsg,
          'lastMessageAt': nowIso,
          'lastMessageSenderId': 'system',
        });
        await _database.child('messages').child(roomId).push().set({
          'chatRoomId': roomId,
          'senderId': 'system',
          'type': 'text',
          'content': destroyMsg,
          'status': 'sent',
          'createdAt': nowIso,
        });
        return true;
      }

      await _database.child('chatRooms').child(roomId).update({
        'participants': participants,
      });

      // Nếu nhóm còn <=2 người, không xóa dữ liệu cũ, chỉ giữ lại (coi như chat thường)
      return true;
    } catch (e) {
      debugPrint('Error leave group: $e');
      return false;
    }
  }

  Future<ChatRoomModel?> getChatRoomById(String roomId) async {
    try {
      DataSnapshot snapshot =
          await _database.child('chatRooms').child(roomId).get();
      if (!snapshot.exists) return null;
      return ChatRoomModel.fromMap(
          roomId, snapshot.value as Map<dynamic, dynamic>);
    } catch (e) {
      debugPrint('Error getChatRoomById: $e');
      return null;
    }
  }

  Future<void> clearHistory(String roomId, String userId) async {
    try {
      await _database
          .child('chatRooms')
          .child(roomId)
          .child('clearedHistory')
          .child(userId)
          .set(DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Error clear history: $e');
    }
  }

  Future<DateTime?> getClearedAt(String roomId, String userId) async {
    try {
      final snapshot = await _database
          .child('chatRooms')
          .child(roomId)
          .child('clearedHistory')
          .child(userId)
          .get();
      if (!snapshot.exists) return null;
      return DateTime.parse(snapshot.value.toString());
    } catch (_) {
      return null;
    }
  }

  // Update message status (seen)
  Future<bool> markMessageAsSeen(String chatRoomId, String messageId) async {
    try {
      await _database
          .child('messages')
          .child(chatRoomId)
          .child(messageId)
          .update({'status': 'seen'});
      return true;
    } catch (e) {
      print('Error marking message as seen: $e');
      return false;
    }
  }

  // Mark all messages in room as seen for a user
  Future<void> markAllMessagesAsSeen(
      String chatRoomId, String userId) async {
    try {
      DataSnapshot snapshot = await _database
          .child('messages')
          .child(chatRoomId)
          .get();
      if (snapshot.exists) {
        Map<dynamic, dynamic> messagesMap =
            snapshot.value as Map<dynamic, dynamic>;
        messagesMap.forEach((key, value) {
          var messageMap = value as Map<dynamic, dynamic>;
          // Only mark as seen if not sent by current user
          if (messageMap['senderId'] != userId &&
              messageMap['status'] != 'seen') {
            _database
                .child('messages')
                .child(chatRoomId)
                .child(key)
                .update({'status': 'seen'});
          }
        });
      }
    } catch (e) {
      print('Error marking all messages as seen: $e');
    }
  }

  // Ban user (khoá tài khoản, không xóa dữ liệu)
  Future<bool> banUser(String userId) async {
    try {
      await _database.child('users').child(userId).update({
        'isBanned': true,
        'isOnline': false,
      });
      return true;
    } catch (e) {
      debugPrint('Error ban user: $e');
      return false;
    }
  }

  Future<bool> unbanUser(String userId) async {
    try {
      await _database.child('users').child(userId).update({
        'isBanned': false,
      });
      return true;
    } catch (e) {
      debugPrint('Error unban user: $e');
      return false;
    }
  }

  // Online status
  Future<void> setUserOnline(String userId, bool online) async {
    try {
      await _database.child('users').child(userId).update({'isOnline': online});
    } catch (e) {
      debugPrint('Error setUserOnline: $e');
    }
  }

  // Admin: Get all chat rooms
  Stream<List<ChatRoomModel>> getAllChatRooms() {
    return _database.child('chatRooms').onValue.map((event) {
      List<ChatRoomModel> rooms = [];
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> roomsMap =
            event.snapshot.value as Map<dynamic, dynamic>;
        roomsMap.forEach((key, value) {
          rooms.add(ChatRoomModel.fromMap(key, value as Map<dynamic, dynamic>));
        });
      }
      // Sort by lastMessageAt descending
      rooms.sort((a, b) {
        if (a.lastMessageAt == null) return 1;
        if (b.lastMessageAt == null) return -1;
        return b.lastMessageAt!.compareTo(a.lastMessageAt!);
      });
      return rooms;
    });
  }

  // Admin: Delete chat room
  Future<bool> deleteChatRoom(String chatRoomId) async {
    try {
      // Delete room
      await _database.child('chatRooms').child(chatRoomId).remove();
      // Delete all messages in room
      await _database.child('messages').child(chatRoomId).remove();
      return true;
    } catch (e) {
      print('Error deleting chat room: $e');
      return false;
    }
  }
}
