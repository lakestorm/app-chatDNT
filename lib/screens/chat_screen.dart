// lib/screens/chat_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';
import '../models/message_model.dart';
import '../services/firebase_service.dart';
import '../services/cloudinary_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ChatScreen extends StatefulWidget {
  final UserModel currentUser;
  final UserModel otherUser;
  final String? chatRoomId; // Optional if room already exists

  const ChatScreen({
    Key? key,
    required this.currentUser,
    required this.otherUser,
    this.chatRoomId,
  }) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _firebaseService = FirebaseService();
  final _cloudinaryService = CloudinaryService();
  final _imagePicker = ImagePicker();
  final ScrollController _scrollController = ScrollController();
  String? _currentChatRoomId;
  bool _isLoadingRoom = true;
  DateTime? _clearedAt;

  // Icons list
  final List<String> _icons = [
    '😀', '😃', '😄', '😁', '😆', '😅', '🤣', '😂',
    '🙂', '🙃', '😉', '😊', '😇', '🥰', '😍', '🤩',
    '😘', '😗', '😚', '😙', '😋', '😛', '😜', '🤪',
    '😝', '🤑', '🤗', '🤭', '🤫', '🤔', '🤐', '🤨',
    '😐', '😑', '😶', '😏', '😒', '🙄', '😬', '🤥',
    '😌', '😔', '😪', '🤤', '😴', '😷', '🤒', '🤕',
    '🤢', '🤮', '🤧', '🥵', '🥶', '😶‍🌫️', '😵', '🤯',
    '🤠', '🥳', '😎', '🤓', '🧐', '😕', '😟', '🙁',
    '😮', '😯', '😲', '😳', '🥺', '😦', '😧', '😨',
    '😰', '😥', '😢', '😭', '😱', '😖', '😣', '😞',
    '😓', '😩', '😫', '🥱', '😤', '😡', '😠', '🤬',
    '😈', '👿', '💀', '☠️', '💩', '🤡', '👹', '👺',
    '👻', '👽', '👾', '🤖', '😺', '😸', '😹', '😻',
    '😼', '😽', '🙀', '😿', '😾', '💋', '💌', '💘',
    '💝', '💖', '💗', '💓', '💞', '💕', '💟', '❣️',
    '💔', '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤',
    '🤍', '🤎', '💯', '💢', '💥', '💫', '💦', '💨',
    '🕳️', '💣', '💬', '👁️‍🗨️', '🗨️', '🗯️', '💭', '💤',
  ];

  @override
  void initState() {
    super.initState();
    _initializeChatRoom();
  }

  Future<void> _initializeChatRoom() async {
    if (widget.chatRoomId != null) {
      setState(() {
        _currentChatRoomId = widget.chatRoomId;
        _isLoadingRoom = false;
      });
    } else {
      String? roomId = await _firebaseService.getOrCreateChatRoom(
        widget.currentUser.id!,
        widget.otherUser.id!,
      );
      setState(() {
        _currentChatRoomId = roomId;
        _isLoadingRoom = false;
      });
    }

    // Mark messages as seen when opening chat
    if (_currentChatRoomId != null) {
      _firebaseService.markAllMessagesAsSeen(
        _currentChatRoomId!,
        widget.currentUser.id!,
      );
      _firebaseService.updateRoomLastSeen(
        _currentChatRoomId!,
        widget.currentUser.id!,
      );
      _clearedAt = await _firebaseService.getClearedAt(
        _currentChatRoomId!,
        widget.currentUser.id!,
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String content, MessageType type) async {
    if (_currentChatRoomId == null || content.trim().isEmpty) return;

    MessageModel message = MessageModel(
      chatRoomId: _currentChatRoomId!,
      senderId: widget.currentUser.id!,
      type: type,
      content: content,
      status: MessageStatus.sending,
    );

    String? messageId = await _firebaseService.sendMessage(message);
    if (messageId != null) {
      _messageController.clear();
      // Scroll to bottom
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

  Future<void> _sendImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        File imageFile = File(pickedFile.path);
        
        // Show loading
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        String? imageUrl = await _cloudinaryService.uploadImage(imageFile);
        
        if (!mounted) return;
        Navigator.pop(context); // Close loading

        if (imageUrl != null) {
          await _sendMessage(imageUrl, MessageType.image);
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lỗi khi upload ảnh')),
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

  Future<void> _clearConversation() async {
    if (_currentChatRoomId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa cuộc hội thoại'),
        content: const Text('Xóa toàn bộ cuộc hội thoại trên thiết bị của bạn?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _firebaseService.clearHistory(_currentChatRoomId!, widget.currentUser.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã xóa cuộc hội thoại (trên thiết bị bạn)')),
    );
    Navigator.pop(context);
  }

  void _showIconPicker() {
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
                _sendMessage(_icons[index], MessageType.icon);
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

  Widget _buildMessageBubble(MessageModel message) {
    bool isMe = message.senderId == widget.currentUser.id;
    
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? Colors.blue : Colors.grey[300],
          borderRadius: BorderRadius.circular(18),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                style: TextStyle(
                  color: isMe ? Colors.white : Colors.black87,
                  fontSize: 16,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: isMe ? Colors.white70 : Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (isMe) ...[
              const SizedBox(height: 4),
              Text(
                _statusText(message.status),
                style: TextStyle(
                  fontSize: 11,
                  color: isMe ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusText(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return 'Đang gửi';
      case MessageStatus.sent:
        return 'Đã gửi';
      case MessageStatus.seen:
        return 'Đã xem';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRoom) {
      return Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.grey[300],
                backgroundImage: widget.otherUser.imageUrl != null
                    ? CachedNetworkImageProvider(widget.otherUser.imageUrl!)
                    : null,
                child: widget.otherUser.imageUrl == null
                    ? const Icon(Icons.person)
                    : null,
              ),
              const SizedBox(width: 12),
              Text(widget.otherUser.username),
            ],
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentChatRoomId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.otherUser.username),
        ),
        body: const Center(child: Text('Lỗi khi tạo phòng chat')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.grey[300],
              backgroundImage: widget.otherUser.imageUrl != null
                  ? CachedNetworkImageProvider(widget.otherUser.imageUrl!)
                  : null,
              child: widget.otherUser.imageUrl == null
                  ? const Icon(Icons.person)
                  : null,
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                Text(widget.otherUser.username),
                const SizedBox(width: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: widget.otherUser.isOnline ? Colors.green : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _clearConversation,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa cuộc hội thoại',
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _firebaseService.getMessages(_currentChatRoomId!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                List<MessageModel> messages = snapshot.data ?? [];
                if (_clearedAt != null) {
                  messages = messages
                      .where((m) => m.createdAt.isAfter(_clearedAt!))
                      .toList();
                }

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('Chưa có tin nhắn nào'),
                  );
                }

                // Scroll to bottom when new message arrives
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(
                      _scrollController.position.maxScrollExtent,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  reverse: false,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    return _buildMessageBubble(messages[index]);
                  },
                );
              },
            ),
          ),
          // Input area
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.2),
                  spreadRadius: 1,
                  blurRadius: 5,
                ),
              ],
            ),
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
                    decoration: InputDecoration(
                      hintText: 'Nhập tin nhắn...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (value) {
                      _sendMessage(value, MessageType.text);
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    _sendMessage(_messageController.text, MessageType.text);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

