# Zelu – Phân tích thiết kế hệ thống & cơ sở dữ liệu

## 1. Kiến trúc tổng quan
- **Backend**: Firebase Realtime Database (RTDB), không dùng Firebase Auth.
- **Clients**: Flutter mobile app.
- **Xác thực thủ công**: lưu email/password plaintext (khuyến nghị mã hóa/băm trong tương lai).
- **Trạng thái online**: cờ `isOnline` lưu trên user; cập nhật qua vòng đời app.
- **Ban tài khoản**: cờ `isBanned`; login & register đều chặn.

## 2. Mô hình khái niệm (thực thể & quan hệ)

**Thực thể chính**
- **User**
  - Thuộc tính: `username`, `email` (unique), `password`, `imageUrl`, `isAdmin`, `isOnline`, `isBanned`, `createdAt`
- **FriendRequest**
  - Thuộc tính: `fromUserId`, `toUserId`, `status (pending/accepted/rejected)`, `createdAt`
  - Quan hệ: User (from) —(gửi)→ FriendRequest —(tới)→ User (to)
- **Friend**
  - Biểu diễn danh sách kết bạn: User —(friend)↔ User (danh sách hai chiều trong `friends`)
- **ChatRoom**
  - Thuộc tính: `participants[]`, `createdAt`, `lastMessageAt`, `lastMessage`, `lastMessageSenderId`, `isGroup`, `groupName`, `isDeleted`, `lastSeen{userId}`, `clearedHistory{userId}`
  - Quan hệ: ChatRoom —(nhiều)→ User (participants)
- **Message**
  - Thuộc tính: `chatRoomId`, `senderId`, `type (text/image/icon)`, `content`, `status (sending/sent/seen)`, `createdAt`
  - Quan hệ: ChatRoom —(chứa)→ Message, User —(gửi)→ Message

**Quan hệ chính**
- User 1–N FriendRequest (gửi và nhận)
- User N–N Friend (lưu hai chiều trong `friends/{userId}/{friendId}`)
- ChatRoom N–N User (mảng `participants`)
- ChatRoom 1–N Message; User 1–N Message (qua senderId)

## 3. Cấu trúc RTDB
```
users/
  {userId}/
    username: string
    email: string (unique)
    password: string
    imageUrl: string|null
    isAdmin: bool
    isOnline: bool
    isBanned: bool
    createdAt: ISO8601

friendRequests/
  {requestId}/
    fromUserId: string
    toUserId: string
    status: "pending" | "accepted" | "rejected"
    createdAt: ISO8601

friends/
  {userId}/
    {friendId}: true

chatRooms/
  {roomId}/
    participants: [userId...]
    createdAt: ISO8601
    lastMessageAt: ISO8601|null
    lastMessage: string|null
    lastMessageSenderId: string|null
    isGroup: bool
    groupName: string|null
    isDeleted: bool (nhóm bị hủy khi <3 thành viên)
    lastSeen: { userId: ISO8601 }  // đánh dấu đã xem
    clearedHistory: { userId: ISO8601 } // mốc xóa cục bộ cho từng user

messages/
  {roomId}/
    {messageId}/
      chatRoomId: string
      senderId: string
      type: "text" | "image" | "icon"
      content: string
      status: "sending" | "sent" | "seen"
      createdAt: ISO8601
```

## 4. Quy tắc & hành vi
- **Email duy nhất**: kiểm tra trùng email khi đăng ký; bị ban cũng bị chặn đăng ký.
- **Ban/Gỡ ban**: admin bật/tắt `isBanned`; login ném lỗi “Tài khoản đã bị khóa”.
- **Online**: đặt `isOnline=true` khi app resume; false khi pause/detach/logout.
- **Chat 1-1 & nhóm**:
  - `lastSeen` giúp xác định unread (chấm đỏ).
  - Nhóm: tạo tin hệ thống “Nhóm đã được tạo bởi {creator}”.
  - Rời nhóm: nếu còn <3 thành viên → `isDeleted=true`, thêm tin “Nhóm đã bị hủy”.
  - Xóa lịch sử cục bộ: ghi `clearedHistory[userId]`; danh sách chat chỉ hiển thị nếu có tin mới hơn mốc này.
- **Tin nhắn**: `status` cập nhật gửi/đã gửi/đã xem; unread chỉ hiển thị cho người nhận (không hiển thị cho người gửi).

## 5. Rủi ro & khuyến nghị
- Password đang lưu plaintext → nên băm (bcrypt/argon2) và/hoặc chuyển sang Firebase Auth.
- Thiếu rules bảo mật RTDB: nên cấu hình rules kiểm tra `auth` hoặc khóa ghi ngoài môi trường dev.
- Không có TTL/xóa dữ liệu tự động: cân nhắc giới hạn dung lượng message/log.
- Upload ảnh Cloudinary không kèm xóa: cân nhắc lưu publicId để cho phép xóa ảnh cũ.


