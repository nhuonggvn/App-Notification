import 'package:flutter/foundation.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'tts_service.dart';
import 'audio_service.dart';
import 'dart:async';

class NotificationHandlerService {
  final TtsService _ttsService = TtsService();
  final AudioService _audioService = AudioService();

  // Lưu lại StreamSubscription để tránh bị garbage collected
  StreamSubscription<ServiceNotificationEvent>? _subscription;

  // Khởi tạo các service phụ thuộc
  Future<void> init() async {
    debugPrint('Đang khởi tạo TTS engine (chạy ngầm)...');
    // Không dùng await để tránh TTS Engine treo làm block UI
    _ttsService.init();
  }

  // Chỉ kiểm tra trạng thái quyền, không mở Settings
  Future<bool> checkPermissionStatus() async {
    debugPrint('Đang kiểm tra trạng thái quyền...');
    final bool status = await NotificationListenerService.isPermissionGranted();                                                                            
    debugPrint('Trạng thái quyền hiện tại: $status');
    return status;
  }

  // Kiểm tra và nếu chưa có quyền thì mở Settings để người dùng cấp
  Future<bool> checkAndRequestPermission() async {
    debugPrint('Đang kiểm tra quyền Notification Access...');
    bool status = await NotificationListenerService.isPermissionGranted();
    debugPrint('Trạng thái quyền hiện tại: $status');
    if (!status) {
      debugPrint('Chưa có quyền - Đang mở Settings...');
      await NotificationListenerService.requestPermission();
      // Kiểm tra lại sau khi người dùng tắt Settings
      status = await NotificationListenerService.isPermissionGranted();
      debugPrint('Trạng thái quyền sau khi yêu cầu: $status');
    }
    return status;
  }

  // Mở trang cài đặt quyền thông báo
  Future<void> openPermissionSettings() async {
    debugPrint('Mở trang cài đặt quyền Notification Access...');
    try {
      await NotificationListenerService.requestPermission();
    } catch (e) {
      // Bỏ qua lỗi do thư viện v0.3.5 trả về Null
      debugPrint('Đã mở Settings (Bỏ qua lỗi thư viện: $e)');
    }
  }

  // Hủy subscription hiện tại và reset cờ để cho phép khởi động lại
  void resetListening() {
    _subscription?.cancel();
    _subscription = null;
    debugPrint('Đã reset trạng thái lắng nghe.');
  }

  // Bắt đầu lắng nghe stream thông báo từ hệ thống
  void startListening(Function(ServiceNotificationEvent) onData) {
    if (_subscription != null) {
      debugPrint('Đã đang lắng nghe rồi, bỏ qua.');
      return;
    }
    debugPrint('Bắt đầu lắng nghe thông báo...');

    _subscription = NotificationListenerService.notificationsStream.listen(
      (ServiceNotificationEvent event) {
        debugPrint('NHẬN ĐƯỢC THÔNG BÁO TỪ: ${event.packageName}');
        debugPrint('Tiêu đề: ${event.title} | Nội dung: ${event.content}');
        onData(event);
        _processNotification(event);
      },
      onError: (error) {
        debugPrint('LỖI STREAM THÔNG BÁO: $error');
        _subscription = null;
      },
    );
  }

  Future<void> _processNotification(ServiceNotificationEvent event) async {
    final String packageName = event.packageName ?? '';
    final String title = event.title ?? 'Thông báo mới';
    final String content = event.content ?? '';

    try {
      // 1. Nhóm App Ngân Hàng (MB Bank, VCB, Techcombank, TPBank...)
      if (packageName.contains('bank') ||
          packageName.contains('mbmobile') ||
          packageName.contains('tpb')) {
        // Lấy tên ngân hàng cho hay
        String bankName = "Ngân hàng";
        if (packageName.contains('mbmobile'))
          bankName = "MB Bank";
        else if (packageName.contains('tpb'))
          bankName = "TP Bank";
        else if (packageName.contains('vietcombank'))
          bankName = "Vietcombank";
        else if (packageName.contains('techcombank'))
          bankName = "Techcombank";

        // Bóc tách số tiền bằng Regex (Tìm chuỗi kiểu +10,000VND hoặc - 50.000 VNĐ)
        final plusMatch = RegExp(
          r'\+\s*([\d,\.]+)\s*(VND|VNĐ|đ|d)',
          caseSensitive: false,
        ).firstMatch(content);
        final minusMatch = RegExp(
          r'\-\s*([\d,\.]+)\s*(VND|VNĐ|đ|d)',
          caseSensitive: false,
        ).firstMatch(content);

        String textToSpeak = "";

        if (plusMatch != null) {
          // Lấy số tiền và xóa dấu phẩy/chấm để TTS đọc là "Mười nghìn"
          String amount = plusMatch
              .group(1)!
              .replaceAll(',', '')
              .replaceAll('.', '');
          textToSpeak = "Đã nhận $bankName $amount đồng";
        } else if (minusMatch != null) {
          String amount = minusMatch
              .group(1)!
              .replaceAll(',', '')
              .replaceAll('.', '');
          textToSpeak = "Đã trừ $bankName $amount đồng";
        } else if (content.toLowerCase().contains('nhận') ||
            content.toLowerCase().contains('chuyển')) {
          // Fallback nếu không có dấu + - nhưng có chữ nhận/chuyển
          textToSpeak = "Biến động $bankName: $content";
        }

        if (textToSpeak.isNotEmpty) {
          await Future.delayed(const Duration(milliseconds: 100));
          await _ttsService.speak(textToSpeak);
        }
      }
      // 2. Mạng Xã Hội (Messenger, Facebook, Zalo, Instagram)
      else if (packageName.contains('orca') ||
          packageName.contains('katana') ||
          packageName.contains('zalo') ||
          packageName.contains('instagram')) {
        await Future.delayed(const Duration(milliseconds: 100));
        await _ttsService.speak('$title, $content');
      }
      // Bỏ qua tất cả các app khác để tránh phiền phức
    } catch (e) {
      debugPrint('Lỗi xử lý TTS: $e');
    }
  }
}
