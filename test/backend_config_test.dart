import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hallo_leute/data/remote/backend_config.dart';

void main() {
  test('Google sign-in needs the web client id everywhere', () {
    expect(
      BackendConfig.googleAvailable(
        webClientId: '',
        iosClientId: 'ios-id',
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
    expect(
      BackendConfig.googleAvailable(
        webClientId: 'web-id',
        iosClientId: '',
        platform: TargetPlatform.android,
      ),
      isTrue,
    );
  });

  test('on iPhone Google sign-in also needs the iOS client id', () {
    expect(
      BackendConfig.googleAvailable(
        webClientId: 'web-id',
        iosClientId: '',
        platform: TargetPlatform.iOS,
      ),
      isFalse,
    );
    expect(
      BackendConfig.googleAvailable(
        webClientId: 'web-id',
        iosClientId: 'ios-id',
        platform: TargetPlatform.iOS,
      ),
      isTrue,
    );
  });
}
