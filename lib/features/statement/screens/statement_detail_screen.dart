import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/statement/controllers/statement_controller.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/profile/screens/studio_credits_screen.dart';
import 'package:studiopass/features/profile/widgets/va_rows.dart';

class StatementDetailScreen extends StatelessWidget {
  final String statementId;
  const StatementDetailScreen({super.key, required this.statementId});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StatementController>();
    controller.fetchStatementById(statementId);

    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'Statement details'),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final s = controller.selectedStatement.value;
        if (s == null) {
          return const Center(
            child: VaEmptyState(icon: LucideIcons.receipt, title: 'Statement not found'),
          );
        }

        final rows = <(String, String)>[
          ('Ticket', s.ticket),
          ('MSISDN', s.maskedMsisdn),
          ('Station', s.mediaStation),
          ('Station Ref', s.stationRef),
          if (s.showName != null) ('Show', s.showName!),
          ('Type', s.type),
          ('Credits Used', '${s.creditsUsed}'),
          ('Currency', s.currency),
          ('Date', _formatDateTime(s.createdAt)),
        ];

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(19.w, 10.h, 19.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // VA1: header card in the client's balance-card style
              Container(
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
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.type} · ${s.mediaStation}',
                              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: Colors.white),
                            ),
                            SizedBox(height: 5.h),
                            Text(
                              '${s.currencySymbol}${s.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                fontSize: 40.sp,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1.2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 10.h),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                              decoration: BoxDecoration(
                                color: const Color(0x20FFFFFF),
                                borderRadius: BorderRadius.circular(24.r),
                                border: Border.all(color: const Color(0x40FFFFFF)),
                              ),
                              child: Text(
                                s.status,
                                style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w500, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // Details in one glass card
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                decoration: vaGlass(context, radius: 20.r),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      _buildDetail(context, rows[i].$1, rows[i].$2, last: i == rows.length - 1),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildDetail(BuildContext context, String label, String value, {bool last = false}) {
    final colors = AppColorScheme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 14.sp, color: colors.textSecondary)),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${local.day}/${local.month}/${local.year} $h12:$minute $ampm';
  }
}
