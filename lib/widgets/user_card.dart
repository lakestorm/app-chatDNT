import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/user_model.dart';

class UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onEdit;
  final VoidCallback onBan;
  final VoidCallback onUnban;
  final VoidCallback onDeleteAccount;

  const UserCard({
    Key? key,
    required this.user,
    required this.onEdit,
    required this.onBan,
    required this.onUnban,
    required this.onDeleteAccount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 30,
          backgroundColor: Colors.grey[300],
          backgroundImage: user.imageUrl != null
              ? CachedNetworkImageProvider(user.imageUrl!)
              : null,
          child: user.imageUrl == null
              ? const Icon(Icons.person, size: 30)
              : null,
        ),
        title: Row(
          children: [
            Text(
              user.username,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: user.isOnline ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(user.email),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: user.isBanned
                    ? Colors.grey
                    : user.isAdmin
                        ? Colors.red
                        : Colors.blue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                user.isBanned
                    ? 'BANNED'
                    : user.isAdmin
                        ? 'ADMIN'
                        : 'USER',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: onEdit,
            ),
            IconButton(
              icon: Icon(
                user.isBanned ? Icons.lock_open : Icons.block,
                color: user.isBanned ? Colors.green : Colors.red,
              ),
              onPressed: user.isBanned ? onUnban : onBan,
              tooltip: user.isBanned ? 'Gỡ ban' : 'Ban user',
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: onDeleteAccount,
              tooltip: 'Xóa tài khoản',
            ),
          ],
        ),
      ),
    );
  }
}
