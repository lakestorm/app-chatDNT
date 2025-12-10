// lib/screens/friends_screen.dart
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/friend_request_model.dart';
import '../services/firebase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'chat_screen.dart';

class FriendsScreen extends StatefulWidget {
  final UserModel currentUser;

  const FriendsScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _firebaseService = FirebaseService();
  int _selectedIndex = 0; // 0: Friends, 1: Requests

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Column(
        children: [
          // Tab bar
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIndex = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _selectedIndex == 0
                              ? Colors.blue
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      'Bạn bè',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _selectedIndex == 0 ? Colors.blue : Colors.grey,
                        fontWeight: _selectedIndex == 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIndex = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _selectedIndex == 1
                              ? Colors.blue
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      'Lời mời',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _selectedIndex == 1 ? Colors.blue : Colors.grey,
                        fontWeight: _selectedIndex == 1
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Content
          Expanded(
            child: _selectedIndex == 0 ? _buildFriendsList() : _buildRequestsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsList() {
    return StreamBuilder<List<String>>(
      stream: _firebaseService.getFriends(widget.currentUser.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('Chưa có bạn bè nào'),
          );
        }

        List<String> friendIds = snapshot.data!;

        return FutureBuilder<List<UserModel>>(
          future: _loadUsers(friendIds),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            List<UserModel> friends = userSnapshot.data ?? [];

            return ListView.builder(
              itemCount: friends.length,
              itemBuilder: (context, index) {
                UserModel friend = friends[index];
                return ListTile(
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.grey[300],
                    backgroundImage: friend.imageUrl != null
                        ? CachedNetworkImageProvider(friend.imageUrl!)
                        : null,
                    child: friend.imageUrl == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Row(
                    children: [
                      Text(friend.username),
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: friend.isOnline ? Colors.green : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(friend.email),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chat),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                currentUser: widget.currentUser,
                                otherUser: friend,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.person_remove, color: Colors.red),
                        onPressed: () async {
                          bool? confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Xóa bạn bè'),
                              content: Text('Bạn có chắc muốn xóa ${friend.username} khỏi danh sách bạn bè?'),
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

                          if (confirm == true) {
                            bool success = await _firebaseService.removeFriend(
                              widget.currentUser.id!,
                              friend.id!,
                            );
                            if (!mounted) return;
                            // ignore: use_build_context_synchronously
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success ? 'Đã xóa bạn bè' : 'Lỗi khi xóa bạn bè',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          currentUser: widget.currentUser,
                          otherUser: friend,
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
    );
  }

  Widget _buildRequestsList() {
    return StreamBuilder<List<FriendRequestModel>>(
      stream: _firebaseService.getFriendRequests(widget.currentUser.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('Không có lời mời kết bạn nào'),
          );
        }

        List<FriendRequestModel> requests = snapshot.data!;

        return ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            FriendRequestModel request = requests[index];
            return FutureBuilder<UserModel?>(
              future: _firebaseService.getUserById(request.fromUserId),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const ListTile(
                    leading: CircularProgressIndicator(),
                  );
                }

                UserModel? user = userSnapshot.data;
                if (user == null) {
                  return const SizedBox.shrink();
                }

                return ListTile(
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.grey[300],
                    backgroundImage: user.imageUrl != null
                        ? CachedNetworkImageProvider(user.imageUrl!)
                        : null,
                    child: user.imageUrl == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(user.username),
                  subtitle: Text(user.email),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () async {
                          bool success = await _firebaseService
                              .acceptFriendRequest(
                            request.id!,
                            request.fromUserId,
                            request.toUserId,
                          );
                          if (!mounted) return;
                          // ignore: use_build_context_synchronously
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? 'Đã chấp nhận lời mời'
                                    : 'Lỗi khi chấp nhận',
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () async {
                          bool success =
                              await _firebaseService.rejectFriendRequest(
                            request.id!,
                          );
                          if (!mounted) return;
                          // ignore: use_build_context_synchronously
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? 'Đã từ chối lời mời'
                                    : 'Lỗi khi từ chối',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<UserModel>> _loadUsers(List<String> userIds) async {
    List<UserModel> users = [];
    for (String userId in userIds) {
      UserModel? user = await _firebaseService.getUserById(userId);
      if (user != null) {
        users.add(user);
      }
    }
    return users;
  }
}

