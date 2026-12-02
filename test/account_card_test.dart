import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hallo_leute/data/auth/auth_service.dart';
import 'package:hallo_leute/features/landing/landing_screen.dart';
import 'package:hallo_leute/features/profile/account_card.dart';

/// Signed-in account that is signed out when signed out or deleted, like
/// the real one does when Supabase reports the change.
class _FakeAuth extends ChangeNotifier implements AuthService {
  bool _signedIn = true;

  @override
  bool get isSignedIn => _signedIn;

  @override
  String? get email => 'learner@example.com';

  // Supabase reports the sign-out (the card rebuilds) a moment before the
  // network calls finish.
  Future<void> _signOutNow() async {
    _signedIn = false;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 1500));
  }

  @override
  Future<void> signOut() => _signOutNow();

  @override
  Future<void> deleteAccount() => _signOutNow();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpCard(WidgetTester tester, _FakeAuth auth) async {
  await tester.pumpWidget(
    AuthScope(
      auth: auth,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: SingleChildScrollView(
              child: AccountCard(auth: AuthScope.maybeOf(context)!),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the email, sign out and delete account', (tester) async {
    await _pumpCard(tester, _FakeAuth());
    expect(find.text('learner@example.com'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
  });

  testWidgets('signing out returns to the landing screen', (tester) async {
    final auth = _FakeAuth();
    await _pumpCard(tester, auth);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    // The dialog's confirm button is the last "Sign out" on screen.
    await tester.tap(find.text('Sign out').last);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(auth.isSignedIn, isFalse);
    expect(find.byType(LandingScreen), findsOneWidget);
  });

  testWidgets('deleting the account returns to the landing screen', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await _pumpCard(tester, auth);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(auth.isSignedIn, isFalse);
    expect(find.byType(LandingScreen), findsOneWidget);
  });
}
