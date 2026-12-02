import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hallo_leute/app.dart';
import 'package:hallo_leute/data/auth/auth_service.dart';
import 'package:hallo_leute/data/local_store.dart';
import 'package:hallo_leute/data/progress.dart';
import 'package:hallo_leute/data/vocabulary.dart';
import 'package:hallo_leute/features/home/home_screen.dart';
import 'package:hallo_leute/features/landing/landing_screen.dart';
import 'package:hallo_leute/features/onboarding/onboarding_data.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

/// Signed-out learner. Signing in with the email code loads the account's
/// saved profile (when [serverProfile] is set), like the real merge.
class _FakeAuth extends ChangeNotifier implements AuthService {
  _FakeAuth(this.progress, {this.serverProfile, this.signedIn = false});

  @override
  final LearningProgress progress;

  final Map<String, Object?>? serverProfile;
  bool signedIn;
  String? sentTo;

  @override
  bool get isSignedIn => signedIn;

  @override
  bool get hasSession => signedIn;

  @override
  String? get email => signedIn ? sentTo : null;

  @override
  Future<void> sendEmailCode(String email) async => sentTo = email.trim();

  @override
  Future<SignInOutcome> verifyEmailCode(String code) async {
    if (code != '123456') throw const AuthException('Token has expired');
    signedIn = true;
    final profile = serverProfile;
    if (profile != null) {
      await progress.store!.write(
        LearningProgress.profileKey,
        jsonEncode(profile),
      );
    }
    notifyListeners();
    return SignInOutcome.switchedAccount;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _startApp(
  WidgetTester tester,
  _FakeAuth auth, {
  OnboardingData? profile,
}) async {
  tester.view.physicalSize = const Size(430 * 3, 1000 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    HalloLeuteApp(progress: auth.progress, auth: auth, profile: profile),
  );
  await tester.pump(const Duration(milliseconds: 2600));
}

Future<void> _openSignIn(WidgetTester tester, _FakeAuth auth) async {
  await _startApp(tester, auth);
  await tester.ensureVisible(find.text('Already learning? Sign in'));
  await tester.tap(find.text('Already learning? Sign in'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Types the email and the code into the open sheet.
Future<void> _enterEmailAndCode(
  WidgetTester tester, {
  String code = '123456',
}) async {
  await tester.enterText(find.byType(TextField).last, 'mia@example.com');
  await tester.pump();
  await tester.tap(find.text('Send code'));
  await _frames(tester);
  expect(find.text('Check your email'), findsOneWidget);
  expect(
    find.text('We sent a 6-digit code to mia@example.com.'),
    findsOneWidget,
  );
  await tester.enterText(find.byType(TextField).last, code);
  await tester.pump();
  await tester.tap(find.text('Confirm'));
  await _frames(tester);
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.text('Continue'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
}

/// From the landing screen through every onboarding step to "Start
/// learning", which opens the "Create your account" sheet.
Future<void> _onboardAs(
  WidgetTester tester,
  _FakeAuth auth,
  String name,
) async {
  await _startApp(tester, auth);
  await tester.tap(find.text("Los geht's"));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));

  await tester.enterText(find.byType(TextField), name);
  await tester.pump();
  await _continue(tester);
  await tester.tap(find.text('Work'));
  await tester.pump();
  await _continue(tester);
  await tester.tap(find.text('A few words'));
  await tester.pump();
  await _continue(tester); // level
  await _continue(tester); // daily goal
  await tester.tap(find.text('Off'));
  await tester.pump();
  await _continue(tester); // pop-ups (off: no permission prompt)
  await tester.pump(const Duration(milliseconds: 2400));

  await tester.tap(find.text('Start learning'));
  await _frames(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Vocabulary.load);

  testWidgets('landing offers email sign-in only, no Google', (tester) async {
    final auth = _FakeAuth(LearningProgress(store: MemoryStore()));
    await _openSignIn(tester, auth);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
    expect(find.text('Send code'), findsOneWidget);
  });

  testWidgets('email sign-in on landing opens Home with the profile', (
    tester,
  ) async {
    final auth = _FakeAuth(
      LearningProgress(store: MemoryStore()),
      serverProfile: {'name': 'Anoop', 'dailyGoal': 'regular'},
    );
    await _openSignIn(tester, auth);
    await _enterEmailAndCode(tester);

    expect(auth.signedIn, isTrue);
    expect(auth.sentTo, 'mia@example.com');
    expect(find.byType(HomeScreen), findsOneWidget);
    final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
    expect(home.profile.name, 'Anoop');
  });

  testWidgets('a wrong code shows an error and stays signed out', (
    tester,
  ) async {
    final auth = _FakeAuth(LearningProgress(store: MemoryStore()));
    await _openSignIn(tester, auth);
    await _enterEmailAndCode(tester, code: '000000');

    expect(auth.signedIn, isFalse);
    expect(
      find.text('That code is wrong or has expired. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('an account without a profile starts onboarding', (tester) async {
    final auth = _FakeAuth(LearningProgress(store: MemoryStore()));
    await _openSignIn(tester, auth);
    await _enterEmailAndCode(tester);

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('onboarding ends with "Create your account" before Home', (
    tester,
  ) async {
    final auth = _FakeAuth(LearningProgress(store: MemoryStore()));
    await _onboardAs(tester, auth, 'Mia');
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await _enterEmailAndCode(tester);
    expect(auth.signedIn, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
    final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
    expect(home.profile.name, 'Mia');
    expect((await auth.progress.loadProfile())?.name, 'Mia');
  });

  testWidgets('an email that already has an account asks which profile '
      'to keep: keep the saved one', (tester) async {
    final auth = _FakeAuth(
      LearningProgress(store: MemoryStore()),
      serverProfile: {'name': 'Anoop', 'dailyGoal': 'regular'},
    );
    await _onboardAs(tester, auth, 'Mia');
    await _enterEmailAndCode(tester);

    expect(auth.signedIn, isTrue);
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(
      find.textContaining('already has an account as Anoop'),
      findsOneWidget,
    );
    expect(find.byType(HomeScreen), findsNothing);

    await tester.tap(find.text('Continue as Anoop'));
    await _frames(tester);
    final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
    expect(home.profile.name, 'Anoop');
    expect((await auth.progress.loadProfile())?.name, 'Anoop');
  });

  testWidgets('an email that already has an account asks which profile '
      'to keep: use the new answers', (tester) async {
    final auth = _FakeAuth(
      LearningProgress(store: MemoryStore()),
      serverProfile: {'name': 'Anoop', 'dailyGoal': 'regular'},
    );
    await _onboardAs(tester, auth, 'Mia');
    await _enterEmailAndCode(tester);

    await tester.tap(find.text('Update to Mia'));
    await _frames(tester);
    final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
    expect(home.profile.name, 'Mia');
    expect((await auth.progress.loadProfile())?.name, 'Mia');
  });

  testWidgets('a saved profile without an account starts on landing', (
    tester,
  ) async {
    final auth = _FakeAuth(LearningProgress(store: MemoryStore()));
    await _startApp(
      tester,
      auth,
      profile: OnboardingData()..name = 'Old guest',
    );

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('signed in with a profile opens Home', (tester) async {
    final auth = _FakeAuth(
      LearningProgress(store: MemoryStore()),
      signedIn: true,
    );
    await _startApp(tester, auth, profile: OnboardingData()..name = 'Mia');

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
