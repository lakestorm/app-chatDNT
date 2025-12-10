// lib/screens/chat_list_screen.dart
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../services/firebase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'chat_screen.dart';
import 'group_chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  final UserModel currentUser;

  const ChatListScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _firebaseService = FirebaseService();
  List<String> _friends = [];
  bool _loadingFriends = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    setState(() => _loadingFriends = true);
    final ids = await _firebaseService.getFriends(widget.currentUser.id!).first;
    _friends = ids;
    setState(() => _loadingFriends = false);
  }

  Future<List<UserModel>> _loadUsers(List<String> userIds) async {
    List<UserModel> users = [];
    for (String id in userIds) {
      final user = await _firebaseService.getUserById(id);
      if (user != null) users.add(user);
    }
    return users;
  }

  void _openCreateGroup() async {
    if (_loadingFriends) return;
    final friends = await _loadUsers(_friends);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CreateGroupSheet(
        friends: friends,
        onCreate: (name, selectedIds) async {
          final roomId = await _firebaseService.createGroupChat(
            widget.currentUser.id!,
            widget.currentUser.username,
            name,
            selectedIds,
          );
          if (!mounted) return;
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(roomId != null
                  ? 'Đã tạo nhóm'
                  : 'Tạo nhóm thất bại (cần >=3 thành viên)'),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<ChatRoomModel>>(
        stream: _firebaseService.getChatRooms(widget.currentUser.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('Chưa có cuộc hội thoại nào'),
            );
          }

          List<ChatRoomModel> rooms = snapshot.data!;
          rooms = rooms.where(_isRoomVisible).toList();

          if (rooms.isEmpty) {
            return const Center(child: Text('Chưa có cuộc hội thoại nào'));
          }

          return ListView.builder(
            itemCount: rooms.length,
            itemBuilder: (context, index) {
              ChatRoomModel room = rooms[index];
              final isUnread = _isRoomUnread(room);

              if (room.isGroup) {
                return ListTile(
                  leading: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.deepPurple[100],
                    child: const Icon(Icons.groups, color: Colors.deepPurple),
                  ),
                  title: Text(
                    room.groupName ?? 'Nhóm',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isUnread ? Colors.deepPurple : null,
                    ),
                  ),
                  subtitle: Text(
                    room.lastMessage ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _buildTrailing(room, isUnread),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroupChatScreen(
                          currentUser: widget.currentUser,
                          roomId: room.id!,
                        ),
                      ),
                    );
                  },
                );
              }

              // 1-1 chat: load other user
              String otherUserId =
                  room.participants.firstWhere((id) => id != widget.currentUser.id);

              return FutureBuilder<UserModel?>(
                future: _firebaseService.getUserById(otherUserId),
                builder: (context, userSnapshot) {
                  if (userSnapshot.connectionState == ConnectionState.waiting) {
                    return const ListTile(
                      leading: CircularProgressIndicator(),
                    );
                  }

                  UserModel? otherUser = userSnapshot.data;
                  if (otherUser == null) {
                    return const SizedBox.shrink();
                  }

                  return ListTile(
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: otherUser.imageUrl != null
                              ? CachedNetworkImageProvider(otherUser.imageUrl!)
                              : null,
                          child: otherUser.imageUrl == null
                              ? const Icon(Icons.person, size: 30)
                              : null,
                        ),
                        if (otherUser.isOnline)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      otherUser.username,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isUnread ? Colors.deepPurple : null,
                      ),
                    ),
                    subtitle: Text(
                      room.lastMessage ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: _buildTrailing(room, isUnread),
                    tileColor: isUnread ? Colors.deepPurple.withOpacity(0.05) : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            currentUser: widget.currentUser,
                            otherUser: otherUser,
                            chatRoomId: room.id,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: widget.currentUser.isAdmin
          ? null
          : FloatingActionButton(
          onPressed: _openCreateGroup,
              child: const Icon(Icons.group_add),
            ),
    );
  }

  String _formatTime(DateTime dateTime) {
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      // Today - show time
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      // Yesterday
      return 'Hôm qua';
    } else {
      // Other days
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  bool _isRoomUnread(ChatRoomModel room) {
    if (room.lastMessageAt == null) return false;
    if (room.lastMessageSenderId == widget.currentUser.id) return false;
    final lastSeen = room.lastSeen?[widget.currentUser.id];
    if (lastSeen == null) return true;
    return room.lastMessageAt!.isAfter(lastSeen);
  }

  bool _isRoomVisible(ChatRoomModel room) {
    if (room.lastMessageAt == null) return false;
    final cleared = room.clearedHistory?[widget.currentUser.id];
    if (cleared != null && !room.lastMessageAt!.isAfter(cleared)) {
      return false;
    }
    return true;
  }

  Widget _buildTrailing(ChatRoomModel room, bool isUnread) {
    final timeText = room.lastMessageAt != null ? _formatTime(room.lastMessageAt!) : '';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (timeText.isNotEmpty)
          Text(
            timeText,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        const SizedBox(height: 4),
        if (isUnread)
          const CircleAvatar(
            radius: 5,
            backgroundColor: Colors.red,
          ),
      ],
    );
  }
}

class _CreateGroupSheet extends StatefulWidget {
  final List<UserModel> friends;
  final Future<void> Function(String name, List<String> memberIds) onCreate;

  const _CreateGroupSheet({
    required this.friends,
    required this.onCreate,
  });

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selected = {};
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tạo nhóm mới',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên nhóm',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 260,
                child: widget.friends.isEmpty
                    ? const Center(child: Text('Chưa có bạn bè để thêm'))
                    : ListView.builder(
                        itemCount: widget.friends.length,
                        itemBuilder: (context, index) {
                          final user = widget.friends[index];
                          final selected = _selected.contains(user.id);
                          return CheckboxListTile(
                            value: selected,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) {
                                  _selected.add(user.id!);
                                } else {
                                  _selected.remove(user.id);
                                }
                              });
                            },
                            title: Text(user.username),
                            subtitle: Text(user.email),
                            secondary: CircleAvatar(
                              backgroundColor: Colors.grey[300],
                              backgroundImage: user.imageUrl != null
                                  ? CachedNetworkImageProvider(user.imageUrl!)
                                  : null,
                              child: user.imageUrl == null
                                  ? const Icon(Icons.person)
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _creating
                      ? null
                      : () async {
                          if (_selected.length + 1 < 3) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Nhóm cần ít nhất 3 thành viên')),
                            );
                            return;
                          }
                          setState(() => _creating = true);
                          await widget.onCreate(
                            _nameController.text,
                            _selected.toList(),
                          );
                          if (mounted) setState(() => _creating = false);
                        },
                  child: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Tạo nhóm'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


