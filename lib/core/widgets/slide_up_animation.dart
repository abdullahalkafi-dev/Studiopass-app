import 'package:flutter/material.dart';

class SlideUpAnimation extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final Offset offset;

  const SlideUpAnimation({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 30),
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.delayed(delay),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Opacity(opacity: 0, child: child);
        }
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutQuart,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(offset.dx * (1 - value), offset.dy * (1 - value)),
                child: child,
              ),
            );
          },
          child: child,
        );
      },
    );
  }
}
