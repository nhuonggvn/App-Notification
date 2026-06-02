# 📱 App Notification Voice Reader - Tài Liệu Hệ Thống

## 1. Tổng quan dự án
Đây là một ứng dụng di động được xây dựng bằng **Flutter**, có chức năng chặn bắt (intercept) các thông báo hệ thống trên điện thoại Android (Tin nhắn, Biến động số dư Ngân hàng) và tự động đọc nội dung thành tiếng Việt thông qua công nghệ Text-to-Speech (TTS).

---

## 2. Công nghệ và Thư viện lõi (Tech Stack)
* **Framework:** Flutter (Dart)
* **Kiến trúc phần mềm:** Clean Code theo mô hình **MVVM** (Model - View - ViewModel).
* **Lấy thông báo:** Thư viện `notification_listener_service` (Giao tiếp trực tiếp với dịch vụ ngầm của Android).
* **Đọc giọng nói:** Thư viện `flutter_tts` (Sử dụng Google Text-to-Speech Engine để phát âm tiếng Việt).
* **Quản lý trạng thái:** `provider`.

---

## 3. Luồng hoạt động cốt lõi (Core Workflow)

Hệ thống vận hành thông qua 4 bước chính:

### Bước 1: Xin quyền Truy cập Cấp cao (Notification Access)
Hệ điều hành Android cực kỳ bảo mật các thông báo. Do đó, ứng dụng phải khai báo quyền `BIND_NOTIFICATION_LISTENER_SERVICE` trong file `AndroidManifest.xml`. Tại UI, hệ thống yêu cầu người dùng mở Cài đặt Hệ thống và chủ động cấp quyền đọc thông báo.

### Bước 2: Bắt đầu Lắng nghe (Listen to Stream)
Ngay khi được cấp quyền, Service Layer (`notification_handler_service.dart`) sẽ khởi tạo một Luồng (Stream):
`NotificationListenerService.notificationsStream.listen(...)`
Mỗi khi có biến động trên điện thoại (ai đó nhắn tin, tiền chuyển vào), hệ điều hành Android sẽ đóng gói dữ liệu đó vào một đối tượng `ServiceNotificationEvent` (Bao gồm: Tên gói App, Tiêu đề, Nội dung, Icon) và đẩy ngược vào Stream này.

### Bước 3: Sàng lọc và Bóc tách Dữ liệu (Filtering & Parsing)
Bởi vì điện thoại nhận được hàng trăm thông báo rác mỗi ngày, luồng dữ liệu sẽ đi qua bộ lọc khắt khe:
* **Nhóm Ngân hàng (MB Bank, Vietcombank, TPBank...):** 
  Sử dụng biểu thức chính quy (Regex) `RegExp(r'\+\s*([\d,\.]+)\s*(VND|VNĐ|đ|d)')` để dò tìm số tiền có dấu cộng/trừ. Sau đó loại bỏ dấu phẩy (VD: `10,000` -> `10000`) để máy đọc trơn tru là *"Mười nghìn"*.
* **Nhóm Mạng xã hội (Messenger, Zalo, Insta...):**
  Lấy nguyên Tiêu đề (Tên người gửi) và Nội dung thông báo.
* **Các app rác (Shopee, Game...):**
  Lập tức loại bỏ, không xử lý để tiết kiệm tài nguyên.

### Bước 4: Phát giọng nói (Text-To-Speech)
Chuỗi văn bản sau khi được làm sạch sẽ được đẩy vào `flutter_tts`.
*Hệ thống được thiết kế với một khoảng Delay tùy chỉnh (100ms - 2000ms)* trước khi đọc. Mục đích là đợi cho tiếng chuông báo tin nhắn mặc định của điện thoại (Ting/Boong) kêu xong, giúp tránh hiện tượng **Audio Ducking** (Bị hệ điều hành ép nhỏ âm lượng).

---

## 4. Những Giới hạn Kỹ thuật (Limitations & Notes)
1. **Chỉ hoạt động trên Android:** Do Apple iOS sở hữu kiến trúc Sandbox khép kín, KHÔNG CÓ BẤT KỲ API NÀO trên iPhone cho phép ứng dụng bên thứ 3 đọc thông báo của ứng dụng khác. Hệ thống này 100% Android Only.
2. **Khai báo Android 11+:** Để gọi được TTS trên các máy đời mới, file `AndroidManifest.xml` bắt buộc phải được cấy thẻ `<queries> android.intent.action.TTS_SERVICE`.
3. **Cơ chế Chạy ngầm (Background Task):** Trên các dòng máy Trung Quốc (Xiaomi, OnePlus, Oppo), hệ điều hành thường xuyên "đóng băng" ứng dụng. Yêu cầu bắt buộc là người dùng phải tắt tính năng Tối ưu hóa Pin (Battery Optimization) đối với ứng dụng này để máy có thể luôn thức và đọc thông báo 24/7.
