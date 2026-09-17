import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Singleton manager to coordinate audio playback across voice notes.
/// Ensures single-active-player exclusivity and silences audio during
/// Agora calls or microphone recordings.
class VoicePlaybackManager {
  static final VoicePlaybackManager instance = VoicePlaybackManager._();
  VoicePlaybackManager._();

  AudioPlayer? _activePlayer;
  String? _activeUrl;
  VoidCallback? _onStateChanged;

  AudioPlayer? get activePlayer => _activePlayer;
  String? get activeUrl => _activeUrl;

  /// Register a player as active and pause any other playing audio.
  /// Uses `pause()` instead of `stop()` to preserve playback position for later resume.
  Future<void> registerAndPlay(AudioPlayer player, String url, {VoidCallback? onStateChanged}) async {
    if (_activePlayer != null && _activePlayer != player) {
      try {
        await _activePlayer?.pause();
        _onStateChanged?.call();
      } catch (e) {
        debugPrint('[VoicePlaybackManager] Error pausing previous player: $e');
      }
    }
    _activePlayer = player;
    _activeUrl = url;
    _onStateChanged = onStateChanged;
  }

  /// Stop all active audio playback globally (e.g. on incoming call or voice recording start).
  Future<void> stopAll() async {
    if (_activePlayer != null) {
      try {
        await _activePlayer?.stop();
        _onStateChanged?.call();
      } catch (e) {
        debugPrint('[VoicePlaybackManager] Error stopping active player: $e');
      } finally {
        _activePlayer = null;
        _activeUrl = null;
        _onStateChanged = null;
      }
    }
  }

  /// Unregister player if it finishes or is disposed.
  void unregister(AudioPlayer player) {
    if (_activePlayer == player) {
      _activePlayer = null;
      _activeUrl = null;
      _onStateChanged = null;
    }
  }
}
