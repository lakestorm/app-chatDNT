// lib/screens/admin_chat_screen.dart
import 'package:flutter/material.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminChatScreen extends StatelessWidget {
  final ChatRoomModel chatRoom;

  const AdminChatScreen({Key? key, required this.chatRoom}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    // Get participants info
    return FutureBuilder<List<UserModel>>(
      future: _loadParticipants(firebaseService, chatRoom.participants),
      builder: (context, participantsSnapshot) {
        if (participantsSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Xem cuộc hội thoại'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        List<UserModel> participants = participantsSnapshot.data ?? [];
        String roomTitle = participants.map((u) => u.username).join(' & ');

        return Scaffold(
          appBar: AppBar(
            title: Text(roomTitle),
            actions: [
              PopupMenuButton(
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Xóa cuộc hội thoại'),
                      ],
                    ),
                  ),
                ],
                onSelected: (value) async {
                  if (value == 'delete') {
                    bool? confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Xóa cuộc hội thoại'),
                        content: const Text(
                          'Bạn có chắc muốn xóa cuộc hội thoại này? Hành động này không thể hoàn tác.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Hủy'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            child: const Text('Xóa'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && chatRoom.id != null) {
                      bool success = await firebaseService.deleteChatRoom(
                        chatRoom.id!,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Đã xóa cuộc hội thoại'
                                : 'Lỗi khi xóa cuộc hội thoại',
                          ),
                        ),
                      );
                      Navigator.pop(context);
                    }
                  }
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Room info
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.grey[200],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Room ID: ${chatRoom.id}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: participants.map((user) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.grey[300],
                                backgroundImage: user.imageUrl != null
                                    ? CachedNetworkImageProvider(user.imageUrl!)
                                    : null,
                                child: user.imageUrl == null
                                    ? const Icon(Icons.person)
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Text(user.username),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              // Messages (read-only)
              Expanded(
                child: StreamBuilder<List<MessageModel>>(
                  stream: chatRoom.id != null
                      ? firebaseService.getMessages(chatRoom.id!)
                      : Stream.value([]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text('Chưa có tin nhắn nào'),
                      );
                    }

                    List<MessageModel> messages = snapshot.data!;
                    Map<String, UserModel> userMap = {};
                    for (var user in participants) {
                      userMap[user.id!] = user;
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        MessageModel message = messages[index];
                        UserModel? sender = userMap[message.senderId];
                        String senderName = sender?.username ?? 'Unknown';

                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 8,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(18),
                            ),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.7,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  senderName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (message.type == MessageType.image)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: CachedNetworkImage(
                                      imageUrl: message.content,
                                      width: 200,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                else if (message.type == MessageType.icon)
                                  Text(
                                    message.content,
                                    style: const TextStyle(fontSize: 40),
                                  )
                                else
                                  Text(
                                    message.content,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  '${message.createdAt.day}/${message.createdAt.month}/${message.createdAt.year} ${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<List<UserModel>> _loadParticipants(
      FirebaseService service, List<String> userIds) async {
    List<UserModel> users = [];
    for (String userId in userIds) {
      UserModel? user = await service.getUserById(userId);
      if (user != null) {
        users.add(user);
      }
    }
    return users;
  }
}

