import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/theme/app_colors.dart';

class QrScannerModal extends StatefulWidget {
  const QrScannerModal({super.key});

  static void show(BuildContext context) {
    Get.to(
      () => const QrScannerModal(),
      transition: Transition.downToUp,
      fullscreenDialog: true,
    );
  }

  @override
  State<QrScannerModal> createState() => _QrScannerModalState();
}

class _QrScannerModalState extends State<QrScannerModal>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerController;
  late final AnimationController _animController;
  late final Animation<double> _laserAnimation;
  bool _isTorchOn = false;
  bool _hasPermission = true;
  bool _isPermissionChecked = false;
  bool _hasScanned = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _laserAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _checkAndRequestPermission();
  }

  Future<void> _checkAndRequestPermission() async {
    final status = await Permission.camera.request();
    if (mounted) {
      setState(() {
        _hasPermission = status.isGranted;
        _isPermissionChecked = true;
      });
    }
  }

  Future<void> _requestPermissionAgain() async {
    final status = await Permission.camera.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    } else {
      if (mounted) {
        setState(() {
          _hasPermission = status.isGranted;
        });
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _onCodeDetected(String code) {
    if (_hasScanned) return;
    _hasScanned = true;

    Get.snackbar(
      'QR Code Scanned',
      code,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.black87,
      colorText: Colors.white,
      margin: EdgeInsets.all(16.w),
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        final result = await _scannerController.analyzeImage(picked.path);
        if (result != null && result.barcodes.isNotEmpty) {
          final raw = result.barcodes.first.rawValue;
          if (raw != null && raw.isNotEmpty) {
            _onCodeDetected(raw);
            return;
          }
        }
        Get.snackbar(
          'Scan Result',
          'No QR code detected in the selected image.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          margin: EdgeInsets.all(16.w),
          duration: const Duration(seconds: 2),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final boxSize = 250.w;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Live Camera Stream or Permission Fallback
          Positioned.fill(
            child: _hasPermission
                ? MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      final barcodes = capture.barcodes;
                      for (final barcode in barcodes) {
                        if (barcode.rawValue != null &&
                            barcode.rawValue!.isNotEmpty) {
                          _onCodeDetected(barcode.rawValue!);
                          break;
                        }
                      }
                    },
                    errorBuilder: (context, error, child) {
                      return Center(
                        child: Text(
                          'Camera error: ${error.errorCode}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      );
                    },
                  )
                : _isPermissionChecked
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 28.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.camera_alt_outlined,
                                  color: Colors.white54, size: 52.sp),
                              SizedBox(height: 16.h),
                              Text(
                                'Camera Access Required',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                'StudioPass requires camera permission to scan station QR codes and connect instantly.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13.5.sp,
                                ),
                              ),
                              SizedBox(height: 24.h),
                              ElevatedButton(
                                onPressed: _requestPermissionAgain,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.w,
                                    vertical: 12.h,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                ),
                                child: const Text('Grant Camera Permission'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
          ),

          // Semi-transparent cutout backdrop around the viewfinder
          if (_hasPermission) ...[
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.55),
                BlendMode.srcOut,
              ),
              child: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.transparent,
                      backgroundBlendMode: BlendMode.dstOut,
                    ),
                  ),
                  Center(
                    child: Container(
                      width: boxSize,
                      height: boxSize,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Viewfinder Cutout & Overlay Controls
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close, color: Colors.white, size: 20.sp),
                        ),
                        onPressed: () => Get.back(),
                      ),
                      Text(
                        'Scan QR Code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: _isTorchOn
                                ? AppColors.primary
                                : Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isTorchOn ? Icons.flash_on : Icons.flash_off,
                            color: Colors.white,
                            size: 20.sp,
                          ),
                        ),
                        onPressed: () async {
                          try {
                            await _scannerController.toggleTorch();
                            setState(() {
                              _isTorchOn = !_isTorchOn;
                            });
                          } catch (_) {}
                        },
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Center Scanner Viewfinder Frame
                if (_hasPermission) ...[
                  Center(
                    child: SizedBox(
                      width: boxSize,
                      height: boxSize,
                      child: Stack(
                        children: [
                          // Border Frame Corners
                          CustomPaint(
                            size: Size(boxSize, boxSize),
                            painter: _ScannerFramePainter(
                              color: AppColors.primary,
                              cornerLength: 32.w,
                              strokeWidth: 4.w,
                              borderRadius: 16.r,
                            ),
                          ),

                          // Animated Laser Line
                          AnimatedBuilder(
                            animation: _laserAnimation,
                            builder: (context, child) {
                              return Positioned(
                                top: _laserAnimation.value * (boxSize - 16.h) + 8.h,
                                left: 12.w,
                                right: 12.w,
                                child: Container(
                                  height: 2.5.h,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.primary.withValues(alpha: 0.0),
                                        AppColors.primary,
                                        AppColors.primary.withValues(alpha: 0.0),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(alpha: 0.8),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 24.h),

                  // Helper Text
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40.w),
                    child: Text(
                      'Align station QR code within the frame to connect instantly',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                const Spacer(),

                // Bottom Gallery Picker Button
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
                  child: GestureDetector(
                    onTap: _pickFromGallery,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.photo_library_outlined,
                              color: Colors.white, size: 20.sp),
                          SizedBox(width: 10.w),
                          Text(
                            'Scan from Gallery',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  final Color color;
  final double cornerLength;
  final double strokeWidth;
  final double borderRadius;

  _ScannerFramePainter({
    required this.color,
    required this.cornerLength,
    required this.strokeWidth,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    // Top-Left
    canvas.drawLine(Offset(borderRadius, 0), Offset(cornerLength, 0), paint);
    canvas.drawLine(Offset(0, borderRadius), Offset(0, cornerLength), paint);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, borderRadius * 2, borderRadius * 2),
      3.14159,
      1.5708,
      false,
      paint,
    );

    // Top-Right
    canvas.drawLine(Offset(w - cornerLength, 0), Offset(w - borderRadius, 0), paint);
    canvas.drawLine(Offset(w, borderRadius), Offset(w, cornerLength), paint);
    canvas.drawArc(
      Rect.fromLTWH(w - borderRadius * 2, 0, borderRadius * 2, borderRadius * 2),
      -1.5708,
      1.5708,
      false,
      paint,
    );

    // Bottom-Left
    canvas.drawLine(Offset(0, h - cornerLength), Offset(0, h - borderRadius), paint);
    canvas.drawLine(Offset(borderRadius, h), Offset(cornerLength, h), paint);
    canvas.drawArc(
      Rect.fromLTWH(0, h - borderRadius * 2, borderRadius * 2, borderRadius * 2),
      1.5708,
      1.5708,
      false,
      paint,
    );

    // Bottom-Right
    canvas.drawLine(Offset(w, h - cornerLength), Offset(w, h - borderRadius), paint);
    canvas.drawLine(Offset(w - cornerLength, h), Offset(w - borderRadius, h), paint);
    canvas.drawArc(
      Rect.fromLTWH(
          w - borderRadius * 2, h - borderRadius * 2, borderRadius * 2, borderRadius * 2),
      0,
      1.5708,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
