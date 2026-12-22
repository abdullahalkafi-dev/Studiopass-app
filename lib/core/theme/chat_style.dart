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
    required this.background,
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

  /// VA1: page colour behind the messages (client: soft blue-grey #E9F2F7 in light mode)
  final Color background;

  static const Color brand = Color(0xFF00B4F5);
  // VA1: send / mic / attach buttons use the brand blue (was iOS blue 0xFF0A84FF)
  static const Color action = Color(0xFF00B4F5);
  static const Color live = Color(0xFFF22659);
  static const Color liveText = Color(0xFFFF7A82);
  static const Color failed = Color(0xFFFF6B6B);

  static const dark = ChatStyle(
    sentBubble: Color(0xFF00699A),
    receivedBubble: Color(0xFF1E252B),
    sentText: Colors.white,
    receivedText: Color(0xFFE9EDF1),
    sentMeta: Color(0xB8FFFFFF),
    receivedMeta: Color(0xFFA3AEB9),
    readTick: Color(0xFF7FD3FF),
    chip: Color(0xFF13262F),
    chipText: Color(0xFFC3CBD3),
    line: Color(0x14FFFFFF),
    pill: Color(0xF21F252D),
    pillBorder: Color(0x0FFFFFFF),
    field: Color(0xFF171C20),
    panel: Color(0xFF161B21),
    waveRest: Color(0x59E9EDF1),
    waveRestOnSent: Color(0x73FFFFFF),
    background: Color(0xFF090C0E),
  );

  static const light = ChatStyle(
    sentBubble: Color(0xFF00699A),
    receivedBubble: Colors.white,
    sentText: Colors.white,
    receivedText: Color(0xFF081526),
    sentMeta: Color(0xC7FFFFFF),
    receivedMeta: Color(0xFF51667A),
    readTick: Color(0xFFB3E5FC),
    chip: Color(0xFFE8F6FE),
    chipText: Color(0xFF006794),
    line: Color(0x1A000000),
    pill: Colors.white,
    pillBorder: Color(0xFFDCEBF4),
    field: Colors.white,
    panel: Colors.white,
    waveRest: Color(0x40000000),
    waveRestOnSent: Color(0x73FFFFFF),
    background: Color(0xFFE9F2F7),
  );

  static ChatStyle of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
