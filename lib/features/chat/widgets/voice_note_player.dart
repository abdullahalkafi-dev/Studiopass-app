import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/app_colors.dart';

import 'package:studiopass/features/chat/services/voice_playback_manager.dart';

class VoiceNotePlayer extends StatefulWidget {
  final String audioUrl;
  final int? initialDurationSeconds;
  final bool isSentByMe;

  /// The sender's own recording still on this phone: played from there (instant, no download)
  final String? localPath;

  /// Real loudness bars recorded with the note; older notes have none
  final List<double>? waveform;

  const VoiceNotePlayer({
    super.key,
    required this.audioUrl,
    this.initialDurationSeconds,
    this.isSentByMe = false,
    this.localPath,
    this.waveform,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  static const int _barCount = 28;

  late final AudioPlayer _player;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;
  bool _isInitialized = false;

  late final List<double> _waveformBars;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    // Keep the loaded file after it ends: playing it again is instant instead of a new download
    _player.setReleaseMode(ReleaseMode.stop);
    _duration = Duration(seconds: widget.initialDurationSeconds ?? 0);
    _waveformBars = _barsFrom(widget.waveform);

    _initPlayer();
  }

  /// Real bars squeezed / stretched to the bubble's bar count; a fixed pattern (from the URL) for older notes.
  List<double> _barsFrom(List<double>? wave) {
    if (wave == null || wave.isEmpty) {
      final random = Random(widget.audioUrl.hashCode);
      return List.generate(_barCount, (_) => 0.2 + random.nextDouble() * 0.8);
    }
    return List.generate(_barCount, (i) {
      final start = (i * wave.length / _barCount).floor();
      final end = max(start + 1, ((i + 1) * wave.length / _barCount).ceil());
      var peak = 0.0;
      for (var j = start; j < end && j < wave.length; j++) {
        peak = max(peak, wave[j]);
      }
      return peak.clamp(0.15, 1.0);
    });
  }

  void _initPlayer() {
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
          if (_isPlaying) _isLoading = false;
        });
      }
    });

    _player.onPositionChanged.listen((pos) {
      if (mounted) {
        setState(() {
          _position = pos;
        });
      }
    });

    _player.onDurationChanged.listen((dur) {
      if (mounted && dur.inMilliseconds > 0) {
        setState(() {
          _duration = dur;
        });
      }
    });

    _player.onPlayerComplete.listen((_) {
      VoicePlaybackManager.instance.unregister(_player);
      if (mounted) {
        setState(() {
          _position = Duration.zero;
          _isPlaying = false;
        });
      }
    });
  }

  @override
  void dispose() {
    VoicePlaybackManager.instance.unregister(_player);
    _player.stop();
    _player.dispose();
    super.dispose();
  }

  Source get _source {
    final local = widget.localPath;
    if (local != null && local.isNotEmpty && File(local).existsSync()) {
      return DeviceFileSource(local);
    }
    return UrlSource(widget.audioUrl);
  }

  /// Loads the note once (a download for other people's notes: a spinner shows meanwhile).
  Future<void> _ensureLoaded() async {
    if (_isInitialized) return;
    if (mounted) setState(() => _isLoading = true);
    try {
      await _player.setSource(_source);
      await _player.setPlaybackRate(_speed);
      _isInitialized = true;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _togglePlay() async {
    if (_isLoading) return;
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        await VoicePlaybackManager.instance.registerAndPlay(
          _player,
          widget.audioUrl,
          onStateChanged: () {
            if (mounted) setState(() => _isPlaying = false);
          },
        );
        await _ensureLoaded();
        await _player.resume();
      }
    } catch (e) {
      debugPrint('VoiceNotePlayer error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleSpeed() async {
    final nextSpeed = _speed == 1.0
        ? 1.5
        : _speed == 1.5
            ? 2.0
            : 1.0;
    setState(() {
      _speed = nextSpeed;
    });
    if (_isInitialized) {
      await _player.setPlaybackRate(_speed);
    }
  }

  /// Tap / drag on the waveform: jump there (loads the note first if needed).
  Future<void> _seek(double fraction) async {
    if (_duration.inMilliseconds <= 0) return;
    final target = Duration(milliseconds: (_duration.inMilliseconds * fraction).round());
    setState(() => _position = target);
    try {
      await _ensureLoaded();
      await _player.seek(target);
    } catch (e) {
      debugPrint('VoiceNotePlayer seek error: $e');
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(1, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get _speedLabel => _speed == 1.5 ? '1.5x' : '${_speed.toInt()}x';

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final activeColor = widget.isSentByMe ? Colors.white : AppColors.primary;
    final inactiveColor = widget.isSentByMe
        ? Colors.white.withValues(alpha: 0.35)
        : colors.textSecondary.withValues(alpha: 0.35);

    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final showPosition = _isPlaying || _position > Duration.zero;

    return Container(
      width: 240.w,
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Play / Pause button (spinner while a note downloads)
              GestureDetector(
                onTap: _togglePlay,
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: widget.isSentByMe
                        ? Colors.white.withValues(alpha: 0.2)
                        : AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: _isLoading
                        ? SizedBox(
                            width: 16.r,
                            height: 16.r,
                            child: CircularProgressIndicator(strokeWidth: 2, color: activeColor),
                          )
                        : Icon(
                            _isPlaying ? Icons.pause : Icons.play_arrow,
                            color: activeColor,
                            size: 20.r,
                          ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Interactive Waveform Bars (positions measured on the waveform itself, not the whole player)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    void seekAt(double dx) => _seek((dx / box.maxWidth).clamp(0.0, 1.0));
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) => seekAt(details.localPosition.dx),
                      onTapDown: (details) => seekAt(details.localPosition.dx),
                      child: SizedBox(
                        height: 32.h,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: List.generate(_waveformBars.length, (index) {
                            final barProgress = index / _waveformBars.length;
                            final isPlayed = showPosition && barProgress <= progress;
                            final heightFactor = _waveformBars[index];
                            return Container(
                              width: 3.w,
                              height: (24.h * heightFactor).clamp(6.h, 24.h),
                              decoration: BoxDecoration(
                                color: isPlayed ? activeColor : inactiveColor,
                                borderRadius: BorderRadius.circular(2.r),
                              ),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),

          // Duration & Speed controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                showPosition ? _formatDuration(_position) : _formatDuration(_duration),
                style: TextStyle(
                  color: widget.isSentByMe ? Colors.white70 : colors.textSecondary,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                onTap: _toggleSpeed,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: widget.isSentByMe
                        ? Colors.white.withValues(alpha: 0.15)
                        : colors.border.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    _speedLabel,
                    style: TextStyle(
                      color: widget.isSentByMe ? Colors.white : colors.textPrimary,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
