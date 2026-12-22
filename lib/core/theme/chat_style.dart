import 'package:flutter/material.dart';

/// Colours of the chat screen (wallpaper, bars, bubbles, day chips, composer), one set per theme.
/// Every chat widget reads these, so the whole chat changes together.
/// VA1 pass 2: values from the client's final chat stylesheet (light: glass bars and bubbles on a doodle
/// wallpaper; dark: #101417 bars, #20272B bubbles, #006997 -> #00547D own bubbles).
class ChatStyle {
  const ChatStyle({
    required this.sentBubble,
    required this.sentGradient,
    required this.sentBorder,
    required this.receivedBubble,
    required this.receivedGradient,
    required this.receivedBorder,
    required this.bubbleShadow,
    required this.sentText,
    required this.receivedText,
    required this.sentMeta,
    required this.receivedMeta,
    required this.readTick,
    required this.chip,
    required this.chipText,
    required this.chipBorder,
    required this.line,
    required this.pill,
    required this.pillBorder,
    required this.field,
    required this.fieldHint,
    required this.icon,
    required this.link,
    required this.panel,
    required this.waveRest,
    required this.waveRestOnSent,
    required this.playButton,
    required this.background,
    required this.wallpaper,
    required this.wallpaperVeil,
    required this.barColor,
    required this.barGradient,
    required this.barEdge,
    required this.creditsLine,
  });

  /// Own bubble: [sentBubble] is the solid middle colour (small badges on it), [sentGradient] the fill
  final Color sentBubble;
  final Gradient sentGradient;
  final Color sentBorder;

  /// Station bubble: [receivedBubble] is the solid colour (small badges on it), [receivedGradient] the fill
  final Color receivedBubble;
  final Gradient receivedGradient;
  final Color receivedBorder;

  /// Bubbles and day chips share this soft drop shadow
  final List<BoxShadow> bubbleShadow;

  final Color sentText;
  final Color receivedText;
  final Color sentMeta;
  final Color receivedMeta;
  final Color readTick;

  /// Day / show chip between the messages
  final Color chip;
  final Color chipText;
  final Color chipBorder;

  /// Thin separators (sheet grabbers)
  final Color line;

  /// Small floating controls (jump-to-newest) and their edge
  final Color pill;
  final Color pillBorder;

  /// Composer text field (borderless)
  final Color field;
  final Color fieldHint;

  /// Muted line icons (sticker, camera, overflow)
  final Color icon;

  /// "+ Top up" and other text links (client accent --a)
  final Color link;

  /// Recording / listen-before-send panel
  final Color panel;

  /// Unplayed waveform bars (on a received bubble / on a sent bubble)
  final Color waveRest;
  final Color waveRestOnSent;

  /// Round play button inside a station's voice note
  final Color playButton;

  /// Page colour behind the messages, the doodle tile drawn over it and the veil that softens the tile
  final Color background;
  final String wallpaper;
  final Color wallpaperVeil;

  /// Header, credits bar and composer: one bar style. [barGradient] wins when set (light glass).
  final Color barColor;
  final Gradient? barGradient;
  final Color barEdge;

  /// Line between the credits bar and the messages
  final Color creditsLine;

  /// Brand blue of the round attach / mic / send buttons, with its dark icon colour
  static const Color brand = Color(0xFF00B4F5);
  static const Color action = Color(0xFF00B4F5);
  static const Color onAction = Color(0xFF021320);
  static const Color live = Color(0xFFF22659);
  static const Color liveText = Color(0xFFFF7A82);
  static const Color failed = Color(0xFFFF6B6B);

  /// Verified badge fill (client .verified svg)
  static const Color verified = Color(0xFF009FEB);

  /// Width of one wallpaper tile on a 400-wide screen (client: background-size 680px auto)
  static const double wallpaperTileWidth = 680;

  /// Client corner radii: 15 everywhere except the corner next to the sender (3)
  static const double bubbleRadius = 16;
  static const double bubbleTail = 4;

  BoxDecoration barDecoration({bool top = false, bool bottom = false, Color? edge}) {
    final side = BorderSide(color: edge ?? barEdge);
    return BoxDecoration(
      color: barGradient == null ? barColor : null,
      gradient: barGradient,
      border: Border(
        top: top ? side : BorderSide.none,
        bottom: bottom ? side : BorderSide.none,
      ),
    );
  }

  static const dark = ChatStyle(
    sentBubble: Color(0xFF005E8A),
    sentGradient: LinearGradient(
      begin: Alignment(-1, -0.7),
      end: Alignment(1, 0.7),
      colors: [Color(0xFF006997), Color(0xFF00547D)],
    ),
    sentBorder: Color(0x4432BFEA),
    receivedBubble: Color(0xFF20272B),
    receivedGradient: LinearGradient(colors: [Color(0xF520272B), Color(0xF520272B)]),
    receivedBorder: Color(0x14FFFFFF),
    bubbleShadow: [BoxShadow(color: Color(0x44000000), blurRadius: 3, offset: Offset(0, 1))],
    sentText: Colors.white,
    receivedText: Color(0xFFF6F8FA),
    sentMeta: Color(0xFFD5EFFF),
    receivedMeta: Color(0xFFBEC8CE),
    readTick: Color(0xFF94E4FF),
    chip: Color(0xFF20272B),
    chipText: Color(0xFFF6F8FA),
    chipBorder: Color(0x14FFFFFF),
    line: Color(0x1FFFFFFF),
    pill: Color(0xFF20272B),
    pillBorder: Color(0xFF2B3035),
    field: Color(0xFF171C20),
    fieldHint: Color(0xFFBEC8CE),
    icon: Color(0xFFBEC8CE),
    link: Color(0xFF43CAFF),
    panel: Color(0xFF101417),
    waveRest: Color(0x99F6F8FA),
    waveRestOnSent: Color(0x80FFFFFF),
    playButton: Color(0xFF344048),
    background: Color(0xFF070A0C),
    wallpaper: 'assets/images/chat_doodle_dark.png',
    wallpaperVeil: Color(0xE9070A0C),
    barColor: Color(0xF7101417),
    barGradient: null,
    barEdge: Color(0xFF2B3035),
    creditsLine: Color(0xFF2B3035),
  );

  static const light = ChatStyle(
    sentBubble: Color(0xFF045C8F),
    // 120deg, #0273A5 @ 93% -> #06457B @ 90%
    sentGradient: LinearGradient(
      begin: Alignment(-1, -0.58),
      end: Alignment(1, 0.58),
      colors: [Color(0xEE0273A5), Color(0xE606457B)],
    ),
    sentBorder: Color(0x776DDAFF),
    receivedBubble: Colors.white,
    // Frosted white: nearly opaque at the top left, a little see-through at the bottom right
    receivedGradient: LinearGradient(
      begin: Alignment(-1, -0.58),
      end: Alignment(1, 0.58),
      colors: [Color(0xF5FFFFFF), Color(0xD1F6FCFF)],
    ),
    receivedBorder: Colors.white,
    bubbleShadow: [BoxShadow(color: Color(0x24001733), blurRadius: 3, offset: Offset(0, 1))],
    sentText: Colors.white,
    receivedText: Color(0xFF081526),
    sentMeta: Color(0xFFD9F0FF),
    receivedMeta: Color(0xFF51667A),
    readTick: Color(0xFF94E4FF),
    chip: Colors.white,
    chipText: Color(0xFF081526),
    chipBorder: Colors.white,
    line: Color(0x1A000000),
    pill: Colors.white,
    pillBorder: Color(0xFFDCEBF4),
    field: Color(0xFFF0F6FA),
    fieldHint: Color(0xFF5C6B7C),
    icon: Color(0xFF51667A),
    link: Color(0xFF006E9E),
    panel: Colors.white,
    waveRest: Color(0xB3081526),
    waveRestOnSent: Color(0x80FFFFFF),
    playButton: Color(0xFF2E3554),
    background: Color(0xFFE9F2F7),
    wallpaper: 'assets/images/chat_doodle_light.png',
    // #E9F2F7 at 84%: the doodle shows through at about 16%
    wallpaperVeil: Color(0xD6E9F2F7),
    barColor: Color(0xFFF6FBFE),
    // 125deg, white 60% -> #DEF3FF 94%
    barGradient: LinearGradient(
      begin: Alignment(-1, -0.7),
      end: Alignment(1, 0.7),
      colors: [Color(0x99FFFFFF), Color(0xF0DEF3FF)],
    ),
    barEdge: Color(0xD9FFFFFF),
    creditsLine: Color(0xFFD9E6EF),
  );

  static ChatStyle of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
