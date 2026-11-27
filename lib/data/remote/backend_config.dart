import 'package:flutter/foundation.dart';

/// Backend settings, passed at build time so no secrets live in the code:
///
///   flutter run --dart-define-from-file=env.json
///   flutter build apk --release --dart-define-from-file=env.json
///
/// See `env.example.json`. Without them the app runs fully offline
/// (local progress only, no accounts), exactly as before.
abstract final class BackendConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// The project's public "publishable" key (formerly "anon" key). Safe in
  /// the app: row level security protects each learner's data.
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Google Cloud OAuth client id of type "Web application". Android uses
  /// it as `serverClientId` so Supabase can verify the Google ID token.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// Google Cloud OAuth client id of type "iOS" (bundle com.halloleute.app).
  /// iPhone needs it, plus its reversed id as a URL scheme in Info.plist.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// Whether "Continue with Google" can work on this device. On iPhone it
  /// is hidden until the iOS client is set up: a broken sign-in button gets
  /// an app rejected in review.
  static bool get googleConfigured => googleAvailable(
    webClientId: googleWebClientId,
    iosClientId: googleIosClientId,
    platform: defaultTargetPlatform,
  );

  @visibleForTesting
  static bool googleAvailable({
    required String webClientId,
    required String iosClientId,
    required TargetPlatform platform,
  }) =>
      webClientId.isNotEmpty &&
      (platform != TargetPlatform.iOS || iosClientId.isNotEmpty);
}
