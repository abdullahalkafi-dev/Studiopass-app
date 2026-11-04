import 'package:flutter/material.dart';

/// Colours of the chat screen (bubbles, show lines, header and composer pills), one set per theme.
/// Every chat widget reads these, so the whole chat changes together.
class ChatStyle {
  const ChatStyle({
    required this.sentBubble,
    required this.receivedBubble,
    required this.sentText,
    required this.receivedText,
    required this.sentMeta,
    required this.receivedMeta,
    required this.readTick,
    required this.chip,
    required this.chipText,
    required this.line,
    required this.pill,
    required this.pillBorder,
    required this.field,
    required this.panel,
    required this.waveRest,
    required this.waveRestOnSent,
  });

  final Color sentBubble;
  final Color receivedBubble;
  final Color sentText;
  final Color receivedText;
  final Color sentMeta;
  final Color receivedMeta;
  final Color readTick;

  /// Show / date line: the label chip, and the thin line on both sides
  final Color chip;
  final Color chipText;
  final Color line;

  /// Header pills and the composer's text field
  final Color pill;
  final Color pillBorder;
  final Color field;

  /// Recording / listen-before-send panel
  final Color panel;

  /// Unplayed waveform bars (on a received bubble / on a sent bubble)
  final Color waveRest;
  final Color waveRestOnSent;

  static const Color brand = Color(0xFF02B2FF);
  static const Color action = Color(0xFF0A84FF);
  static const Color live = Color(0xFFFF4D57);
  static const Color liveText = Color(0xFFFF7A82);
  static const Color failed = Color(0xFFFF6B6B);

  static const dark = ChatStyle(
    sentBubble: Color(0xFF1257A6),
    receivedBubble: Color(0xFF1E242C),
    sentText: Colors.white,
    receivedText: Color(0xFFE9EDF1),
    sentMeta: Color(0xB8FFFFFF),
    receivedMeta: Color(0xFF95A0AB),
    readTick: Color(0xFF7FD3FF),
    chip: Color(0xFF1A1F26),
    chipText: Color(0xFFC3CBD3),
    line: Color(0x14FFFFFF),
    pill: Color(0xF21F252D),
    pillBorder: Color(0x0FFFFFFF),
    field: Color(0xFF1A1F26),
    panel: Color(0xFF161B21),
    waveRest: Color(0x59E9EDF1),
    waveRestOnSent: Color(0x73FFFFFF),
  );

  static const light = ChatStyle(
    sentBubble: Color(0xFF1565C0),
    receivedBubble: Colors.white,
    sentText: Colors.white,
    receivedText: Color(0xFF1A1A1A),
    sentMeta: Color(0xC7FFFFFF),
    receivedMeta: Color(0xFF6B7380),
    readTick: Color(0xFFB3E5FC),
    chip: Color(0xFFE7EBF0),
    chipText: Color(0xFF4A535E),
    line: Color(0x1A000000),
    pill: Colors.white,
    pillBorder: Color(0x14000000),
    field: Colors.white,
    panel: Colors.white,
    waveRest: Color(0x40000000),
    waveRestOnSent: Color(0x73FFFFFF),
  );

  static ChatStyle of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
