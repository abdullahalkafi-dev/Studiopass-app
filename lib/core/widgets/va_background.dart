import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';

/// VA1: the client's page background (final values from his stylesheet).
/// Light: #F2F8FD with a strong sky-blue glow at the top right, a pink glow at the bottom left
/// and a peach glow on the right edge. Dark: flat #090C0E (the client removes all glows in dark).
class VaBackground extends StatelessWidget {
  final Widget child;

  const VaBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Already on a VA page background (e.g. a tab inside MainScreen): don't paint a second one,
    // which would restart the glows below the status bar.
    if (context.getInheritedWidgetOfExactType<_VaPainted>() != null) return child;
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final marked = _VaPainted(child: child);
    if (dark) return ColoredBox(color: colors.background, child: marked);
    return CustomPaint(
      painter: const _VaGlowPainter(),
      child: marked,
    );
  }
}

class _VaPainted extends InheritedWidget {
  const _VaPainted({required super.child});

  @override
  bool updateShouldNotify(_VaPainted oldWidget) => false;
}

/// Paints the three glows as ellipses sized from the page, like the CSS
/// `radial-gradient(ellipse W% H% at X Y, color, transparent stop)`.
class _VaGlowPainter extends CustomPainter {
  const _VaGlowPainter();

  static const _base = Color(0xFFF2F8FD);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _base);
    // ellipse 100% 50% at 100% 0, #AEEAFF @ 73%, fades out by 86%
    _glow(canvas, size, cx: 1.0, cy: 0.0, rx: 1.0, ry: 0.5, color: const Color(0xBBAEEAFF), stop: 0.86);
    // ellipse 90% 45% at 0 91%, #FFBDD6 @ 36%, fades out by 85%
    _glow(canvas, size, cx: 0.0, cy: 0.91, rx: 0.9, ry: 0.45, color: const Color(0x5CFFBDD6), stop: 0.85);
    // ellipse 80% 45% at 107% 80%, #FFC18D @ 28%
    _glow(canvas, size, cx: 1.07, cy: 0.80, rx: 0.8, ry: 0.45, color: const Color(0x48FFC18D), stop: 1.0);
  }

  void _glow(Canvas canvas, Size size,
      {required double cx, required double cy, required double rx, required double ry, required Color color, required double stop}) {
    final center = Offset(size.width * cx, size.height * cy);
    final radiusX = size.width * rx;
    final radiusY = size.height * ry;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, radiusY / radiusX);
    final rect = Rect.fromCircle(center: Offset.zero, radius: radiusX);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: [0, stop],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VaGlowPainter oldDelegate) => false;
}

/// VA1: a Scaffold that sits on the client page background, so the header area shows the
/// gradient too (no white band under the status bar). Use for every restyled screen.
class VaScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;

  const VaScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
  });

  @override
  Widget build(BuildContext context) {
    return VaBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      ),
    );
  }
}

/// VA1: the client's frosted "glass pane" (rows, cards, tab strip, search field, round buttons).
/// Light: white fading from 87% to 53% with a light-blue tint at the end, a crisp white 1 px edge
/// and a very soft navy shadow, so the page glow shows through. Dark: #171C20 with a #2A3136 edge.
/// No real blur: the page behind is a smooth gradient, so blur would cost frames and add nothing.
BoxDecoration vaGlass(BuildContext context, {double radius = 20, bool circle = false, bool shadow = true}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final shape = circle ? BoxShape.circle : BoxShape.rectangle;
  final borderRadius = circle ? null : BorderRadius.circular(radius);
  if (dark) {
    return BoxDecoration(
      color: const Color(0xFF171C20),
      shape: shape,
      borderRadius: borderRadius,
      border: Border.all(color: const Color(0xFF2A3136)),
    );
  }
  return BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment(-1, -0.6),
      end: Alignment(1, 0.6),
      colors: [Color(0xDEFFFFFF), Color(0x88FFFFFF), Color(0x91E3F5FF)],
      stops: [0, 0.7, 1],
    ),
    shape: shape,
    borderRadius: borderRadius,
    border: Border.all(color: Colors.white),
    boxShadow: shadow ? const [BoxShadow(color: Color(0x0C13355C), blurRadius: 18, offset: Offset(0, 5))] : null,
  );
}

/// VA1: soft icon tile used inside rows (client `.round` on rows: wash background, accent icon).
BoxDecoration vaIconTile(BuildContext context, {double radius = 999}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? const Color(0xFF183744) : const Color(0xFFDEF3FF),
    borderRadius: BorderRadius.circular(radius),
  );
}

/// VA1: section title marker (gradient bar before "Latest", "Recent activity", ...)
class VaSectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  final bool marker;

  const VaSectionTitle(this.text, {super.key, this.trailing, this.marker = true});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Row(
      children: [
        if (marker) ...[
          Container(
            width: 5.w,
            height: 19.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.r),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF882F), Color(0xFFFF2673)],
              ),
            ),
          ),
          SizedBox(width: 9.w),
        ],
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'SpaceGrotesk',
              fontSize: 19.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: colors.textPrimary,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
