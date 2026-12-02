import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../progress.dart';
import '../sync/sync_service.dart';

/// What happened after a sign-in step.
enum SignInOutcome {
  /// An old guest account (from before sign-in was required) now has an
  /// email; same user, nothing moved.
  linked,

  /// Signed in to a new or existing account; this phone's progress was
  /// merged into it.
  switchedAccount,
}

/// Accounts: email only. Every learner signs in with a 6-digit email code
/// (new accounts right after onboarding). There are no guest accounts.
class AuthService extends ChangeNotifier {
  AuthService({
    required this.client,
    required this.progress,
    required this.sync,
  }) {
    _sub = client.auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  final SupabaseClient client;
  final LearningProgress progress;
  final SyncService sync;
  late final StreamSubscription<AuthState> _sub;

  /// Email waiting for its 6-digit code, and whether it links an old guest
  /// account (email change) or signs in.
  String? _pendingEmail;
  bool _pendingIsLink = true;

  User? get user => client.auth.currentUser;
  bool get hasSession => user != null;

  /// Signed in with an email. Old anonymous guest sessions don't count:
  /// they are asked to sign in like everyone else.
  bool get isSignedIn => user != null && !user!.isAnonymous;
  String? get email => user?.email;

  // ───────────────────────────── Email code ─────────────────────────────

  /// Sends a 6-digit code to [email].
  Future<void> sendEmailCode(String email) async {
    final address = email.trim().toLowerCase();
    // An old guest account keeps its progress: attach the email to it.
    if (hasSession && !isSignedIn) {
      try {
        // Attach the email to the guest account (same user id).
        await client.auth.updateUser(UserAttributes(email: address));
        _pendingEmail = address;
        _pendingIsLink = true;
        return;
      } on AuthException catch (e) {
        if (e.code != ErrorCode.emailExists.code) rethrow;
        // Email already has an account: send a normal sign-in code.
      }
    }
    await client.auth.signInWithOtp(email: address, shouldCreateUser: true);
    _pendingEmail = address;
    _pendingIsLink = false;
  }

  /// Confirms the code from the email.
  Future<SignInOutcome> verifyEmailCode(String code) async {
    final address = _pendingEmail;
    if (address == null) throw StateError('Send a code first');
    await client.auth.verifyOTP(
      email: address,
      token: code.trim(),
      type: _pendingIsLink ? OtpType.emailChange : OtpType.email,
    );
    _pendingEmail = null;
    if (_pendingIsLink) {
      await client.auth.refreshSession();
      return SignInOutcome.linked;
    }
    await _afterAccountSwitch();
    return SignInOutcome.switchedAccount;
  }

  Future<void> _afterAccountSwitch() async {
    final profile = await sync.mergeFromServer();
    if (profile != null) await progress.saveProfile(profile);
    notifyListeners();
  }

  // ─────────────────────── sign out / delete ───────────────────────

  /// Signs out and wipes this phone's copy (it is safe on the server).
  Future<void> signOut() async {
    await sync.flush();
    await client.auth.signOut();
    await _wipeLocal();
  }

  /// Permanently deletes the account and all its data (server and phone).
  Future<void> deleteAccount() async {
    await client.rpc<void>('delete_my_account');
    await client.auth.signOut();
    await _wipeLocal();
  }

  Future<void> _wipeLocal() async {
    await sync.clear();
    await progress.reset();
    await progress.store?.remove(LearningProgress.profileKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Provides [AuthService] to the widget tree. Null when no backend is
/// configured (offline-only builds).
class AuthScope extends InheritedNotifier<AuthService> {
  const AuthScope({super.key, required AuthService? auth, required super.child})
    : super(notifier: auth);

  static AuthService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;
}
