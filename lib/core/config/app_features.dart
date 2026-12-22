/// Build-time feature switches.
///
/// The direct-download APK keeps in-app buying of Studio Credits (default).
/// The Google Play test build is compiled with `--dart-define=PAYMENTS_ENABLED=false`,
/// which hides every Buy / Top-up entry point; credits are then granted by the admin.
class AppFeatures {
  AppFeatures._();

  static const bool paymentsEnabled =
      bool.fromEnvironment('PAYMENTS_ENABLED', defaultValue: true);
}
