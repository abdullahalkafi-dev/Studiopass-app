import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/chat_style.dart';
import 'package:studiopass/core/widgets/app_states.dart';

import 'package:studiopass/features/chat/services/voice_playback_manager.dart';

/// A voice note inside a chat bubble (WhatsApp layout):
/// [avatar with mic badge | speed while playing] [play] [waveform with position dot]
///                                                 0:05                    time ✓✓
class VoiceNotePlayer extends StatefulWidget {
  final String audioUrl;
  final int? initialDurationSeconds;
  final bool isSentByMe;

  /// The sender's own recording still on this phone: played from there (instant, no download)
  final String? localPath;

  /// Real loudness bars recorded with the note; older notes have none
  final List<double>? waveform;

  /// Photo shown on the left: the listener's own photo, or the station logo
  final String? avatarUrl;
  final IconData avatarFallbackIcon;

  /// Time and ticks, drawn at the bottom right
  final Widget? meta;

  const VoiceNotePlayer({
    super.key,
    required this.audioUrl,
    this.initialDurationSeconds,
    this.isSentByMe = false,
    this.localPath,
    this.waveform,
    this.avatarUrl,
    this.avatarFallbackIcon = Icons.person,
    this.meta,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  late final AudioPlayer _player;
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _speed = 1.0;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    // Keep the loaded file after it ends: playing it again is instant instead of a new download
    _player.setReleaseMode(ReleaseMode.stop);
    _duration = Duration(seconds: widget.initialDurationSeconds ?? 0);
    _initPlayer();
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

  /// Screen-reader seeking: jump [deltaMs] forward / back
  void _seekBy(int deltaMs) {
    final total = _duration.inMilliseconds;
    if (total <= 0) return;
    final target = (_position.inMilliseconds + deltaMs).clamp(0, total);
    _seek(target / total);
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get _speedLabel => _speed == 1.5 ? '1.5x' : '${_speed.toInt()}x';

  @override
  Widget build(BuildContext context) {
    final style = ChatStyle.of(context);
    final mine = widget.isSentByMe;
    final played = mine ? Colors.white : ChatStyle.brand;
    final rest = mine ? style.waveRestOnSent : style.waveRest;
    final dot = mine ? style.readTick : ChatStyle.brand;
    final metaColor = mine ? style.sentMeta : style.receivedMeta;

    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final started = _isPlaying || _position > Duration.zero;
    // While a note plays (or after the speed was changed) the speed button takes the avatar's place
    final showSpeed = started || _speed != 1.0;

    return SizedBox(
      width: 262.w,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // VA1 (client voice note): round play button · waveform · sender photo (speed while playing)
          Row(
            children: [
              Semantics(
                button: true,
                label: _isPlaying ? 'Pause voice note' : 'Play voice note, ${_formatDuration(_duration)}',
                child: InkResponse(
                  onTap: _togglePlay,
                  radius: 24.r,
                  child: Container(
                    width: 42.r,
                    height: 42.r,
                    decoration: BoxDecoration(
                      color: mine ? Colors.white.withValues(alpha: 0.18) : style.playButton,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _isLoading
                          ? SizedBox(
                              width: 18.r,
                              height: 18.r,
                              child: CircularProgressIndicator(strokeWidth: 2, color: mine ? Colors.white : ChatStyle.brand),
                            )
                          : Icon(
                              _isPlaying ? LucideIcons.pause : LucideIcons.play,
                              color: mine ? Colors.white : ChatStyle.brand,
                              size: 20.r,
                            ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    void seekAt(double dx) => _seek((dx / box.maxWidth).clamp(0.0, 1.0));
                    return Semantics(
                      slider: true,
                      label: 'Voice note position',
                      value: '${_formatDuration(_position)} of ${_formatDuration(_duration)}',
                      increasedValue: _formatDuration(
                        _position + const Duration(seconds: 5) > _duration ? _duration : _position + const Duration(seconds: 5),
                      ),
                      decreasedValue: _formatDuration(
                        _position > const Duration(seconds: 5) ? _position - const Duration(seconds: 5) : Duration.zero,
                      ),
                      onIncrease: () => _seekBy(5000),
                      onDecrease: () => _seekBy(-5000),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => seekAt(d.localPosition.dx),
                        onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
                        child: SizedBox(
                          height: 34.h,
                          child: CustomPaint(
                            size: Size(box.maxWidth, 34.h),
                            painter: WaveformPainter(
                              levels: widget.waveform,
                              seed: widget.audioUrl.hashCode,
                              progress: progress,
                              played: started ? played : rest,
                              rest: rest,
                              dot: dot,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(width: 10.w),
              SizedBox(
                width: 46.r,
                height: 46.r,
                child: showSpeed ? _speedButton(style, mine) : _avatarWithMic(style, mine),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: 52.r),
            child: Row(
              children: [
                Text(
                  started ? _formatDuration(_position) : _formatDuration(_duration),
                  style: TextStyle(
                    color: started && !mine ? ChatStyle.brand : metaColor,
                    fontSize: 12.sp,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (widget.meta != null) widget.meta!,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarWithMic(ChatStyle style, bool mine) {
    final bubble = mine ? style.sentBubble : style.receivedBubble;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppAvatar(url: widget.avatarUrl, radius: 23.r, fallbackIcon: widget.avatarFallbackIcon),
        Positioned(
          left: -3.r,
          bottom: -2.r,
          child: Container(
            width: 19.r,
            height: 19.r,
            decoration: BoxDecoration(color: bubble, shape: BoxShape.circle),
            child: Icon(LucideIcons.mic, size: 12.r, color: mine ? style.readTick : ChatStyle.brand),
          ),
        ),
      ],
    );
  }

  Widget _speedButton(ChatStyle style, bool mine) {
    return Semantics(
      button: true,
      label: 'Playback speed $_speedLabel',
      child: InkResponse(
        onTap: _toggleSpeed,
        radius: 26.r,
        child: Container(
          decoration: BoxDecoration(
            color: mine ? Colors.white.withValues(alpha: 0.18) : style.receivedText.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            _speedLabel,
            style: TextStyle(
              color: mine ? Colors.white : style.receivedText,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Waveform bars drawn in one pass (cheaper than one widget per bar on low-end phones), with a dot at the
/// play position. [levels] are the recorded bars (0..1); without them a fixed pattern from [seed] is used.
class WaveformPainter extends CustomPainter {
  WaveformPainter({
    required this.levels,
    required this.seed,
    required this.progress,
    required this.played,
    required this.rest,
    required this.dot,
    this.showDot = true,
  });

  final List<double>? levels;
  final int seed;
  final double progress;
  final Color played;
  final Color rest;
  final Color dot;
  final bool showDot;

  static const double _barWidth = 2.6;
  static const double _gap = 1.9;

  /// [count] bars from the recorded levels (peak per slice), or a stable pattern for older notes
  static List<double> resample(List<double>? levels, int count, int seed) {
    if (count <= 0) return const [];
    if (levels == null || levels.isEmpty) {
      final random = Random(seed);
      return List.generate(count, (_) => 0.18 + random.nextDouble() * 0.82);
    }
    return List.generate(count, (i) {
      final start = (i * levels.length / count).floor();
      final end = max(start + 1, ((i + 1) * levels.length / count).ceil());
      var peak = 0.0;
      for (var j = start; j < end && j < levels.length; j++) {
        peak = max(peak, levels[j]);
      }
      return peak.clamp(0.12, 1.0);
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = ((size.width + _gap) / (_barWidth + _gap)).floor();
    if (count <= 0) return;
    final bars = resample(levels, count, seed);
    final step = count > 1 ? (size.width - _barWidth) / (count - 1) : 0.0;
    final mid = size.height / 2;
    final maxH = size.height * 0.82;
    final playedPaint = Paint()..color = played;
    final restPaint = Paint()..color = rest;
    for (var i = 0; i < count; i++) {
      final x = i * step;
      final h = max(3.0, bars[i] * maxH);
      final isPlayed = count > 1 ? (i / (count - 1)) <= progress : progress > 0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, mid - h / 2, _barWidth, h), const Radius.circular(1.5)),
        isPlayed ? playedPaint : restPaint,
      );
    }
    if (showDot) {
      final dx = (progress * (size.width - 10)) + 5;
      canvas.drawCircle(Offset(dx, mid), 6, Paint()..color = dot);
    }
  }

  @override
  bool shouldRepaint(WaveformPainter old) =>
      old.progress != progress ||
      old.played != played ||
      old.rest != rest ||
      old.dot != dot ||
      old.levels != levels ||
      old.showDot != showDot;
}
