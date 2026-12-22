import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'va_background.dart';

/// VA1: the client's pill tab strip (Home categories, Chats / Calls / Notifications filters).
/// A frosted strip; the selected tab is a solid #00B8F6 pill with dark text (client top11 values).
///
/// The pill is one shape that slides between tabs (it stretches a little mid-way) and the label
/// colours cross-fade. Pass the [pageController] of the PageView below the tabs and the pill follows
/// the swipe with the finger; without one it animates to the newly selected tab.
class PillTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Optional small count after a label (e.g. unread), hidden when 0
  final List<int>? counts;

  /// true: tabs share the width equally; false: tabs size to their text (scrolls if needed)
  final bool expand;

  /// Optional: the PageView controller under these tabs, so the pill tracks swipes live
  final PageController? pageController;

  const PillTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.counts,
    this.expand = true,
    this.pageController,
  });

  static const _slide = Duration(milliseconds: 340);

  @override
  Widget build(BuildContext context) {
    if (!expand) return _scrollingStrip(context);

    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: vaGlass(context, radius: 24.r),
      child: SizedBox(
        height: 39.h,
        child: LayoutBuilder(
          builder: (context, box) {
            final tabW = box.maxWidth / labels.length;
            Widget at(double pos) => _strip(context, tabW, pos);

            final pc = pageController;
            if (pc != null) {
              return AnimatedBuilder(
                animation: pc,
                builder: (context, _) {
                  final ready = pc.hasClients && pc.positions.length == 1 && pc.position.haveDimensions;
                  final pos = ready ? (pc.page ?? selected.toDouble()) : selected.toDouble();
                  return at(pos.clamp(0.0, labels.length - 1.0));
                },
              );
            }
            return TweenAnimationBuilder<double>(
              tween: Tween(end: selected.toDouble()),
              duration: _slide,
              curve: Curves.easeOutCubic,
              builder: (context, pos, _) => at(pos),
            );
          },
        ),
      ),
    );
  }

  /// The sliding pill under a row of labels, for a (fractional) tab position.
  Widget _strip(BuildContext context, double tabW, double pos) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selBg = dark ? const Color(0xFF20C3FC) : const Color(0xFF00B8F6);
    final idle = dark ? const Color(0xFFC2CCD2) : const Color(0xFF455467);
    const selText = Color(0xFF011628);

    // Stretch up to ~14% at the half-way point, like a drop of liquid moving between tabs
    final frac = pos - pos.floorToDouble();
    final stretch = math.sin(frac * math.pi) * tabW * 0.14;
    final left = pos * tabW - stretch / 2;

    return Stack(
      children: [
        Positioned(
          left: left,
          top: 0,
          bottom: 0,
          width: tabW + stretch,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selBg,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: dark
                  ? null
                  : const [BoxShadow(color: Color(0x3400A1E3), blurRadius: 11, offset: Offset(0, 3))],
            ),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        _label(i),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color.lerp(idle, selText, (1 - (i - pos).abs()).clamp(0.0, 1.0)),
                          fontSize: 13.sp,
                          letterSpacing: -0.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  String _label(int i) {
    final count = counts != null && i < counts!.length ? counts![i] : 0;
    // Client: counts are plain text after the label ("Unread 3")
    return count > 0 ? '${labels[i]} ${count > 99 ? '99+' : count}' : labels[i];
  }

  /// Text-sized tabs that scroll sideways (used when there are many labels).
  Widget _scrollingStrip(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selBg = dark ? const Color(0xFF20C3FC) : const Color(0xFF00B8F6);
    final idle = dark ? const Color(0xFFC2CCD2) : const Color(0xFF455467);
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: vaGlass(context, radius: 24.r),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  height: 39.h,
                  padding: EdgeInsets.symmetric(horizontal: 15.w),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? selBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: TextStyle(
                      color: i == selected ? const Color(0xFF011628) : idle,
                      fontSize: 13.sp,
                      letterSpacing: -0.35,
                      fontWeight: FontWeight.w500,
                    ),
                    child: Text(_label(i), maxLines: 1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

