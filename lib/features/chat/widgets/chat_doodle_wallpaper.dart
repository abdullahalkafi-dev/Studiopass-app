import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Chat wallpaper: radio and TV line icons drawn as vectors, so they stay sharp on every
/// screen density (the old 1100 px tile was stretched and looked soft). One tile of
/// [_cols] x [_rows] jittered cells is repeated over the area.
class ChatDoodleWallpaper extends StatelessWidget {
  final Color background;

  const ChatDoodleWallpaper({super.key, required this.background});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _DoodlePainter(
          background: background,
          // Light: soft blue-grey line icons; dark: faint white, like WhatsApp's dark wallpaper.
          ink: dark ? const Color(0x1CFFFFFF) : const Color(0x3D6F98B4),
          cell: 68.w,
          iconSize: 27.w,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  final Color background;
  final Color ink;
  final double cell;
  final double iconSize;

  _DoodlePainter({required this.background, required this.ink, required this.cell, required this.iconSize});

  static const _cols = 6;
  static const _rows = 8;

  static const List<IconData> _icons = [
    LucideIcons.radio,
    LucideIcons.tv,
    LucideIcons.mic,
    LucideIcons.headphones,
    LucideIcons.music,
    LucideIcons.radioTower,
    LucideIcons.messageCircle,
    LucideIcons.heart,
    LucideIcons.megaphone,
    LucideIcons.phone,
    LucideIcons.star,
    LucideIcons.disc3,
    LucideIcons.trophy,
    LucideIcons.music2,
    LucideIcons.video,
    LucideIcons.gift,
    LucideIcons.guitar,
    LucideIcons.speaker,
    LucideIcons.sparkles,
    LucideIcons.smile,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    // Build the icons of one tile once, with a fixed seed so the pattern never changes.
    final rnd = math.Random(7);
    final tileW = cell * _cols;
    final tileH = cell * _rows;
    final glyphs = <({TextPainter tp, Offset at, double angle})>[];
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        final icon = _icons[rnd.nextInt(_icons.length)];
        final s = iconSize * (0.85 + rnd.nextDouble() * 0.3);
        final tp = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              fontSize: s,
              color: ink,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        // Offset odd rows by half a cell for a hand-drawn, non-grid look.
        final cx = (c + 0.5 + (r.isOdd ? 0.5 : 0)) * cell + (rnd.nextDouble() - 0.5) * cell * 0.4;
        final cy = (r + 0.5) * cell + (rnd.nextDouble() - 0.5) * cell * 0.4;
        glyphs.add((tp: tp, at: Offset(cx, cy), angle: (rnd.nextDouble() - 0.5) * 1.1));
      }
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (double ty = -cell; ty < size.height + cell; ty += tileH) {
      for (double tx = -cell; tx < size.width + cell; tx += tileW) {
        for (final g in glyphs) {
          canvas.save();
          canvas.translate(tx + g.at.dx, ty + g.at.dy);
          canvas.rotate(g.angle);
          g.tp.paint(canvas, Offset(-g.tp.width / 2, -g.tp.height / 2));
          canvas.restore();
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DoodlePainter old) =>
      old.background != background || old.ink != ink || old.cell != cell || old.iconSize != iconSize;
}
