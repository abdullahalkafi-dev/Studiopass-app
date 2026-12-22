import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/statement/controllers/statement_controller.dart';
import 'package:studiopass/features/statement/screens/statement_detail_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/profile/widgets/va_rows.dart';

/// VA1: Statements in the client style: inner header, glass KPI tiles, glass rows.
class StatementListScreen extends StatelessWidget {
  const StatementListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(StatementController());
    final colors = AppColorScheme.of(context);

    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'Statements'),
      body: Column(
        children: [
          // KPI tiles
          Obx(() => Padding(
                padding: EdgeInsets.fromLTRB(19.w, 6.h, 19.w, 0),
                child: Row(
                  children: [
                    _buildKpi(context, 'Interactions', controller.totalInteractions.value, LucideIcons.activity),
                    SizedBox(width: 8.w),
                    _buildKpi(context, 'Messages', controller.totalMessages.value, LucideIcons.messageCircle),
                    SizedBox(width: 8.w),
                    _buildKpi(context, 'Calls', controller.totalCalls.value, LucideIcons.phone),
                  ],
                ),
              )),
          SizedBox(height: 10.h),

          // Statement list
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.statements.isEmpty) {
                return AppSkeletons.rows();
              }

              if (controller.statements.isEmpty) {
                return const Center(
                  child: VaEmptyState(
                    icon: LucideIcons.receipt,
                    title: 'No statements yet',
                    message: 'Messages and calls that used your credits will show here.',
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshStatements(),
                color: AppColors.primary,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(19.w, 0, 19.w, 24.h),
                  itemCount: controller.statements.length,
                  separatorBuilder: (_, _) => SizedBox(height: 8.h),
                  itemBuilder: (context, index) {
                    final s = controller.statements[index];
                    final isMessage = s.type == "Message";
                    return VaRowCard(
                      onTap: () => Get.to(() => StatementDetailScreen(statementId: s.id)),
                      leading: VaRowIcon(isMessage ? LucideIcons.messageCircle : LucideIcons.phone),
                      title: s.mediaStation,
                      subtitle: s.showName ?? s.type,
                      trailing: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${s.currencySymbol}${s.amount.toStringAsFixed(2)}',
                            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600, color: colors.accentText),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            _formatDateTime(s.createdAt),
                            style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildKpi(BuildContext context, String label, int value, IconData icon) {
    final colors = AppColorScheme.of(context);
    return Expanded(
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 11.h, 12.w, 11.h),
        decoration: vaGlass(context, radius: 18.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VaRowIcon(icon, size: 30),
            SizedBox(height: 8.h),
            Text(
              value.toString(),
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 22.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
                color: colors.textPrimary,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
            ),
          ],
        ),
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
