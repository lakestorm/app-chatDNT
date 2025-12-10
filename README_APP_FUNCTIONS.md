# Zelu – Chức năng & cách hoạt động

## 1. Xác thực & tài khoản
- Đăng ký: email duy nhất; nếu email đã dùng hoặc bị ban → báo lỗi; lưu username, password, avatar (Cloudinary).
- Đăng nhập: kiểm tra ban; báo “Tài khoản đã bị khóa” nếu bị ban; sai mật khẩu báo lỗi chung.
- Quên mật khẩu (demo): nhập email, gửi mã (hiển thị snackbar), nhập mã + mật khẩu mới → reset password trong RTDB.
- Trạng thái online: set online khi app resume, offline khi pause/detach/logout.

## 2. Phân quyền
- User: chat 1-1, nhóm; xem trạng thái online; kết bạn; chỉnh sửa hồ sơ (ảnh, tên, mật khẩu).
- Admin: bảng quản lý người dùng (tìm kiếm, sửa, ban/gỡ ban, xóa tài khoản); xem trạng thái online; xem/xóa phòng chat.

## 3. Bạn bè & lời mời
- Tìm kiếm người dùng (ẩn admin nếu bạn không phải admin).
- Gửi lời mời kết bạn; chặn gửi trùng/hai chiều/đã là bạn.
- Tab Bạn bè: danh sách bạn, chat nhanh, xóa bạn; Tab Lời mời: chấp nhận/từ chối.

## 4. Chat 1-1
- Tin nhắn: text, emoji (icon), ảnh (Cloudinary).
- Trạng thái tin: Đang gửi / Đã gửi / Đã xem (hiển thị dưới bubble của người gửi).
- Unread: chấm đỏ & highlight chỉ cho người nhận; người gửi không thấy chấm đỏ cho tin của mình.
- Đã xem: mở phòng → mark seen & cập nhật lastSeen.
- Xóa cuộc hội thoại cục bộ: ghi mốc `clearedHistory`; phòng ẩn khỏi danh sách nếu không còn tin mới hơn mốc này (người khác vẫn giữ).

## 5. Chat nhóm
- Tạo nhóm (>=3 thành viên) từ danh sách bạn; tin hệ thống “Nhóm đã được tạo bởi {creator}”.
- Gửi text/emoji/ảnh; trạng thái gửi/xem tương tự 1-1.
- Rời nhóm: nếu còn <3 thành viên → nhóm bị hủy (`isDeleted`), khóa gửi, thêm tin “Nhóm đã bị hủy”.
- Xóa lịch sử cục bộ: tương tự 1-1 (ẩn tin cho cá nhân đó).

## 6. Danh sách chat
- Hiển thị 1-1 và nhóm; nhóm bị hủy hiển thị trạng thái; phòng chỉ hiện nếu còn tin mới hơn mốc xóa cục bộ.
- Badge unread dựa trên `lastSeen` và `lastMessageSenderId` (không hiện cho người gửi).
- Hiển thị chấm online cho 1-1; avatar nhóm/ user với chấm online overlay.

## 7. Trạng thái hệ thống & thông báo lỗi
- Snackbar hiển thị lỗi cụ thể khi ban/đăng ký trùng email/ban.
- Tin hệ thống cho sự kiện nhóm (tạo, hủy).

## 8. Lưu ý triển khai / tiếp theo
- Cân nhắc chuyển sang Firebase Auth + mật khẩu băm.
- Thêm push notification cho tin mới, lời mời kết bạn.
- Thêm backend rules RTDB để bảo vệ ghi/đọc trong môi trường production.


