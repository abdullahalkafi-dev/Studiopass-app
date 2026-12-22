import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// VA1: the client's page background. Light: white with soft blue (top right), pink (bottom left)
/// and orange (right) glows. Dark: plain page colour with faint glows.
class VaBackground extends StatelessWidget {
  final Widget child;

  const VaBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final a = dark ? 0.45 : 1.0;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: colors.background)),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.0, -1.04),
                radius: 1.1,
                colors: [const Color(0xFF00B9FF).withValues(alpha: 0.14 * a), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1.0, 0.92),
                radius: 0.95,
                colors: [const Color(0xFFFF4684).withValues(alpha: 0.11 * a), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.14, 0.58),
                radius: 0.8,
                colors: [const Color(0xFFFF8926).withValues(alpha: 0.12 * a), Colors.transparent],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// VA1: frosted "glass" surface used by the search pill, tab strip and small round buttons.
BoxDecoration vaGlass(BuildContext context, {double radius = 20, bool circle = false}) {
  final colors = AppColorScheme.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? colors.surface.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.78),
    shape: circle ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: circle ? null : BorderRadius.circular(radius),
    border: Border.all(color: dark ? colors.cardBorder : const Color(0xD9FFFFFF), width: 1.2),
    boxShadow: dark ? null : const [BoxShadow(color: Color(0x120D4769), blurRadius: 18, offset: Offset(0, 5))],
  );
}
