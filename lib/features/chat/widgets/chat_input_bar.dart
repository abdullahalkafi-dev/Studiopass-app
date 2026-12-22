import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/chat_style.dart';
import 'package:studiopass/features/chat/widgets/voice_note_player.dart';
import 'package:studiopass/core/utils/app_contents.dart';
import 'package:studiopass/features/chat/services/voice_playback_manager.dart';
import '../controllers/chat_controller.dart';

class ChatInputBar extends StatefulWidget {
  const ChatInputBar({super.key});

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> with SingleTickerProviderStateMixin {
  late final ChatController controller;
  late final AudioRecorder _audioRecorder;
  late final AnimationController _pulseController;
  late final Future<Directory> _tempDirFuture;

  bool _hasText = false;
  bool _isRecording = false;
  bool _isLocked = false;
  bool _isCancelling = false;
  Timer? _recordTimer;
  String? _currentAudioPath;
  double _dragX = 0;
  double _dragY = 0;

  /// Real recording length (a 1-second timer used to round 1.9 s down to 1 s and refuse anything under 1 s)
  final Stopwatch _recordWatch = Stopwatch();
  StreamSubscription<Amplitude>? _amplitudeSub;
  final List<double> _levels = [];
  bool _startInProgress = false;
  bool _isStopping = false;

  // Listener-based hold gesture (WhatsApp-like, ~180ms, survives slides)
  Timer? _holdStartTimer;
  bool _pointerDown = false;
  bool _releaseDuringStart = false;
  bool _holdFired = false;
  Offset? _pointerDownGlobal;

  // Listen before sending: a locked recording stopped with the stop button
  String? _previewPath;
  int _previewDurationMs = 0;
  List<double>? _previewWaveform;
  AudioPlayer? _previewPlayer;
  bool _previewPlaying = false;
  Duration _previewPosition = Duration.zero;
  final List<StreamSubscription> _previewSubs = [];

  static const int _minVoiceMs = 500;
  static const Duration _maxVoiceLength = Duration(minutes: 15);
  static const int _waveformBars = 48;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ChatController>();
    _audioRecorder = AudioRecorder();
    _tempDirFuture = getTemporaryDirectory();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _hasText = controller.messageController.text.trim().isNotEmpty;
    controller.messageController.addListener(_onTextChanged);
    // Old voice-note files (kept for retry / instant replay) are removed by ChatController after 24 h
  }

  @override
  void dispose() {
    controller.messageController.removeListener(_onTextChanged);
    _recordTimer?.cancel();
    _holdStartTimer?.cancel();
    _amplitudeSub?.cancel();
    _pulseController.dispose();
    // Leaving the chat throws away an unsent recording or preview
    final unsent = _currentAudioPath ?? _previewPath;
    try {
      _audioRecorder.dispose();
    } catch (_) {}
    _disposePreviewPlayer();
    _cleanupTempAudio(unsent);
    super.dispose();
  }

  void _onTextChanged() {
    final hasContent = controller.messageController.text.trim().isNotEmpty;
    if (_hasText != hasContent) {
      setState(() {
        _hasText = hasContent;
      });
    }
  }

  // --- Voice Note Recording Handlers ---

  int get _recordSeconds => _recordWatch.elapsed.inSeconds;

  Future<void> _startRecording() async {
    if (_isRecording || _startInProgress) return;
    // Show offline / no credits: say so now, not after the user has talked
    if (!controller.canRecordVoiceNote()) return;
    _startInProgress = true;
    try {
      // First use: the permission dialog takes the finger off the mic, so ask and stop there
      if (!await Permission.microphone.isGranted) {
        final status = await Permission.microphone.request();
        _releaseDuringStart = false;
        if (status.isGranted) {
          Get.snackbar(
            'Voice Note',
            'Microphone allowed. Hold the mic to record.',
            duration: const Duration(seconds: 2),
            snackPosition: SnackPosition.BOTTOM,
          );
        } else {
          Get.snackbar(
            'Permission Denied',
            'Microphone access is required to record voice notes.',
            backgroundColor: Colors.red.withValues(alpha: 0.8),
            colorText: Colors.white,
          );
        }
        return;
      }

      // Silence any voice note that is playing (not awaited: recording must start at once)
      unawaited(VoicePlaybackManager.instance.stopAll());

      final tempDir = await _tempDirFuture;
      final filePath =
          '${tempDir.path}/studiopass_vn_${DateTime.now().millisecondsSinceEpoch}.m4a';
      _currentAudioPath = filePath;

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          // Voice-only: mono 22.05 kHz @ 32 kbps ≈ 8× smaller than 128k/44.1k
          bitRate: 32000,
          sampleRate: 22050,
          numChannels: 1,
        ),
        path: filePath,
      );
      _recordWatch
        ..reset()
        ..start();
      _levels.clear();
      _amplitudeSub?.cancel();
      _amplitudeSub = _audioRecorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((amp) {
        _levels.add(_normalizeLevel(amp.current));
        // The locked panel shows the live waveform: redraw on every reading (10/s)
        // so it moves smoothly instead of jumping with the 250 ms timer.
        if (_isLocked && mounted) setState(() {});
      });

      HapticFeedback.mediumImpact();

      if (!mounted) return;
      // _isCancelling is kept: a gesture cancelled while the recorder was starting must still discard it
      setState(() {
        _isRecording = true;
        _isLocked = false;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
        if (!mounted) return;
        // A forgotten recording (phone in a pocket) ends by itself
        if (_recordWatch.elapsed >= _maxVoiceLength) {
          _isLocked ? _stopToPreview() : _stopAndSendRecording();
          return;
        }
        setState(() {});
      });

      // Finger already lifted while recorder was starting → finish now
      if (_releaseDuringStart) {
        _releaseDuringStart = false;
        if (_isCancelling) {
          await _cancelRecording();
        } else {
          await _stopAndSendRecording();
        }
      }
    } catch (e) {
      debugPrint('Error starting voice note recording: $e');
      _releaseDuringStart = false;
      _recordWatch.stop();
      _cleanupTempAudio(_currentAudioPath);
      _currentAudioPath = null;
      _resetRecordingState();
    } finally {
      _startInProgress = false;
    }
  }

  /// dBFS (about -60 quiet .. 0 loud) to a 0..1 bar height
  double _normalizeLevel(double db) {
    if (db.isNaN || db.isInfinite) return 0.05;
    return ((db + 50) / 50).clamp(0.05, 1.0);
  }

  /// The recorded loudness squeezed into a fixed number of bars for the bubble
  List<double>? _compactWaveform(List<double> levels) {
    if (levels.isEmpty) return null;
    final bars = <double>[];
    for (var i = 0; i < _waveformBars; i++) {
      final start = (i * levels.length / _waveformBars).floor();
      final end = ((i + 1) * levels.length / _waveformBars).ceil().clamp(start + 1, levels.length);
      var peak = 0.0;
      for (var j = start; j < end && j < levels.length; j++) {
        if (levels[j] > peak) peak = levels[j];
      }
      bars.add(double.parse(peak.toStringAsFixed(2)));
    }
    return bars;
  }

  int _secondsFor(int ms) => (ms / 1000).round().clamp(1, 1 << 30);

  /// Always stops the recorder (a hold under 1 s used to leave it running, so the next note failed).
  Future<({String? path, int ms, List<double>? waveform})> _finishRecording() async {
    _recordTimer?.cancel();
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _recordWatch.stop();
    final ms = _recordWatch.elapsedMilliseconds;
    final path = _currentAudioPath;
    _currentAudioPath = null;
    try {
      await _audioRecorder.stop();
    } catch (e) {
      debugPrint('Error stopping voice note recording: $e');
    }
    return (path: path, ms: ms, waveform: _compactWaveform(_levels));
  }

  void _showHoldHint() {
    Get.snackbar(
      'Voice Note',
      'Hold the mic to record. Slide left to cancel, up to lock.',
      duration: const Duration(seconds: 2),
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> _stopAndSendRecording() async {
    if (_isStopping || !_isRecording) return;
    _isStopping = true;
    // Composer comes back at once; the note appears as a sending bubble
    _resetRecordingState();
    try {
      final rec = await _finishRecording();
      final path = rec.path;
      if (path == null) return;
      if (rec.ms < _minVoiceMs || !File(path).existsSync()) {
        _cleanupTempAudio(path);
        _showHoldHint();
        return;
      }
      HapticFeedback.lightImpact();
      // The chat owns the file from here (kept for retry and replay)
      unawaited(controller.sendVoiceNote(File(path), _secondsFor(rec.ms), waveform: rec.waveform));
    } finally {
      _isStopping = false;
    }
  }

  Future<void> _cancelRecording() async {
    if (_isStopping) return;
    _isStopping = true;
    _resetRecordingState();
    HapticFeedback.lightImpact();
    try {
      final rec = await _finishRecording();
      _cleanupTempAudio(rec.path);
    } finally {
      _isStopping = false;
    }
  }

  // --- Listen before sending (locked mode) ---

  Future<void> _stopToPreview() async {
    if (_isStopping || !_isRecording) return;
    _isStopping = true;
    try {
      final rec = await _finishRecording();
      final path = rec.path;
      if (!mounted) return;
      if (path == null || rec.ms < _minVoiceMs || !File(path).existsSync()) {
        _cleanupTempAudio(path);
        _resetRecordingState();
        _showHoldHint();
        return;
      }
      HapticFeedback.lightImpact();
      setState(() {
        _isRecording = false;
        _isLocked = false;
        _isCancelling = false;
        _dragX = 0;
        _dragY = 0;
        _previewPath = path;
        _previewDurationMs = rec.ms;
        _previewWaveform = rec.waveform;
        _previewPosition = Duration.zero;
        _previewPlaying = false;
      });
    } finally {
      _isStopping = false;
    }
  }

  AudioPlayer _createPreviewPlayer() {
    final player = AudioPlayer();
    player.setReleaseMode(ReleaseMode.stop);
    _previewSubs.addAll([
      player.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => _previewPlaying = s == PlayerState.playing);
      }),
      player.onPositionChanged.listen((p) {
        if (mounted) setState(() => _previewPosition = p);
      }),
      player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _previewPlaying = false;
            _previewPosition = Duration.zero;
          });
        }
      }),
    ]);
    return player;
  }

  Future<void> _togglePreviewPlay() async {
    final path = _previewPath;
    if (path == null) return;
    try {
      final player = _previewPlayer ??= _createPreviewPlayer();
      if (_previewPlaying) {
        await player.pause();
        return;
      }
      unawaited(VoicePlaybackManager.instance.stopAll());
      if (player.source == null || _previewPosition == Duration.zero) {
        await player.play(DeviceFileSource(path));
      } else {
        await player.resume();
      }
    } catch (e) {
      debugPrint('Voice note preview error: $e');
    }
  }

  Future<void> _seekPreview(double fraction) async {
    final player = _previewPlayer;
    if (player == null || _previewDurationMs <= 0) return;
    final target = Duration(milliseconds: (_previewDurationMs * fraction).round());
    try {
      if (player.source == null) await player.setSource(DeviceFileSource(_previewPath!));
      await player.seek(target);
      if (mounted) setState(() => _previewPosition = target);
    } catch (_) {}
  }

  /// Screen-reader seeking: jump [deltaMs] forward / back inside the recording
  void _seekPreviewBy(int deltaMs) {
    if (_previewDurationMs <= 0) return;
    final target = (_previewPosition.inMilliseconds + deltaMs).clamp(0, _previewDurationMs);
    _seekPreview(target / _previewDurationMs);
  }

  void _disposePreviewPlayer() {
    for (final s in _previewSubs) {
      s.cancel();
    }
    _previewSubs.clear();
    final player = _previewPlayer;
    _previewPlayer = null;
    if (player != null) {
      player.stop().whenComplete(player.dispose);
    }
  }

  void _clearPreview({required bool deleteFile}) {
    final path = _previewPath;
    _disposePreviewPlayer();
    if (deleteFile) _cleanupTempAudio(path);
    if (mounted) {
      setState(() {
        _previewPath = null;
        _previewDurationMs = 0;
        _previewWaveform = null;
        _previewPlaying = false;
        _previewPosition = Duration.zero;
      });
    }
  }

  void _discardPreview() {
    HapticFeedback.lightImpact();
    _clearPreview(deleteFile: true);
  }

  void _sendPreview() {
    final path = _previewPath;
    if (path == null) return;
    final seconds = _secondsFor(_previewDurationMs);
    final waveform = _previewWaveform;
    _clearPreview(deleteFile: false);
    if (!File(path).existsSync()) return;
    HapticFeedback.lightImpact();
    unawaited(controller.sendVoiceNote(File(path), seconds, waveform: waveform));
  }

  void _cleanupTempAudio(String? path) {
    if (path != null) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          file.deleteSync();
        }
      } catch (_) {}
    }
  }

  void _resetRecordingState() {
    if (mounted) {
      setState(() {
        _isRecording = false;
        _isLocked = false;
        _isCancelling = false;
        _dragX = 0;
        _dragY = 0;
        _releaseDuringStart = false;
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(1, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  // --- Image Pick & Pre-Send Preview Modal ---

  Future<void> _pickImage(BuildContext context) async {
    final colors = AppColorScheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (context) {
        // Round coloured buttons with a label, like the attach sheet people know from WhatsApp
        Widget option(IconData icon, String label, VoidCallback onTap) {
          return Semantics(
            button: true,
            label: label,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58.r,
                      height: 58.r,
                      decoration: vaIconTile(context),
                      child: Icon(icon, color: colors.accentText, size: 25.r),
                    ),
                    SizedBox(height: 8.h),
                    Text(label, style: TextStyle(color: colors.textPrimary, fontSize: 13.sp)),
                  ],
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: colors.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    option(LucideIcons.image, 'Gallery', () {
                      Get.back();
                      _pickAndPreviewImage(ImageSource.gallery);
                    }),
                    SizedBox(width: 12.w),
                    option(LucideIcons.camera, 'Camera', () {
                      Get.back();
                      _pickAndPreviewImage(ImageSource.camera);
                    }),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndPreviewImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 75,
      );

      if (image != null && mounted) {
        final file = File(image.path);
        _showImagePreviewModal(file);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      Get.snackbar('Error', 'Failed to select photo.');
    }
  }

  void _showImagePreviewModal(File file) {
    final captionController = TextEditingController();
    // The photo belongs to this chat even if another one is opened while it uploads
    final photoStationId = controller.activeStationId.value;
    final isUploading = false.obs;

    // Cannot be swiped or tapped away, and Back / X are off while uploading: the Get.back() after the upload
    // therefore always closes THIS sheet and never another screen
    Get.bottomSheet(
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      Obx(() => PopScope(
        canPop: !isUploading.value,
        child: Container(
        height: 0.85.sh,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: isUploading.value ? null : () => Get.back(),
                    ),
                    Text(
                      'Preview Photo',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 48.w),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Image Preview
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.r),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16.r),
                      child: Image.file(
                        file,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),

              // Caption input and Send button
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: AppColorScheme.of(context).cardBackground,
                  border: Border(
                    top: BorderSide(
                      color: AppColorScheme.of(context).border,
                      width: 0.5,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        decoration: BoxDecoration(
                          color: AppColorScheme.of(context).inputBackground,
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                        child: TextField(
                          controller: captionController,
                          style: TextStyle(
                            color: AppColorScheme.of(context).textPrimary,
                            fontSize: 14.sp,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Add a caption...',
                            hintStyle: TextStyle(
                              color: AppColorScheme.of(context).textSecondary,
                              fontSize: 14.sp,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Obx(() {
                      return Semantics(
                        button: true,
                        enabled: !isUploading.value,
                        label: 'Send photo',
                        child: GestureDetector(
                        onTap: isUploading.value
                            ? null
                            : () async {
                                isUploading.value = true;
                                try {
                                  final imageUrl = await controller.uploadImage(file);
                                  if (imageUrl != null) {
                                    final caption = captionController.text.trim();
                                    await controller.sendMessage(
                                      imageUrl: imageUrl,
                                      textOverride: caption,
                                      stationId: photoStationId,
                                    );
                                    Get.back();
                                  }
                                } finally {
                                  isUploading.value = false;
                                }
                              },
                        child: Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: const BoxDecoration(
                            color: ChatStyle.action,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: isUploading.value
                                ? SizedBox(
                                    width: 20.r,
                                    height: 20.r,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: ChatStyle.onAction,
                                    ),
                                  )
                                : Icon(
                                    LucideIcons.send,
                                    color: ChatStyle.onAction,
                                    size: 20.r,
                                  ),
                          ),
                        ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      )),
    );
  }

  // WhatsApp-style gesture thresholds (logical px)
  static const double _cancelThreshold = 72;
  static const double _lockThreshold = 100;
  static const double _maxCancelDrag = 120;
  static const double _maxLockDrag = 140;

  // --- UI Builders ---

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final style = ChatStyle.of(context);
    final panelMode = _previewPath != null || (_isRecording && _isLocked);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom > 0 ? 0.0 : MediaQuery.of(context).padding.bottom;

    // VA1: the composer is the same glass bar as the header (client footer)
    return Container(
      padding: panelMode
          ? EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 14.h + bottomInset)
          : EdgeInsets.fromLTRB(13.w, 6.h, 9.w, 6.h + bottomInset),
      decoration: panelMode
          ? BoxDecoration(color: style.panel, border: Border(top: BorderSide(color: style.barEdge)))
          : style.barDecoration(top: true),
      // Preview / locked hands-free panels replace the composer entirely.
      // Unlocked recording keeps the SAME Stack so the long-press
      // GestureDetector on the mic never unmounts mid-gesture.
      child: _previewPath != null
          ? _buildPreviewBar(colors)
          : _isRecording && _isLocked
              ? _buildLockedRecordingBar(colors)
              : _buildComposerStack(colors),
    );
  }

  /// Stack: left content (text/recording HUD) + lock target + finger-tracked mic.
  Widget _buildComposerStack(dynamic colors) {
    final lockProgress = (_dragY.abs() / _lockThreshold).clamp(0.0, 1.0);
    final cancelProgress = (_dragX.abs() / _cancelThreshold).clamp(0.0, 1.0);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 52.h),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Left: normal input OR recording HUD (never owns the mic gesture). It is the only child that is not
          // positioned, so it sizes the stack: a long, multi-line message makes the composer taller.
          Padding(
            padding: EdgeInsets.only(right: 52.r, top: 4.r, bottom: 4.r),
            child: _isRecording
                ? SizedBox(height: 44.r, child: _buildRecordingHud(colors, cancelProgress))
                : _buildInputContent(colors),
          ),

          // Lock pad above the mic (WhatsApp-style target) — never blocks hits
          if (_isRecording)
            Positioned(
              right: 10.w,
              bottom: 54.h,
              child: IgnorePointer(
                child: Opacity(
                  opacity: lockProgress.clamp(0.0, 1.0),
                  child: Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: _isLocked
                          ? Colors.green.withValues(alpha: 0.2)
                          : colors.inputBackground,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: lockProgress > 0.85
                            ? Colors.green
                            : colors.border,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 18.r,
                      color: lockProgress > 0.85
                          ? Colors.green
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),

          // Trash while sliding to cancel
          if (_isRecording && cancelProgress > 0.35)
            Positioned(
              left: 8.w,
              bottom: 8.h,
              child: IgnorePointer(
                child: Opacity(
                  opacity: cancelProgress,
                  child: Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                    size: 22.r,
                  ),
                ),
              ),
            ),

          // Mic / Send — ALWAYS in this slot. Listener (not long-press)
          // so hold starts fast and continues outside the 48px circle.
          Positioned(
            right: 0,
            bottom: 0,
            child: Transform.translate(
              offset: Offset(_dragX, _dragY),
              child: Listener(
                key: const ValueKey('chat_action_mic'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onMicPointerDown,
                onPointerMove: _onMicPointerMove,
                onPointerUp: _onMicPointerUp,
                onPointerCancel: _onMicPointerCancel,
                child: GestureDetector(
                  // Quick tap only: the hint must not pop up after a note was recorded and sent
                  onTap: () {
                    if (_isRecording || _pointerDown || _holdFired) return;
                    _showHoldHint();
                  },
                  child: Padding(
                    // Enlarge the hit target around the 44 px mic
                    padding: EdgeInsets.all(4.r),
                    child: _buildMicOrSendButton(colors),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onMicPointerDown(PointerDownEvent event) {
    if (_isRecording || _isLocked || _hasText || _previewPath != null || _isStopping) return;
    _pointerDown = true;
    _releaseDuringStart = false;
    _holdFired = false;
    _isCancelling = false;
    _pointerDownGlobal = event.position;

    // WhatsApp starts after a short hold (~180ms), not full 500ms long-press
    _holdStartTimer?.cancel();
    _holdStartTimer = Timer(const Duration(milliseconds: 180), () {
      if (!_pointerDown || _isRecording || _hasText) return;
      _holdFired = true;
      _startRecording();
    });
  }

  void _onMicPointerMove(PointerMoveEvent event) {
    if (!_pointerDown) return;
    if (!_isRecording || _isLocked) return;

    final origin = _pointerDownGlobal;
    if (origin == null) return;
    final dx = event.position.dx - origin.dx;
    final dy = event.position.dy - origin.dy;

    setState(() {
      _dragX = dx.clamp(-_maxCancelDrag, 0.0);
      _dragY = dy.clamp(-_maxLockDrag, 0.0);

      final wasCancelling = _isCancelling;
      _isCancelling = dx <= -_cancelThreshold;

      if (_isCancelling && !wasCancelling) {
        HapticFeedback.selectionClick();
      }

      if (!_isCancelling &&
          dy <= -_lockThreshold &&
          dy.abs() > dx.abs() * 1.2) {
        _isLocked = true;
        _isCancelling = false;
        _dragX = 0;
        _dragY = 0;
        HapticFeedback.heavyImpact();
      }
    });
  }

  void _onMicPointerUp(PointerUpEvent event) {
    _holdStartTimer?.cancel();
    _pointerDown = false;
    _pointerDownGlobal = null;

    if (_isLocked) {
      // Hands-free: finger lifted after lock — keep recording
      if (mounted) {
        setState(() {
          _dragX = 0;
          _dragY = 0;
          _isCancelling = false;
        });
      }
      return;
    }

    if (!_isRecording) {
      // Recorder still starting (async): finish as soon as it runs. A quick tap never started it.
      if (_startInProgress) _releaseDuringStart = true;
      return;
    }

    if (_isCancelling) {
      _cancelRecording();
    } else {
      _stopAndSendRecording();
    }
  }

  void _onMicPointerCancel(PointerCancelEvent event) {
    _holdStartTimer?.cancel();
    _pointerDown = false;
    _pointerDownGlobal = null;
    if (_isRecording && !_isLocked) {
      _cancelRecording();
    } else if (_startInProgress) {
      // The gesture was taken away while the recorder was starting: throw that recording away
      _isCancelling = true;
      _releaseDuringStart = true;
    }
  }

  /// Left side when idle (client footer): round blue attach button · grey borderless field with the
  /// sticker / emoji and camera buttons inside it.
  Widget _buildInputContent(dynamic colors) {
    final style = ChatStyle.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          button: true,
          label: 'Send a photo',
          child: InkResponse(
            onTap: () => _pickImage(context),
            radius: 24.r,
            child: Container(
              width: 44.r,
              height: 44.r,
              decoration: const BoxDecoration(color: ChatStyle.action, shape: BoxShape.circle),
              child: Icon(LucideIcons.paperclip, size: 21.r, color: ChatStyle.onAction),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Container(
            constraints: BoxConstraints(minHeight: 44.r),
            padding: EdgeInsets.only(left: 16.w, right: 2.w),
            decoration: BoxDecoration(
              color: style.field,
              borderRadius: BorderRadius.circular(22.r),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.messageController,
                    style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                    textCapitalization: TextCapitalization.sentences,
                    // Grows up to 5 lines, then scrolls. The keyboard's Enter key adds a line; sending is the Send button.
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    minLines: 1,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Message',
                      hintStyle: TextStyle(color: style.fieldHint, fontSize: 16.sp),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 11.r),
                    ),
                  ),
                ),
                _plainIconButton(
                  icon: LucideIcons.sticker,
                  size: 21,
                  color: style.icon,
                  tooltip: 'Emoji and stickers',
                  onTap: () => _showStickerPicker(context, colors),
                ),
                // Camera: one tap to a photo (hidden while typing, as in WhatsApp)
                if (!_hasText)
                  _plainIconButton(
                    icon: LucideIcons.camera,
                    size: 21,
                    color: style.icon,
                    tooltip: 'Take a photo',
                    onTap: () => _pickAndPreviewImage(ImageSource.camera),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _plainIconButton({
    required IconData icon,
    required double size,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 22.r,
        child: SizedBox(
          width: 38.r,
          height: 44.r,
          child: Icon(icon, size: size.r, color: color),
        ),
      ),
    );
  }

  /// Left side while holding to record: timer + slide hint (compact, no overflow).
  Widget _buildRecordingHud(dynamic colors, double cancelProgress) {
    return Container(
      padding: EdgeInsets.only(left: 4.w, right: 8.w),
      child: Row(
        children: [
          FadeTransition(
            opacity: _pulseController,
            child: Container(
              width: 10.r,
              height: 10.r,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            _formatDuration(_recordSeconds),
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14.sp,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              opacity: (1 - cancelProgress).clamp(0.0, 1.0),
              child: Text(
                _dragY.abs() > 20 && !_isCancelling
                    ? '↑ Lock'
                    : '← Slide to cancel',
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 12.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Hands-free locked recording, as a full-width panel:
  ///   ● 0:07                    [live waveform]
  ///   [delete]        [stop: listen]        [send]
  Widget _buildLockedRecordingBar(dynamic colors) {
    final style = ChatStyle.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            FadeTransition(
              opacity: _pulseController,
              child: Container(
                width: 10.r,
                height: 10.r,
                decoration: const BoxDecoration(color: ChatStyle.live, shape: BoxShape.circle),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              _formatDuration(_recordSeconds),
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 22.sp,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(width: 16.w),
            // Live loudness of the last few seconds
            Expanded(
              child: SizedBox(
                height: 32.h,
                child: CustomPaint(
                  painter: WaveformPainter(
                    levels: _recentLevels(),
                    seed: 0,
                    progress: 1,
                    played: colors.textSecondary,
                    rest: colors.textSecondary,
                    dot: Colors.transparent,
                    showDot: false,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        _panelButtons(
          style: style,
          onDelete: _cancelRecording,
          middle: _roundIconButton(
            icon: Icons.stop_rounded,
            color: ChatStyle.live,
            background: Colors.transparent,
            border: ChatStyle.live,
            onTap: _stopToPreview,
            tooltip: 'Stop and listen',
            size: 54,
          ),
          onSend: _stopAndSendRecording,
        ),
      ],
    );
  }

  /// Recorded, not sent yet (the panel from WhatsApp):
  ///   0:04          [waveform with progress, tap to seek]
  ///   [delete]        [play / pause]        [send]
  Widget _buildPreviewBar(dynamic colors) {
    final style = ChatStyle.of(context);
    final total = _previewDurationMs;
    final progress = total > 0 ? (_previewPosition.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
    final started = _previewPlaying || _previewPosition > Duration.zero;
    final shown = started ? _previewPosition.inSeconds : _secondsFor(total);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              _formatDuration(shown),
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 22.sp,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  void seekAt(double dx) => _seekPreview((dx / box.maxWidth).clamp(0.0, 1.0));
                  return Semantics(
                    slider: true,
                    label: 'Recording position',
                    value: '$shown of ${_secondsFor(total)} seconds',
                    increasedValue: '${shown + 5 > _secondsFor(total) ? _secondsFor(total) : shown + 5} seconds',
                    decreasedValue: '${shown >= 5 ? shown - 5 : 0} seconds',
                    onIncrease: () => _seekPreviewBy(5000),
                    onDecrease: () => _seekPreviewBy(-5000),
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => seekAt(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
                    child: SizedBox(
                      height: 34.h,
                      child: CustomPaint(
                        size: Size(box.maxWidth, 34.h),
                        painter: WaveformPainter(
                          levels: _previewWaveform,
                          seed: total,
                          progress: progress,
                          played: ChatStyle.brand,
                          rest: style.waveRest,
                          dot: ChatStyle.brand,
                          showDot: started,
                        ),
                      ),
                    ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        _panelButtons(
          style: style,
          onDelete: _discardPreview,
          middle: _roundIconButton(
            icon: _previewPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: ChatStyle.live,
            background: Colors.transparent,
            border: ChatStyle.live,
            onTap: _togglePreviewPlay,
            tooltip: _previewPlaying ? 'Pause' : 'Listen',
            size: 54,
          ),
          onSend: _sendPreview,
        ),
      ],
    );
  }

  /// delete (left) · [middle] · send (right), big and easy to hit
  Widget _panelButtons({
    required ChatStyle style,
    required VoidCallback onDelete,
    required Widget middle,
    required VoidCallback onSend,
  }) {
    final colors = AppColorScheme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _roundIconButton(
          icon: LucideIcons.trash2,
          color: colors.textPrimary,
          background: Colors.transparent,
          onTap: onDelete,
          tooltip: 'Delete recording',
          size: 54,
          iconSize: 28,
        ),
        middle,
        _roundIconButton(
          icon: LucideIcons.send,
          color: ChatStyle.onAction,
          background: ChatStyle.action,
          onTap: onSend,
          tooltip: 'Send voice note',
          size: 56,
          iconSize: 24,
        ),
      ],
    );
  }

  List<double> _recentLevels() {
    const count = 40;
    if (_levels.length >= count) return _levels.sublist(_levels.length - count);
    return [...List<double>.filled(count - _levels.length, 0.05), ..._levels];
  }

  Widget _roundIconButton({
    required IconData icon,
    required Color color,
    required Color background,
    required VoidCallback onTap,
    required String tooltip,
    double size = 40,
    double iconSize = 22,
    Color? border,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: (size / 2 + 4).r,
        child: Container(
          width: size.r,
          height: size.r,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: border != null ? Border.all(color: border, width: 2) : null,
          ),
          child: Icon(icon, color: color, size: iconSize.r),
        ),
      ),
    );
  }

  /// Mic (or Send when text is present). Same key always.
  Widget _buildMicOrSendButton(dynamic colors) {
    if (_isRecording) {
      final cancelColor = _isCancelling ? Colors.red : ChatStyle.action;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 44.r,
        height: 44.r,
        decoration: BoxDecoration(
          color: cancelColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: cancelColor.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(
          _isCancelling ? LucideIcons.trash2 : LucideIcons.mic,
          color: _isCancelling ? Colors.white : ChatStyle.onAction,
          size: 22.r,
        ),
      );
    }

    return Obx(() {
      final isBusy = controller.isSending.value || controller.isCooldown.value;

      if (_hasText) {
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: isBusy ? 0.55 : 1.0,
          child: Semantics(
            button: true,
            enabled: !isBusy,
            label: 'Send message',
            child: GestureDetector(
            key: const ValueKey('chat_action_send'),
            onTap: isBusy ? null : () => controller.sendMessage(),
            child: Container(
              width: 44.r,
              height: 44.r,
              decoration: const BoxDecoration(
                color: ChatStyle.action,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isBusy
                    ? SizedBox(
                        width: 18.r,
                        height: 18.r,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ChatStyle.onAction,
                        ),
                      )
                    : Icon(LucideIcons.send, color: ChatStyle.onAction, size: 20.r),
              ),
            ),
          ),
          ),
        );
      }

      return Semantics(
        button: true,
        label: 'Record a voice note',
        hint: 'Press and hold to record. Slide left to cancel, up to lock.',
        child: Container(
          width: 44.r,
          height: 44.r,
          decoration: const BoxDecoration(
            color: ChatStyle.action,
            shape: BoxShape.circle,
          ),
          child: Icon(LucideIcons.mic, color: ChatStyle.onAction, size: 22.r),
        ),
      );
    });
  }

  static const List<String> _commonEmojis = [
    '😀', '😂', '🥰', '😍', '😎', '🤔', '😢', '😡',
    '👍', '👏', '🙏', '💪', '🔥', '❤️', '💔', '✨',
    '🎉', '🎵', '🎤', '📻', '📺', '⭐', '💯', '✅',
    '😭', '🤗', '😴', '🤯', '🥳', '😇', '🤝', '🙌',
  ];

  /// Shows the chosen sticker large and sends it only after "Send". It costs 1 credit and never takes the typed
  /// message with it (that stays in the box).
  Future<void> _confirmSticker(String assetPath, String id) async {
    final colors = AppColorScheme.of(context);
    final style = ChatStyle.of(context);
    final hasDraft = controller.messageController.text.trim().isNotEmpty;
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: style.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 150.r,
              height: 150.r,
              child: SvgPicture.asset(assetPath, fit: BoxFit.contain, semanticsLabel: 'Sticker preview'),
            ),
            SizedBox(height: 12.h),
            Text(
              'Send this sticker?',
              style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4.h),
            Text(
              hasDraft ? 'It uses 1 Studio Credit. Your typed message stays in the box.' : 'It uses 1 Studio Credit.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ChatStyle.action, foregroundColor: ChatStyle.onAction),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (send == true && mounted) {
      controller.sendMessage(stickerUrl: '/stickers/$id.svg');
    }
  }

  /// The button inside the message field: emoji (added to the text) and stickers (previewed, then sent) in one sheet.
  void _showStickerPicker(BuildContext context, dynamic colors) {
    final style = ChatStyle.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: style.panel,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        Widget title(String t) => Padding(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
              child: Text(
                t,
                style: TextStyle(color: colors.textSecondary, fontWeight: FontWeight.w600, fontSize: 13.sp),
              ),
            );
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.5,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      margin: EdgeInsets.only(top: 8.h),
                      width: 36.w,
                      height: 4.h,
                      decoration: BoxDecoration(color: style.line, borderRadius: BorderRadius.circular(2.r)),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: title('Emoji')),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                      mainAxisSpacing: 4.h,
                      crossAxisSpacing: 4.w,
                    ),
                    itemCount: _commonEmojis.length,
                    itemBuilder: (_, i) => InkResponse(
                      onTap: () {
                        controller.messageController.text += _commonEmojis[i];
                        Navigator.pop(ctx);
                      },
                      child: Center(child: Text(_commonEmojis[i], style: TextStyle(fontSize: 24.sp))),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: title('Stickers')),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 16.h),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10.h,
                      crossAxisSpacing: 10.w,
                    ),
                    itemCount: AppAssets.stickers.length,
                    itemBuilder: (_, i) {
                      final sticker = AppAssets.stickers[i];
                      return Semantics(
                        button: true,
                        label: 'Send sticker',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14.r),
                          onTap: () {
                            Navigator.pop(ctx);
                            _confirmSticker(sticker['path']!, sticker['id']!);
                          },
                          child: Container(
                            decoration: BoxDecoration(color: style.field, borderRadius: BorderRadius.circular(14.r)),
                            padding: EdgeInsets.all(10.w),
                            child: SvgPicture.asset(sticker['path']!, fit: BoxFit.contain),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
