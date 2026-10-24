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
                style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4.h),
              Text(
                'You will receive ${package.credits} credits. Enter your MTN or Airtel Uganda number.',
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
      _showMessage('Payment successful', '${package.credits} credits have been added to your account.');
    } else if (outcome.startsWith('failed:')) {
      _showMessage('Payment failed', outcome.substring('failed:'.length), isError: true);
    } else {
      _showMessage(
        'Payment pending',
        'We have not received confirmation yet. If you approved the payment, your credits will appear shortly.',
      );
    }
  }

  void _showMessage(String title, String message, {bool isError = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: isError ? AppColors.error : AppColors.success,
      colorText: Colors.white,
      margin: EdgeInsets.all(12.w),
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Buy Credits',
          style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchPackages,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            children: [
              _buildBanner(context),
              SizedBox(height: 24.h),
              Text(
                'Select Package',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 24.h),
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
        child: const CircularProgressIndicator(),
      );
    }
    if (_error != null) {
      return Column(
        children: [
          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
          SizedBox(height: 12.h),
          TextButton(onPressed: _fetchPackages, child: const Text('Retry')),
        ],
      );
    }
    if (_packages.isEmpty) {
      return Text('No packages available right now.', style: TextStyle(color: colors.textSecondary, fontSize: 14.sp));
    }
    return _buildPackageGrid(context);
  }

  Widget _buildBanner(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        children: [
          Text(
            'STUDIO PASS',
            style: TextStyle(
              color: colors.textOnPrimary,
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Pay with MTN or Airtel Mobile Money',
            style: TextStyle(
              color: colors.textOnPrimary.withValues(alpha: 0.9),
              fontSize: 14.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageGrid(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 12.h,
        childAspectRatio: 0.85,
      ),
      itemCount: _packages.length,
      itemBuilder: (context, index) => _buildPackageCard(context, _packages[index]),
    );
  }

  Widget _buildPackageCard(BuildContext context, _Package package) {
    final colors = AppColorScheme.of(context);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            package.priceLabel,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            package.label,
            style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
          ),
          SizedBox(height: 16.h),
          Text(
            '${package.credits} Credits',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isPaying ? null : () => _onBuy(package),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                ),
              ),
              child: Text(
                'PAY NOW',
                style: TextStyle(
                  color: colors.textOnPrimary,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                ),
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
