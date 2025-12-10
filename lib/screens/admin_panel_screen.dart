// lib/screens/admin_panel_screen.dart
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../services/firebase_service.dart';
import '../widgets/user_card.dart';
// ĐÃ THÊM: Import để thêm người dùng
import 'register_screen.dart';
import 'admin_chat_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({Key? key}) : super(key: key);

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  final _firebaseService = FirebaseService();
  late TabController _tabController;
  int _selectedTab = 0; // 0: Users, 1: Chat Rooms
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedTab = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _showEditDialog(UserModel user) {
    final usernameController = TextEditingController(text: user.username);
    final emailController = TextEditingController(text: user.email);
    // Chúng ta không sửa mật khẩu ở đây
    // Chúng ta sẽ cho admin tự sửa `isAdmin` trong database
    final widgetContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sửa người dùng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Mật khẩu và isAdmin sẽ được giữ nguyên
              UserModel updatedUser = user.copyWith(
                username: usernameController.text,
                email: emailController.text,
              );

              bool success = await _firebaseService.updateUser(
                user.id!,
                updatedUser,
              );

              // Close dialog using dialog's context (safe - dialog is still mounted)
              // ignore: use_build_context_synchronously
              Navigator.of(dialogContext).pop();

              // Use widget's context for snackbar, but check mounted first
              if (!mounted) return;
              // ignore: use_build_context_synchronously
              ScaffoldMessenger.of(widgetContext).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Cập nhật thành công!' : 'Cập nhật thất bại!',
                  ),
                ),
              );
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showBanDialog(UserModel user) {
    final widgetContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ban người dùng'),
        content: Text(
            'Bạn có chắc muốn khóa tài khoản "${user.username}"?\nTài khoản này sẽ không đăng nhập được nữa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              bool success = await _firebaseService.banUser(user.id!);

              // Close dialog using dialog's context (safe - dialog is still mounted)
              // ignore: use_build_context_synchronously
              Navigator.of(dialogContext).pop();

              // Use widget's context for snackbar, but check mounted first
              if (!mounted) return;
              // ignore: use_build_context_synchronously
              ScaffoldMessenger.of(widgetContext).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Đã ban tài khoản' : 'Ban thất bại!',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Ban'),
          ),
        ],
      ),
    );
  }

  void _showUnbanDialog(UserModel user) {
    final widgetContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gỡ ban người dùng'),
        content: Text('Bạn có chắc muốn gỡ ban "${user.username}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              bool success = await _firebaseService.unbanUser(user.id!);
              Navigator.of(dialogContext).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(widgetContext).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Đã gỡ ban' : 'Gỡ ban thất bại!',
                  ),
                ),
              );
            },
            child: const Text('Gỡ ban'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(UserModel user) {
    final widgetContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa tài khoản'),
        content: Text('Bạn có chắc muốn xóa tài khoản "${user.username}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              bool success = await _firebaseService.deleteUser(user.id!);
              Navigator.of(dialogContext).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(widgetContext).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Đã xóa tài khoản' : 'Xóa thất bại!',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  // HÀM MỚI ĐỂ THÊM NGƯỜI DÙNG TỪ ADMIN PANEL
  // (Chúng ta tái sử dụng RegisterScreen cho đơn giản)
  void _showAddUserScreen() {
     Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedTab == 0 ? 'Quản lý người dùng' : 'Quản lý cuộc hội thoại'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Người dùng'),
            Tab(icon: Icon(Icons.chat), text: 'Cuộc hội thoại'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildUsersTab(),
          _buildChatRoomsTab(),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              onPressed: _showAddUserScreen,
              tooltip: 'Thêm người dùng',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Tìm kiếm theo tên hoặc email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (value) {
              setState(() => _searchQuery = value.toLowerCase());
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            stream: _firebaseService.getAllUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Lỗi: ${snapshot.error}'));
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Text('Không có người dùng nào'),
                );
              }

              List<UserModel> users = snapshot.data!;

              if (_searchQuery.isNotEmpty) {
                users = users.where((u) {
                  return u.username.toLowerCase().contains(_searchQuery) ||
                      u.email.toLowerCase().contains(_searchQuery);
                }).toList();
              }

              if (users.isEmpty) {
                return const Center(child: Text('Không tìm thấy kết quả'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  return UserCard(
                    user: users[index],
                    onEdit: () => _showEditDialog(users[index]),
                    onBan: () => _showBanDialog(users[index]),
                    onUnban: () => _showUnbanDialog(users[index]),
                    onDeleteAccount: () => _showDeleteAccountDialog(users[index]),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChatRoomsTab() {
    return StreamBuilder<List<ChatRoomModel>>(
      stream: _firebaseService.getAllChatRooms(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Lỗi: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('Không có cuộc hội thoại nào'),
          );
        }

        List<ChatRoomModel> rooms = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rooms.length,
          itemBuilder: (context, index) {
            ChatRoomModel room = rooms[index];
            return FutureBuilder<List<UserModel>>(
              future: _loadParticipants(room.participants),
              builder: (context, participantsSnapshot) {
                if (participantsSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const ListTile(
                    leading: CircularProgressIndicator(),
                  );
                }

                List<UserModel> participants =
                    participantsSnapshot.data ?? [];
                String roomTitle = participants.map((u) => u.username).join(' & ');

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: participants.length == 2
                        ? Stack(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.grey[300],
                                backgroundImage: participants[0].imageUrl != null
                                    ? CachedNetworkImageProvider(
                                        participants[0].imageUrl!)
                                    : null,
                                child: participants[0].imageUrl == null
                                    ? const Icon(Icons.person)
                                    : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage:
                                      participants.length > 1 &&
                                              participants[1].imageUrl != null
                                          ? CachedNetworkImageProvider(
                                              participants[1].imageUrl!)
                                          : null,
                                  child: participants.length > 1 &&
                                          participants[1].imageUrl == null
                                      ? const Icon(Icons.person)
                                      : null,
                                ),
                              ),
                            ],
                          )
                        : const Icon(Icons.group),
                    title: Text(roomTitle),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Room ID: ${room.id}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontFamily: 'monospace',
                            color: Colors.grey,
                          ),
                        ),
                        if (room.lastMessage != null)
                          Text(
                            room.lastMessage!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                    trailing: room.lastMessageAt != null
                        ? Text(
                            '${room.lastMessageAt!.day}/${room.lastMessageAt!.month} ${room.lastMessageAt!.hour}:${room.lastMessageAt!.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          )
                        : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminChatScreen(chatRoom: room),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<UserModel>> _loadParticipants(List<String> userIds) async {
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
