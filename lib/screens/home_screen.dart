// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import '../models/user_model.dart';
// Bỏ import 'firebase_service.dart' (Không cần ở đây nữa)
import 'admin_panel_screen.dart';
import 'login_screen.dart';
import 'chat_list_screen.dart';
import 'friends_screen.dart';
import 'search_screen.dart';
import 'edit_profile_screen.dart';
import '../services/firebase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class HomeScreen extends StatefulWidget {
  final UserModel currentUser;

  const HomeScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late UserModel _currentUser;
  final _firebaseService = FirebaseService();

  @override
  void initState() {
    super.initState();
    _currentUser = widget.currentUser;
    WidgetsBinding.instance.addObserver(this);
    _setOnline(true);
  }

  @override
  void dispose() {
    _setOnline(false);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (_currentUser.id == null) return;
    if (state == AppLifecycleState.resumed) {
      _setOnline(true);
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _setOnline(false);
    }
  }

  // ĐÃ SỬA HÀM NÀY
  Future<void> _logout(BuildContext context) async {
    await _setOnline(false);
    // Không cần gọi service, chỉ cần điều hướng về màn hình Login
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  Widget _getBody() {
    switch (_currentIndex) {
      case 0:
        return ChatListScreen(currentUser: _currentUser);
      case 1:
        return FriendsScreen(currentUser: _currentUser);
      case 2:
        return SearchScreen(currentUser: _currentUser);
      case 3:
        return _buildProfileTab();
      default:
        return ChatListScreen(currentUser: _currentUser);
    }
  }

  Future<void> _setOnline(bool online) async {
    if (_currentUser.id == null) return;
    await _firebaseService.setUserOnline(_currentUser.id!, online);
  }

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 80,
              backgroundColor: Colors.grey[300],
              backgroundImage: _currentUser.imageUrl != null
                  ? CachedNetworkImageProvider(_currentUser.imageUrl!)
                  : null,
              child: _currentUser.imageUrl == null
                  ? const Icon(Icons.person, size: 80)
                  : null,
            ),
            const SizedBox(height: 24),
            Text(
              'Xin chào, ${_currentUser.username}!',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _currentUser.email,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _currentUser.isAdmin ? Colors.red : Colors.blue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _currentUser.isAdmin ? 'ADMIN' : 'USER',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 40),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Thông tin tài khoản',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    _buildInfoRow('Username', _currentUser.username),
                    _buildInfoRow('Email', _currentUser.email),
                    _buildInfoRow(
                      'Ngày tạo',
                      '${_currentUser.createdAt.day}/${_currentUser.createdAt.month}/${_currentUser.createdAt.year}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final updatedUser = await Navigator.push<UserModel?>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditProfileScreen(user: _currentUser),
                    ),
                  );
                  if (updatedUser != null && mounted) {
                    setState(() {
                      _currentUser = updatedUser;
                    });
                  }
                },
                icon: const Icon(Icons.edit),
                label: const Text(
                  'Chỉnh sửa hồ sơ',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Đăng xuất',
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Admin: giữ trang quản lý + trang cá nhân (hồ sơ & đăng xuất)
    if (_currentUser.isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_currentIndex == 0 ? 'Quản lý' : 'Cá nhân'),
          centerTitle: true,
        ),
        body: _currentIndex == 0
            ? const AdminPanelScreen()
            : _buildProfileTab(),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.admin_panel_settings),
              label: 'Quản lý',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Cá nhân',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        centerTitle: true,
      ),
      body: _getBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Bạn bè',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Tìm kiếm',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'Tin nhắn';
      case 1:
        return 'Bạn bè';
      case 2:
        return 'Tìm kiếm';
      case 3:
        return 'Cá nhân';
      default:
        return 'Trang chủ';
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(value),
        ],
      ),
    );
  }
}
