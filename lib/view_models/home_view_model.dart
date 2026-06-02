import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_handler_service.dart';

class NotificationModel {
  final String packageName;
  final String title;
  final String content;
  final Uint8List? appIcon;

  NotificationModel({
    required this.packageName,
    required this.title,
    required this.content,
    this.appIcon,
  });

  Map<String, dynamic> toJson() => {
    'packageName': packageName,
    'title': title,
    'content': content,
  };

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
    packageName: json['packageName'] ?? '',
    title: json['title'] ?? '',
    content: json['content'] ?? '',
  );
}

class HomeViewModel extends ChangeNotifier {
  final NotificationHandlerService _notificationService = NotificationHandlerService();

  bool _hasPermission = false;
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;

  bool get hasPermission => _hasPermission;
  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;

  HomeViewModel() {
    init();
  }

  Future<void> init() async {
    try {
      debugPrint('--- Bắt đầu khởi tạo HomeViewModel ---');
      _isLoading = true;
      notifyListeners();

      await _loadSavedNotifications();

      debugPrint('Đang khởi tạo NotificationService...');
      await _notificationService.init();

      debugPrint('Đang kiểm tra quyền...');
      await _checkPermissionAndListen();
    } catch (e, stack) {
      debugPrint('LỖI KHỞI TẠO: $e');
      debugPrint('Stacktrace: $stack');
    } finally {
      _isLoading = false;
      debugPrint('--- Kết thúc khởi tạo HomeViewModel ---');
      notifyListeners();
    }
  }

  Future<void> _loadSavedNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? savedData = prefs.getString('saved_notifications');
      if (savedData != null) {
        final List<dynamic> decoded = jsonDecode(savedData);
        _notifications = decoded.map((e) => NotificationModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Lỗi đọc bộ nhớ: $e');
    }
  }

  Future<void> _saveNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Chỉ lưu 20 cái mới nhất
      final dataToSave = _notifications.take(20).map((e) => e.toJson()).toList();
      await prefs.setString('saved_notifications', jsonEncode(dataToSave));
    } catch (e) {
      debugPrint('Lỗi lưu bộ nhớ: $e');
    }
  }

  Future<void> _checkPermissionAndListen() async {
    _hasPermission = await _notificationService.checkAndRequestPermission();
    notifyListeners();

    if (_hasPermission) {
      debugPrint('Đã có quyền, bắt đầu lắng nghe...');
      _startListening();
    } else {
      debugPrint('Chưa có quyền truy cập thông báo.');
    }
  }

  void _startListening() {
    _notificationService.startListening((ServiceNotificationEvent event) {
      final newNotif = NotificationModel(
        packageName: event.packageName ?? '',
        title: event.title ?? 'Không có tiêu đề',
        content: event.content ?? '',
        appIcon: event.appIcon,
      );

      _notifications.insert(0, newNotif);
      if (_notifications.length > 20) {
        _notifications.removeLast();
      }
      _saveNotifications(); // Lưu lại mỗi khi có thông báo mới
      notifyListeners();
    });
  }

  Future<void> retryIfNeeded() async {
    debugPrint('App resumed - Đang kiểm tra lại quyền...');
    _hasPermission = await _notificationService.checkPermissionStatus();
    notifyListeners();

    if (_hasPermission) {
      debugPrint('Đang ÉP khởi động lại luồng lắng nghe...');
      _notificationService.resetListening();
      _startListening();
    }
  }

  Future<void> requestPermission() async {
    await _notificationService.openPermissionSettings();
  }
}
