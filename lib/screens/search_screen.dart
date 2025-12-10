// lib/screens/search_screen.dart
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SearchScreen extends StatefulWidget {
  final UserModel currentUser;

  const SearchScreen({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  final _firebaseService = FirebaseService();
  List<UserModel> _searchResults = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    List<UserModel> results = await _firebaseService.searchUsers(query);
    
    // Filter out current user và ẩn admin khỏi user thường
    results = results
        .where((user) =>
            user.id != widget.currentUser.id &&
            (!user.isAdmin || widget.currentUser.isAdmin))
        .toList();

    setState(() {
      _searchResults = results;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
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
                          _searchUsers('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                _searchUsers(value);
              },
            ),
          ),
          Expanded(
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _searchResults.isEmpty
                    ? Center(
                        child: Text(
                          _searchController.text.isEmpty
                              ? 'Nhập từ khóa để tìm kiếm'
                              : 'Không tìm thấy kết quả',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          UserModel user = _searchResults[index];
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
                            title: Row(
                              children: [
                                Text(user.username),
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: user.isOnline ? Colors.green : Colors.grey,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(user.email),
                            trailing: IconButton(
                              icon: const Icon(Icons.person_add),
                              onPressed: widget.currentUser.isAdmin
                                ? null
                                : () async {
                                    if (widget.currentUser.id == null ||
                                        user.id == null) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Lỗi: Không tìm thấy ID người dùng'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                      return;
                                    }

                                    final success = await _firebaseService
                                        .sendFriendRequest(
                                      widget.currentUser.id!,
                                      user.id!,
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(success
                                            ? 'Đã gửi lời mời kết bạn'
                                            : 'Không thể gửi lời mời. Có thể đã gửi trước đó hoặc đã là bạn bè.'),
                                        backgroundColor:
                                            success ? Colors.green : Colors.orange,
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                  },
                            ),
                            onTap: () async {
                              // Show options: Add friend or View profile
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(user.username),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (user.imageUrl != null)
                                        CircleAvatar(
                                          radius: 40,
                                          backgroundImage:
                                              CachedNetworkImageProvider(
                                                  user.imageUrl!),
                                        ),
                                      const SizedBox(height: 16),
                                      Text('Email: ${user.email}'),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Hủy'),
                                    ),
                                    ElevatedButton(
                                      onPressed: widget.currentUser.isAdmin
                                          ? null
                                          : () async {
                                              Navigator.pop(context);
                                              
                                              // Kiểm tra ID hợp lệ
                                              if (widget.currentUser.id == null || user.id == null) {
                                                if (!mounted) return;
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(
                                                    content: Text('Lỗi: Không tìm thấy ID người dùng'),
                                                    backgroundColor: Colors.red,
                                                  ),
                                                );
                                                return;
                                              }
                                              
                                              final success =
                                                  await _firebaseService.sendFriendRequest(
                                                widget.currentUser.id!,
                                                user.id!,
                                              );
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      success ? 'Đã gửi lời mời kết bạn' : 'Không thể gửi lời mời. Có thể đã gửi trước đó hoặc đã là bạn bè.'),
                                                  backgroundColor: success ? Colors.green : Colors.orange,
                                                  duration: const Duration(seconds: 3),
                                                ),
                                              );
                                            },
                                      child: const Text('Gửi lời mời'),
                                    ),
                                  ],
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
  }
}

