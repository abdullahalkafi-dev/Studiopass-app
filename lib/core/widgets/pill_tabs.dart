import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import 'va_background.dart';

/// VA1: the client's pill tab strip (Home categories, Chats / Calls / Notifications filters).
/// A frosted strip; the selected tab is a solid primary pill with dark text.
class PillTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Optional small count after a label (e.g. unread), hidden when 0
  final List<int>? counts;

  /// true: tabs share the width equally; false: tabs size to their text (scrolls if needed)
  final bool expand;

  const PillTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.counts,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final items = <Widget>[
      for (var i = 0; i < labels.length; i++)
        _tab(context, colors, i),
    ];
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: vaGlass(context, radius: 26.r),
      child: expand
          ? Row(children: [for (final w in items) Expanded(child: w)])
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: items),
            ),
    );
  }

  Widget _tab(BuildContext context, AppColorScheme colors, int i) {
    final isSel = i == selected;
    final count = counts != null && i < counts!.length ? counts![i] : 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 38.h,
        padding: EdgeInsets.symmetric(horizontal: expand ? 4.w : 16.w),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSel ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(22.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSel ? colors.textOnPrimary : colors.textSecondary,
                  fontSize: 14.sp,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (count > 0) ...[
              SizedBox(width: 5.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: isSel ? colors.textOnPrimary.withValues(alpha: 0.12) : colors.chip,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: TextStyle(
                    color: isSel ? colors.textOnPrimary : colors.chipText,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
