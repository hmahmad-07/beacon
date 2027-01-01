import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../services/file_service.dart';

/// Plays a voice note or a film of a chat. Only one voice note plays at a time.
class PlayerController extends ChangeNotifier {
  PlayerController(this.fileId, {this.voice = true});

  final int fileId;
  final bool voice;

  static PlayerController? _playing;

  VideoPlayerController? _player;
  bool busy = false, failed = false, _gone = false;

  /// Null until it is loaded.
  VideoPlayerController? get player => _player;
  VideoPlayerValue? get value => _player?.value;
  bool get isPlaying => value?.isPlaying ?? false;

  /// How much was played, from 0 to 1.
  double get part {
    final all = value?.duration.inMilliseconds ?? 0;
    return all == 0 ? 0 : (value!.position.inMilliseconds / all).clamp(0, 1).toDouble();
  }

  Future<void> toggle() async {
    if (busy) return;
    final player = _player;
    if (player != null && player.value.isPlaying) return player.pause();
    if (voice) {
      if (_playing != this) await _playing?._player?.pause();
      _playing = this;
    }
    if (player != null) {
      if (player.value.isCompleted) await player.seekTo(Duration.zero);
      return player.play();
    }
    busy = true;
    failed = false;
    _tell();
    final made = VideoPlayerController.networkUrl(
      Uri.parse(FileService.chatFile(fileId, play: voice)),
      httpHeaders: FileService.headers,
    );
    try {
      await made.initialize();
      if (_gone) return made.dispose();
      _player = made..addListener(_tell);
      await made.play();
    } catch (_) {
      _player = null;
      await made.dispose();
      failed = true;
    }
    busy = false;
    _tell();
  }

  void _tell() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    if (_playing == this) _playing = null;
    _player?.dispose();
    super.dispose();
  }
}
