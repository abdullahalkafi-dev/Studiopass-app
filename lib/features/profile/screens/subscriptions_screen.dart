import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../widgets/va_rows.dart';
import 'studio_credits_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  static const _pollInterval = Duration(seconds: 3);
  static const _maxPolls = 40; // ~2 minutes

  List<_Package> _packages = [];
  bool _isLoading = true;
  String? _error;
  bool _isPaying = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _fetchPackages();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchPackages() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ApiService.get(ApiEndpoints.paymentPackages);
      final result = ApiService.handleResponse(response);
      final data = (result['data'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _packages = data.map((e) => _Package.fromJson(Map<String, dynamic>.from(e))).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.friendlyError(e);
        _isLoading = false;
      });
    }
  }

  String _defaultPhone() {
    if (!Get.isRegistered<ProfileController>()) return '';
    final user = Get.find<ProfileController>().userProfile.value;
    final phone = (user?.phone ?? '').trim();
    final code = (user?.phoneCountryCode ?? '').trim();
    if (phone.isEmpty) return '';
    if (code.isNotEmpty && !phone.startsWith('+') && !phone.startsWith('0') && !phone.startsWith('256')) {
      return '$code$phone';
    }
    return phone;
  }

  Future<void> _onBuy(_Package package) async {
    if (_isPaying) return;
    final phone = await _askPhoneNumber(package);
    if (phone == null || phone.isEmpty) return;

    setState(() => _isPaying = true);
    try {
      final response = await ApiService.post(ApiEndpoints.paymentInitiate, {
        'packageId': package.id,
        'phoneNumber': phone,
      });
      final result = ApiService.handleResponse(response);
      final transactionId = result['data']?['transactionId']?.toString();
      if (transactionId == null) throw Exception('Payment could not be started. Please try again.');
      if (!mounted) return;
      await _waitForPayment(transactionId, result['message']?.toString(), package);
    } catch (e) {
      _showMessage('Payment failed', ApiService.friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<String?> _askPhoneNumber(_Package package) {
    final colors = AppColorScheme.of(context);
    final controller = TextEditingController(text: _defaultPhone());
    final formKey = GlobalKey<FormState>();

    return Get.bottomSheet<String>(
      Container(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 20.h + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pay ${package.priceLabel}',
                style: TextStyle(fontFamily: AppFonts.display, color: colors.textPrimary, fontSize: 20.sp, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4.h),
              Text(
                'You will receive ${package.credits} Studio Credits. Enter your MTN or Airtel Uganda number.',
                style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
              ),
              SizedBox(height: 16.h),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                style: TextStyle(color: colors.textPrimary),
                decoration: InputDecoration(
                  hintText: '07XX XXX XXX',
                  filled: true,
                  fillColor: colors.inputBackground,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  return digits.length < 9 ? 'Enter a valid phone number' : null;
                },
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Get.back(result: controller.text.trim());
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                  ),
                  child: Text(
                    'Continue',
                    style: TextStyle(color: colors.textOnPrimary, fontSize: 15.sp, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  /// Shows a waiting dialog and polls the payment status until it is final,
  /// the user cancels, or ~2 minutes pass.
  Future<void> _waitForPayment(String transactionId, String? initMessage, _Package package) async {
    final completer = Completer<String>();
    var polls = 0;

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (timer) async {
      polls++;
      try {
        final response = await ApiService.get(ApiEndpoints.paymentStatus(transactionId));
        final result = ApiService.handleResponse(response);
        final status = result['data']?['status']?.toString();
        if (status == 'completed' || status == 'failed') {
          timer.cancel();
          if (!completer.isCompleted) {
            completer.complete(status == 'failed'
                ? 'failed:${result['data']?['failureReason'] ?? 'Payment was not completed.'}'
                : 'completed');
          }
          return;
        }
      } catch (_) {
        // Network blip: keep polling
      }
      if (polls >= _maxPolls) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete('timeout');
      }
    });

    Get.dialog(
      PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Confirm on your phone'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              SizedBox(height: 16.h),
              Text(
                initMessage ?? 'Please check your phone and enter your Mobile Money PIN to complete the payment.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _pollTimer?.cancel();
                if (!completer.isCompleted) completer.complete('cancelled');
              },
              child: const Text('Close'),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );

    final outcome = await completer.future;
    if (Get.isDialogOpen ?? false) Get.back();

    if (outcome == 'completed') {
      if (Get.isRegistered<ChatController>()) {
        await Get.find<ChatController>().fetchCreditBalance();
      }
      _showMessage('Payment successful', '${package.credits} Studio Credits have been added to your account.');
    } else if (outcome.startsWith('failed:')) {
      _showMessage('Payment failed', outcome.substring('failed:'.length), isError: true);
    } else {
      _showMessage(
        'Payment pending',
        'We have not received confirmation yet. If you approved the payment, your Studio Credits will appear shortly.',
      );
    }
  }

  void _showMessage(String title, String message, {bool isError = false}) {
    // Calm card with an icon instead of a solid red / green block
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? const Color(0xFF3B1F24) : const Color(0xFF173A2B),
      colorText: Colors.white,
      icon: Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
          color: isError ? const Color(0xFFFF8A80) : const Color(0xFF7BE0A8)),
      borderRadius: 16.r,
      margin: EdgeInsets.all(12.w),
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {

    // VA1: client inner header, balance-card banner, left section title, packs15-style cards
    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'Buy Studio Credits'),
      body: RefreshIndicator(
        onRefresh: _fetchPackages,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(19.w, 10.h, 19.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildBanner(context),
              SizedBox(height: 22.h),
              const VaSectionTitle('Choose a pack', marker: false),
              SizedBox(height: 12.h),
              _buildBody(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = AppColorScheme.of(context);

    if (_isLoading) {
      return Padding(
        padding: EdgeInsets.only(top: 40.h),
        child: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (_error != null) {
      return Padding(
        padding: EdgeInsets.only(top: 24.h),
        child: VaEmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load packs',
          message: _error,
          action: VaTextPill('Retry', onTap: _fetchPackages),
        ),
      );
    }
    if (_packages.isEmpty) {
      return Text('No packages available right now.', style: TextStyle(color: colors.textSecondary, fontSize: 14.sp));
    }
    return _buildPackageGrid(context);
  }

  /// VA1: same card as the Studio Credits balance (client bal15)
  Widget _buildBanner(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: const [BoxShadow(color: Color(0x2617377A), blurRadius: 20, offset: Offset(0, 9))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: CustomPaint(
          painter: VaBalancePainter(unit: 1.w),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 19.w, vertical: 17.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Studio Credits',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    color: Colors.white,
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.8,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Pay with MTN or Airtel Mobile Money',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14.sp),
                ),
                if (Get.isRegistered<ChatController>()) ...[
                  SizedBox(height: 12.h),
                  Obx(() => Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: const Color(0x20FFFFFF),
                          borderRadius: BorderRadius.circular(24.r),
                          border: Border.all(color: const Color(0x40FFFFFF)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.wallet, color: Colors.white, size: 15.r),
                            SizedBox(width: 6.w),
                            Text(
                              'Your balance: ${Get.find<ChatController>().remainingMessages.value} Studio Credits',
                              style: TextStyle(color: Colors.white, fontSize: 12.5.sp, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Price of one credit in a package. "Best value" and "Save %" are worked out from the real packages,
  /// so they are always true: the cheapest credit wins, savings are against the smallest pack.
  double _perCredit(_Package p) => p.credits <= 0 ? double.infinity : p.amountUgx / p.credits;

  Widget _buildPackageGrid(BuildContext context) {
    final valid = _packages.where((p) => p.credits > 0).toList();
    final rates = valid.map(_perCredit).toList()..sort();
    final bestRate = rates.isEmpty ? null : rates.first;
    final baseRate = valid.isEmpty ? null : _perCredit(valid.reduce((a, b) => a.amountUgx <= b.amountUgx ? a : b));
    final hasDifference = bestRate != null && baseRate != null && bestRate < baseRate * 0.99;

    return LayoutBuilder(builder: (context, c) {
      final gap = 8.w;
      final half = (c.maxWidth - gap) / 2;
      final oddLast = _packages.length.isOdd;
      return Wrap(
        spacing: gap,
        runSpacing: 8.h,
        children: [
          for (var i = 0; i < _packages.length; i++)
            SizedBox(
              width: (oddLast && i == _packages.length - 1) ? c.maxWidth : half,
              child: _buildPackageCard(
                context,
                _packages[i],
                isBest: hasDifference && (_perCredit(_packages[i]) - bestRate).abs() < 0.0001,
                savePercent: hasDifference && baseRate > 0
                    ? (((baseRate - _perCredit(_packages[i])) / baseRate) * 100).round()
                    : 0,
              ),
            ),
        ],
      );
    });
  }

  Widget _buildPackageCard(BuildContext context, _Package package, {required bool isBest, required int savePercent}) {
    final colors = AppColorScheme.of(context);
    final perCredit = _perCredit(package);

    // VA1: client packs15 card; the best pack gets the sel15 look (2 px #00AEEF edge, wash-to-pink tint)
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.fromLTRB(15.w, 13.h, 15.w, 15.h),
      decoration: BoxDecoration(
        color: isBest ? null : (dark ? const Color(0xFF171C20) : Colors.white.withValues(alpha: 0.72)),
        gradient: isBest
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [dark ? const Color(0xFF183744) : const Color(0xFFDEF3FF), const Color(0x1FFF5684)],
              )
            : null,
        borderRadius: BorderRadius.circular(17.r),
        border: Border.all(
          color: isBest ? const Color(0xFF00AEEF) : (dark ? const Color(0xFF2A3136) : colors.border),
          width: isBest ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag row: always the same height so the cards line up
          SizedBox(
            height: 22.h,
            child: Row(
              children: [
                if (isBest)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      'Best value',
                      style: TextStyle(color: colors.textOnPrimary, fontSize: 11.sp, fontWeight: FontWeight.w600),
                    ),
                  )
                else if (savePercent >= 5)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: colors.chip,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      'Save $savePercent%',
                      style: TextStyle(color: colors.chipText, fontSize: 11.sp, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (isBest && savePercent >= 5) ...[
                  SizedBox(width: 6.w),
                  Text('Save $savePercent%',
                      style: TextStyle(color: colors.chipText, fontSize: 11.sp, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${package.credits}',
                style: TextStyle(fontFamily: AppFonts.display, color: colors.textPrimary, fontSize: 32.sp, fontWeight: FontWeight.w600, letterSpacing: -1, height: 1),
              ),
              SizedBox(width: 6.w),
              Text('Studio Credits', style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
            ],
          ),
          if (package.label.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(package.label, style: TextStyle(color: colors.textSecondary, fontSize: 13.sp)),
          ],
          SizedBox(height: 14.h),
          Text(
            package.priceLabel,
            style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w600),
          ),
          if (perCredit.isFinite)
            Text(
              'UGX ${perCredit.round()} per Studio Credit',
              style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
            ),
          SizedBox(height: 14.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isPaying ? null : () => _onBuy(package),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: const StadiumBorder(),
              ),
              child: Text(
                'Buy',
                style: TextStyle(color: colors.textOnPrimary, fontSize: 15.sp, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Package {
  final String id;
  final int amountUgx;
  final int credits;
  final String label;

  const _Package({required this.id, required this.amountUgx, required this.credits, required this.label});

  factory _Package.fromJson(Map<String, dynamic> json) => _Package(
        id: json['id']?.toString() ?? '',
        amountUgx: (json['amountUgx'] as num?)?.toInt() ?? 0,
        credits: (json['credits'] as num?)?.toInt() ?? 0,
        label: json['label']?.toString() ?? '',
      );

  String get priceLabel {
    final s = amountUgx.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '$s UGX';
  }
}
