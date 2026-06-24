import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';

class PaymentHistoryScreen extends StatelessWidget {
  const PaymentHistoryScreen({super.key});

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
          'Payment History',
          style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        itemCount: _mockPayments.length,
        itemBuilder: (context, index) {
          final payment = _mockPayments[index];
          return _buildPaymentCard(context, payment);
        },
      ),
    );
  }

  Widget _buildPaymentCard(BuildContext context, _PaymentItem payment) {
    final colors = AppColorScheme.of(context);
    final isCancelled = payment.isCancelled;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          // Status Icon
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: isCancelled
                  ? Colors.redAccent.withOpacity(0.2)
                  : AppColors.success.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCancelled ? Icons.close : Icons.arrow_upward,
              color: isCancelled ? Colors.redAccent : AppColors.success,
              size: 20.w,
            ),
          ),
          SizedBox(width: 12.w),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'To ${payment.station}  ${payment.time}',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13.sp,
                  ),
                ),
              ],
            ),
          ),
          // Amount
          Text(
            payment.amount,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static final List<_PaymentItem> _mockPayments = [
    _PaymentItem(title: 'Monthly subscription', station: 'Radio simba', time: '11:25 AM', amount: '100\$', isCancelled: false),
    _PaymentItem(title: 'Cancelled subscription', station: 'CBS', time: '11:25 AM', amount: '--', isCancelled: true),
    _PaymentItem(title: 'Monthly subscription', station: 'Radio simba', time: '11:25 AM', amount: '100\$', isCancelled: false),
    _PaymentItem(title: 'Monthly subscription', station: 'CBS', time: '11:25 AM', amount: '100\$', isCancelled: false),
    _PaymentItem(title: 'Monthly subscription', station: 'KBS', time: '11:25 AM', amount: '100\$', isCancelled: false),
    _PaymentItem(title: 'Cancelled subscription', station: 'Brymo', time: '11:25 AM', amount: '--', isCancelled: true),
    _PaymentItem(title: 'Monthly subscription', station: 'Radio simba', time: '11:25 AM', amount: '100\$', isCancelled: false),
    _PaymentItem(title: 'Monthly subscription', station: 'Radio simba', time: '11:25 AM', amount: '100\$', isCancelled: false),
  ];
}

class _PaymentItem {
  final String title;
  final String station;
  final String time;
  final String amount;
  final bool isCancelled;

  const _PaymentItem({
    required this.title,
    required this.station,
    required this.time,
    required this.amount,
    required this.isCancelled,
  });
}
