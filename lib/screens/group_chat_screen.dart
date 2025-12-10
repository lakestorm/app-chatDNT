import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/user_model.dart';
import '../models/message_model.dart';
import '../models/chat_room_model.dart';
import '../services/firebase_service.dart';
import '../services/cloudinary_service.dart';

class GroupChatScreen extends StatefulWidget {
  final UserModel currentUser;
  final String roomId;

  const GroupChatScreen({
    super.key,
    required this.currentUser,
    required this.roomId,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _messageController = TextEditingController();
  final _firebaseService = FirebaseService();
  final _cloudinaryService = CloudinaryService();
  final _imagePicker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  ChatRoomModel? _room;
  List<UserModel> _participants = [];
  bool _loading = true;
  DateTime? _clearedAt;

  final List<String> _icons = [
    '😀','😃','😄','😁','😆','😅','🤣','😂','🙂','🙃','😉','😊','😇','🥰','😍','🤩',
    '😘','😗','😚','😙','😋','😛','😜','🤪','😝','🤑','🤗','🤭','🤫','🤔','🤐','🤨',
    '😐','😑','😶','😏','😒','🙄','😬','🤥','😌','😔','😪','🤤','😴','😷','🤒','🤕',
    '🤢','🤮','🤧','🥵','🥶','😵','🤯','🤠','🥳','😎','🤓','🧐','😕','😟','🙁','😮',
    '😯','😲','😳','🥺','😦','😧','😨','😰','😥','😢','😭','😱','😖','😣','😞','😓',
    '😩','😫','🥱','😤','😡','😠','🤬','💀','☠️','💩','🤡','👻','👽','👾','🤖','❤️',
    '💛','💚','💙','💜','🖤','🤍','🤎','💯','💥','💫','💦','💨','💣','💬','💭'
  ];

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    final room = await _firebaseService.getChatRoomById(widget.roomId);
    if (room == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tìm thấy phòng chat')),
        );
        Navigator.pop(context);
      }
      return;
    }
    final users = await _loadUsers(room.participants);
    if (!mounted) return;
    setState(() {
      _room = room;
      _participants = users;
      _loading = false;
      _clearedAt = room.clearedHistory?[widget.currentUser.id];
    });
    _firebaseService.updateRoomLastSeen(widget.roomId, widget.currentUser.id!);
    _firebaseService.markAllMessagesAsSeen(widget.roomId, widget.currentUser.id!);
  }

  Future<List<UserModel>> _loadUsers(List<String> ids) async {
    final list = <UserModel>[];
    for (final id in ids) {
      final u = await _firebaseService.getUserById(id);
      if (u != null) list.add(u);
    }
    return list;
  }

  Future<void> _sendText() async {
    await _sendMessageContent(_messageController.text.trim(), MessageType.text);
  }

  Future<void> _leaveGroup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rời nhóm'),
        content: const Text('Bạn có chắc muốn rời nhóm này?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Rời nhóm'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final ok = await _firebaseService.leaveGroup(widget.roomId, widget.currentUser.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Đã rời nhóm' : 'Rời nhóm thất bại')),
    );
    Navigator.pop(context);
  }

  Future<void> _sendImage() async {
    if (_room?.isDeleted == true) return;
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile == null) return;
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final url = await _cloudinaryService.uploadImage(File(pickedFile.path));
      if (mounted) Navigator.pop(context);
      if (url != null) {
        await _sendMessageContent(url, MessageType.image);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lỗi upload ảnh')),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  void _showIconPicker() {
    if (_room?.isDeleted == true) return;
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        height: 300,
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: _icons.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () {
                Navigator.pop(context);
                _sendMessageContent(_icons[index], MessageType.icon);
              },
              child: Container(
                alignment: Alignment.center,
                child: Text(
                  _icons[index],
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _sendMessageContent(String content, MessageType type) async {
    if (content.trim().isEmpty || _room == null) return;
    if (_room?.isDeleted == true) return;
    final msg = MessageModel(
      chatRoomId: widget.roomId,
      senderId: widget.currentUser.id!,
      type: type,
      content: content.trim(),
      status: MessageStatus.sending,
    );
    final id = await _firebaseService.sendMessage(msg);
    if (id != null && mounted) {
      if (type == MessageType.text) _messageController.clear();
      await _firebaseService.updateRoomLastSeen(
          widget.roomId, widget.currentUser.id!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _clearHistory() async {
    await _firebaseService.clearHistory(widget.roomId, widget.currentUser.id!);
    if (!mounted) return;
    setState(() {
      _clearedAt = DateTime.now();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã xóa lịch sử chat (máy bạn)')),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_room?.groupName ?? 'Nhóm'),
        actions: [
          IconButton(
            onPressed: _clearHistory,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa lịch sử',
          ),
          IconButton(
            onPressed: _leaveGroup,
            icon: const Icon(Icons.logout),
            tooltip: 'Rời nhóm',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_room?.isDeleted == true)
            Container(
              width: double.infinity,
              color: Colors.red[50],
              padding: const EdgeInsets.all(12),
              child: const Text(
                'Nhóm đã bị hủy',
                style: TextStyle(color: Colors.red),
              ),
            ),
          if (_participants.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _participants
                    .map((u) => Chip(label: Text(u.username)))
                    .toList(),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _firebaseService.getMessages(widget.roomId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var messages = snapshot.data ?? [];
                if (_clearedAt != null) {
                  messages = messages
                      .where((m) => m.createdAt.isAfter(_clearedAt!))
                      .toList();
                }
                final userMap = {for (var u in _participants) u.id!: u};
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final m = messages[index];
                    final isMe = m.senderId == widget.currentUser.id;
                    final senderName =
                        isMe ? 'Bạn' : (userMap[m.senderId]?.username ?? 'Người dùng');
                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin:
                            const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue : Colors.grey[300],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.7,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMe)
                              Text(
                                senderName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            if (m.type == MessageType.image)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: m.content,
                                  width: 200,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else if (m.type == MessageType.icon)
                              Text(
                                m.content,
                                style: const TextStyle(fontSize: 40),
                              )
                            else
                              Text(
                                m.content,
                                style: TextStyle(
                                  color: isMe ? Colors.white : Colors.black87,
                                  fontSize: 16,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '${m.createdAt.hour.toString().padLeft(2, '0')}:${m.createdAt.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: isMe ? Colors.white70 : Colors.black54,
                                fontSize: 12,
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
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.emoji_emotions),
                    onPressed: _showIconPicker,
                  ),
                  IconButton(
                    icon: const Icon(Icons.image),
                    onPressed: _sendImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      enabled: !(_room?.isDeleted ?? false),
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _sendText(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send),
                    color: Colors.blue,
                    onPressed: _room?.isDeleted == true ? null : _sendText,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

