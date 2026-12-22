import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import 'va_background.dart';

/// VA1: the client's pill tab strip (Home categories, Chats / Calls / Notifications filters).
/// A frosted strip; the selected tab is a solid #00B8F6 pill with dark text (client top11 values).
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
      decoration: vaGlass(context, radius: 24.r),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final count = counts != null && i < counts!.length ? counts![i] : 0;
    // Client: counts are plain text after the label ("Unread 3")
    final label = count > 0 ? '${labels[i]} ${count > 99 ? '99+' : count}' : labels[i];
    final selBg = dark ? const Color(0xFF20C3FC) : const Color(0xFF00B8F6);
    final idle = dark ? const Color(0xFFC2CCD2) : const Color(0xFF455467);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 39.h,
        padding: EdgeInsets.symmetric(horizontal: expand ? 4.w : 15.w),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSel ? selBg : Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: isSel && !dark
              ? const [BoxShadow(color: Color(0x3400A1E3), blurRadius: 11, offset: Offset(0, 3))]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isSel ? const Color(0xFF011628) : idle,
            fontSize: 13.sp,
            letterSpacing: -0.35,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
