import 'package:audioplayers/audioplayers.dart';

class AudioService {
  final AudioPlayer _audioPlayer = AudioPlayer();

  Future<void> playTinhSound() async {
    await _audioPlayer.play(AssetSource('sounds/tinh.mp3'));
  }
}