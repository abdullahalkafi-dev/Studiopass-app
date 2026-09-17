import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:studiopass/core/theme/app_colors.dart';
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

  bool _hasText = false;
  bool _isRecording = false;
  bool _isLocked = false;
  bool _isCancelling = false;
  int _recordDurationSeconds = 0;
  Timer? _recordTimer;
  String? _currentAudioPath;
  double _dragX = 0;
  double _dragY = 0;

  // Listener-based hold gesture (WhatsApp-like, ~180ms, survives slides)
  Timer? _holdStartTimer;
  bool _pointerDown = false;
  bool _releaseDuringStart = false;
  Offset? _pointerDownGlobal;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ChatController>();
    _audioRecorder = AudioRecorder();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _hasText = controller.messageController.text.trim().isNotEmpty;
    controller.messageController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    controller.messageController.removeListener(_onTextChanged);
    _recordTimer?.cancel();
    _holdStartTimer?.cancel();
    _pulseController.dispose();
    try {
      _audioRecorder.dispose();
    } catch (_) {}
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

  Future<void> _startRecording() async {
    if (_isRecording) return;
    try {
      // Silence any active voice note playback before recording
      await VoicePlaybackManager.instance.stopAll();

      final hasPermission = await _audioRecorder.hasPermission();
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) {
          Get.snackbar(
            'Permission Denied',
            'Microphone access is required to record voice notes.',
            backgroundColor: Colors.red.withValues(alpha: 0.8),
            colorText: Colors.white,
          );
          return;
        }
      }

      final tempDir = await getTemporaryDirectory();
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

      HapticFeedback.mediumImpact();

      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _isLocked = false;
        _isCancelling = false;
        _recordDurationSeconds = 0;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            _recordDurationSeconds++;
          });
        }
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
      _resetRecordingState();
    }
  }

  Future<void> _stopAndSendRecording() async {
    _recordTimer?.cancel();
    final duration = _recordDurationSeconds;
    final path = _currentAudioPath;

    _resetRecordingState();

    if (duration < 1 || path == null || !File(path).existsSync()) {
      _cleanupTempAudio(path);
      Get.snackbar(
        'Voice Note',
        'Hold the mic to record a voice note.',
        duration: const Duration(seconds: 2),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      await _audioRecorder.stop();
      // Pending bubble immediately — upload happens in controller
      await controller.sendVoiceNote(File(path), duration);
      _cleanupTempAudio(path);
    } catch (e) {
      debugPrint('Error stopping and sending recording: $e');
      _cleanupTempAudio(path);
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    final path = _currentAudioPath;
    _resetRecordingState();
    HapticFeedback.lightImpact();

    try {
      await _audioRecorder.stop();
      _cleanupTempAudio(path);
    } catch (e) {
      debugPrint('Error cancelling recording: $e');
    }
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
        _recordDurationSeconds = 0;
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.photo_library, color: colors.textPrimary),
                title: Text(
                  'Gallery',
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                ),
                onTap: () {
                  Get.back();
                  _pickAndPreviewImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt, color: colors.textPrimary),
                title: Text(
                  'Camera',
                  style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
                ),
                onTap: () {
                  Get.back();
                  _pickAndPreviewImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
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
    final isUploading = false.obs;

    Get.bottomSheet(
      isScrollControlled: true,
      Container(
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
                      onPressed: () => Get.back(),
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
                      return GestureDetector(
                        onTap: isUploading.value
                            ? null
                            : () async {
                                isUploading.value = true;
                                try {
                                  final imageUrl = await controller.uploadImage(file);
                                  if (imageUrl != null) {
                                    final caption = captionController.text.trim();
                                    if (caption.isNotEmpty) {
                                      controller.messageController.text = caption;
                                    }
                                    await controller.sendMessage(imageUrl: imageUrl);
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
                            color: Color(0xFF0084FE),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: isUploading.value
                                ? SizedBox(
                                    width: 20.r,
                                    height: 20.r,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    Icons.send,
                                    color: Colors.white,
                                    size: 20.r,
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

    return Container(
      padding: EdgeInsets.only(
        left: 12.w,
        right: 12.w,
        top: 8.h,
        bottom: MediaQuery.of(context).viewInsets.bottom > 0
            ? 8.h
            : MediaQuery.of(context).padding.bottom + 8.h,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border(
          top: BorderSide(color: colors.border, width: 0.5),
        ),
      ),
      // Locked hands-free bar replaces the composer entirely.
      // Unlocked recording keeps the SAME Stack so the long-press
      // GestureDetector on the mic never unmounts mid-gesture.
      child: _isRecording && _isLocked
          ? _buildLockedRecordingBar(colors)
          : _buildComposerStack(colors),
    );
  }

  /// Stack: left content (text/recording HUD) + lock target + finger-tracked mic.
  Widget _buildComposerStack(dynamic colors) {
    final lockProgress = (_dragY.abs() / _lockThreshold).clamp(0.0, 1.0);
    final cancelProgress = (_dragX.abs() / _cancelThreshold).clamp(0.0, 1.0);

    return SizedBox(
      height: 52.h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Left: normal input OR recording HUD (never owns the mic gesture)
          Positioned.fill(
            right: 56.w,
            child: _isRecording
                ? _buildRecordingHud(colors, cancelProgress)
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
                  // Tap still needed for the "hold mic" hint (quick tap)
                  onTap: () {
                    if (_isRecording || _pointerDown) return;
                    Get.snackbar(
                      'Voice Note',
                      'Hold the mic to record. Slide left to cancel, up to lock.',
                      duration: const Duration(seconds: 2),
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                  child: Padding(
                    // Enlarge hit target around the 48px mic
                    padding: EdgeInsets.all(6.w),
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
    if (_isRecording || _isLocked || _hasText) return;
    _pointerDown = true;
    _releaseDuringStart = false;
    _pointerDownGlobal = event.position;

    // WhatsApp starts after a short hold (~180ms), not full 500ms long-press
    _holdStartTimer?.cancel();
    _holdStartTimer = Timer(const Duration(milliseconds: 180), () {
      if (!_pointerDown || _isRecording || _hasText) return;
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
      // Still starting (async) — finish after start completes
      _releaseDuringStart = true;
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
    } else {
      _releaseDuringStart = false;
    }
  }

  /// Left side when idle: emoji, stickers, attach, text field (no mic).
  Widget _buildInputContent(dynamic colors) {
    return Row(
      children: [
        _buildEmojiButton(context, colors),
        SizedBox(width: 4.w),
        _buildStickerButton(context, colors),
        SizedBox(width: 4.w),
        _buildAttachButton(context, colors),
        SizedBox(width: 6.w),
        Expanded(child: _buildTextField(colors)),
      ],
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
            _formatDuration(_recordDurationSeconds),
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

  /// Hands-free locked recording bar (trash · timer · send).
  Widget _buildLockedRecordingBar(dynamic colors) {
    return SizedBox(
      height: 48.h,
      child: Row(
        children: [
          GestureDetector(
            onTap: _cancelRecording,
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.delete, color: Colors.red, size: 20.r),
            ),
          ),
          SizedBox(width: 10.w),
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
            _formatDuration(_recordDurationSeconds),
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 15.sp,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              'Locked — recording',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 12.sp,
              ),
            ),
          ),
          GestureDetector(
            onTap: _stopAndSendRecording,
            child: Container(
              width: 44.w,
              height: 44.w,
              decoration: const BoxDecoration(
                color: Color(0xFF0084FE),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.send, color: Colors.white, size: 20.r),
            ),
          ),
        ],
      ),
    );
  }

  /// Mic (or Send when text is present). Same key always.
  Widget _buildMicOrSendButton(dynamic colors) {
    if (_isRecording) {
      final cancelColor = _isCancelling ? Colors.red : const Color(0xFF0084FE);
      return AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 48.w,
        height: 48.w,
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
          _isCancelling ? Icons.delete_outline : Icons.mic,
          color: Colors.white,
          size: 24.r,
        ),
      );
    }

    return Obx(() {
      final isBusy = controller.isSending.value || controller.isCooldown.value;

      if (_hasText) {
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: isBusy ? 0.55 : 1.0,
          child: GestureDetector(
            key: const ValueKey('chat_action_send'),
            onTap: isBusy ? null : () => controller.sendMessage(),
            child: Container(
              width: 44.w,
              height: 44.w,
              decoration: const BoxDecoration(
                color: Color(0xFF0084FE),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isBusy
                    ? SizedBox(
                        width: 18.r,
                        height: 18.r,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(Icons.send, color: Colors.white, size: 20.r),
              ),
            ),
          ),
        );
      }

      return Container(
        width: 48.w,
        height: 48.w,
        decoration: const BoxDecoration(
          color: Color(0xFF0084FE),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.mic, color: Colors.white, size: 24.r),
      );
    });
  }

  Widget _buildEmojiButton(BuildContext context, dynamic colors) {
    return GestureDetector(
      onTap: () => _showEmojiPicker(context, colors),
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: colors.inputBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.emoji_emotions_outlined,
          color: colors.textSecondary,
          size: 18.r,
        ),
      ),
    );
  }

  Widget _buildStickerButton(BuildContext context, dynamic colors) {
    return GestureDetector(
      onTap: () => _showStickerPicker(context, colors),
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: colors.inputBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.sticky_note_2_outlined,
          color: colors.textSecondary,
          size: 18.r,
        ),
      ),
    );
  }

  Widget _buildAttachButton(BuildContext context, dynamic colors) {
    return GestureDetector(
      onTap: () => _pickImage(context),
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: colors.inputBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.attach_file,
          color: colors.textSecondary,
          size: 18.r,
        ),
      ),
    );
  }

  Widget _buildTextField(dynamic colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.inputBackground,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: TextField(
        controller: controller.messageController,
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 14.sp,
        ),
        decoration: InputDecoration(
          hintText: 'Type a message...',
          hintStyle: TextStyle(
            color: colors.textSecondary,
            fontSize: 14.sp,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14.w,
            vertical: 10.h,
          ),
        ),
        onSubmitted: (_) {
          if (!controller.isSending.value && !controller.isCooldown.value) {
            controller.sendMessage();
          }
        },
      ),
    );
  }

  static const List<String> _commonEmojis = [
    '😀', '😂', '🥰', '😍', '😎', '🤔', '😢', '😡',
    '👍', '👏', '🙏', '💪', '🔥', '❤️', '💔', '✨',
    '🎉', '🎵', '🎤', '📻', '📺', '⭐', '💯', '✅',
    '😭', '🤗', '😴', '🤯', '🥳', '😇', '🤝', '🙌',
  ];

  void _showEmojiPicker(BuildContext context, dynamic colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: 280.h,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(12.w),
                  child: Text(
                    'Emoji',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                      mainAxisSpacing: 8.h,
                      crossAxisSpacing: 8.w,
                    ),
                    itemCount: _commonEmojis.length,
                    itemBuilder: (_, i) {
                      return GestureDetector(
                        onTap: () {
                          controller.messageController.text += _commonEmojis[i];
                          Navigator.pop(ctx);
                        },
                        child: Center(
                          child: Text(
                            _commonEmojis[i],
                            style: TextStyle(fontSize: 24.sp),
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

  void _showStickerPicker(BuildContext context, dynamic colors) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: 320.h,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(12.w),
                  child: Text(
                    'Stickers',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10.h,
                      crossAxisSpacing: 10.w,
                    ),
                    itemCount: AppAssets.stickers.length,
                    itemBuilder: (_, i) {
                      final sticker = AppAssets.stickers[i];
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          controller.sendMessage(
                            stickerUrl: '/stickers/${sticker['id']}.svg',
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.inputBackground,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          padding: EdgeInsets.all(10.w),
                          child: SvgPicture.asset(
                            sticker['path']!,
                            fit: BoxFit.contain,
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
