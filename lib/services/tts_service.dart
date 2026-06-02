import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _flutterTts = FlutterTts();

  Future<void> init() async {
    try {
      debugPrint("Đang thiết lập TTS...");
      
      // Bắt các lỗi trong quá trình phát âm thanh
      _flutterTts.setErrorHandler((msg) {
        debugPrint("LỖI TRONG KHI ĐỌC TTS: $msg");
      });

      // Kiểm tra xem máy có hỗ trợ Tiếng Việt không
      var isAvailable = await _flutterTts.isLanguageAvailable("vi-VN");
      debugPrint("Máy hỗ trợ Tiếng Việt không? : $isAvailable");

      if (isAvailable == true) {
        _flutterTts.setLanguage("vi-VN");
      } else {
        // Fallback về Tiếng Anh để test xem TTS có hoạt động cơ bản không
        _flutterTts.setLanguage("en-US");
        debugPrint("CẢNH BÁO: Máy không hỗ trợ Tiếng Việt, đang dùng tạm Tiếng Anh.");
      }

      _flutterTts.setSpeechRate(0.5);
      _flutterTts.setVolume(1.0);
      _flutterTts.setPitch(1.0);
      
      // Bắt buộc TTS phải đọc xong mới chạy lệnh tiếp theo
      await _flutterTts.awaitSpeakCompletion(true);
      
      debugPrint("Thiết lập TTS hoàn tất.");
    } catch (e) {
      debugPrint("LỖI KHỞI TẠO TTS: $e");
    }
  }

  Future<void> speak(String text) async {
    try {
      debugPrint("Chuẩn bị đọc: $text");
      var result = await _flutterTts.speak(text);
      debugPrint("Trạng thái lệnh đọc: $result");
    } catch (e) {
      debugPrint("LỖI KHI GỌI HÀM ĐỌC: $e");
    }
  }
}