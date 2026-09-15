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

  const VoiceNotePlayer({
    super.key,
    required this.audioUrl,
    this.initialDurationSeconds,
    this.isSentByMe = false,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  late final AudioPlayer _player;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;
  bool _isInitialized = false;

  // Waveform bars with pseudo-random amplitudes based on audioUrl hash
  late final List<double> _waveformBars;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _duration = Duration(seconds: widget.initialDurationSeconds ?? 0);

    // Generate consistent visual waveform for this audio URL
    final random = Random(widget.audioUrl.hashCode);
    _waveformBars = List.generate(28, (_) => 0.2 + random.nextDouble() * 0.8);

    _initPlayer();
  }

  void _initPlayer() {
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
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
      if (mounted && dur.inSeconds > 0) {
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

  Future<void> _togglePlay() async {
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
        if (!_isInitialized) {
          await _player.setSourceUrl(widget.audioUrl);
          await _player.setPlaybackRate(_speed);
          _isInitialized = true;
        }
        await _player.resume();
      }
    } catch (e) {
      debugPrint('VoiceNotePlayer error: $e');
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

  Future<void> _seek(double percent) async {
    if (_duration.inMilliseconds > 0) {
      final target = Duration(milliseconds: (_duration.inMilliseconds * percent).round());
      await _player.seek(target);
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(1, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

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

    return Container(
      width: 240.w,
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Play / Pause button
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
                    child: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                      color: activeColor,
                      size: 20.r,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Interactive Waveform Bars
              Expanded(
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    final box = context.findRenderObject() as RenderBox?;
                    if (box != null) {
                      final local = box.globalToLocal(details.globalPosition);
                      final fraction = (local.dx / box.size.width).clamp(0.0, 1.0);
                      _seek(fraction);
                    }
                  },
                  onTapDown: (details) {
                    final box = context.findRenderObject() as RenderBox?;
                    if (box != null) {
                      final local = box.globalToLocal(details.globalPosition);
                      final fraction = (local.dx / box.size.width).clamp(0.0, 1.0);
                      _seek(fraction);
                    }
                  },
                  child: Container(
                    height: 32.h,
                    color: Colors.transparent,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(_waveformBars.length, (index) {
                        final barProgress = index / _waveformBars.length;
                        final isPlayed = barProgress <= progress;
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
                _isPlaying ? _formatDuration(_position) : _formatDuration(_duration),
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
                    '${_speed.toStringAsFixed(1)}x',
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
