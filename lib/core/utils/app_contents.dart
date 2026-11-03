class AppAssets {
  // Images
  static const String splashBg = 'assets/images/splash_bg.jpg';
  // 1080 px lossless WebP (was a 2000x3996 PNG of 1.7 MB: 32 MB of memory per decode)
  static const String bgImage = 'assets/images/chat_bg.webp';

  // SVGs
  static const String appLogo = 'assets/images/app_logo.png';

  // Built-in StudioPass sticker pack
  static const List<Map<String, String>> stickers = [
    {'id': 'heart', 'name': 'Heart', 'path': 'assets/stickers/heart.svg'},
    {'id': 'fire', 'name': 'Fire', 'path': 'assets/stickers/fire.svg'},
    {'id': 'mic', 'name': 'Mic', 'path': 'assets/stickers/mic.svg'},
    {'id': 'radio', 'name': 'Radio', 'path': 'assets/stickers/radio.svg'},
    {'id': 'clap', 'name': 'Clap', 'path': 'assets/stickers/clap.svg'},
    {'id': 'laugh', 'name': 'Laugh', 'path': 'assets/stickers/laugh.svg'},
    {'id': 'wow', 'name': 'Wow', 'path': 'assets/stickers/wow.svg'},
    {'id': 'thumbsup', 'name': 'Thumbs Up', 'path': 'assets/stickers/thumbsup.svg'},
    {'id': 'star', 'name': 'Star', 'path': 'assets/stickers/star.svg'},
    {'id': 'music', 'name': 'Music', 'path': 'assets/stickers/music.svg'},
    {'id': 'prayer', 'name': 'Prayer', 'path': 'assets/stickers/prayer.svg'},
    {'id': 'hello', 'name': 'Hello', 'path': 'assets/stickers/hello.svg'},
  ];
}

class AppStrings {
  static const String welcome = 'WELCOME';
  static const String welcomeSubtitle = 'Connect with your favorite radio and TV shows.';
  static const String next = 'Next';
  static const String termsOfUse = 'Terms of use';
  static const String privacyNotice = 'privacy Notice';
}
