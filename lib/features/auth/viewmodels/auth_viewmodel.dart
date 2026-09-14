import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/local/hive_adapters.dart';
import '../../../core/utils/app_logger.dart';
import '../../../domain/repositories/i_user_repository.dart';
import '../../../models/app_user.dart';

/// SharedPreferences key holding the user's chosen display currency.
/// Kept in sync with `CurrencyViewModel`'s private key of the same name.
const String _kCurrencyPrefKey = 'user_currency';

/// SharedPreferences flag marking that the user *deliberately* chose a
/// currency (e.g. during onboarding). When true, the stored value is
/// authoritative and must be preferred over the hardcoded 'USD' default when a
/// brand-new profile document is created — otherwise the onboarding choice is
/// silently reverted on the next sign-in.
const String _kCurrencyUserSetKey = 'currency_user_set';

// ---------------------------------------------------------------------------
// Result type for account deletion
// ---------------------------------------------------------------------------

/// Outcome of an [AuthViewModel.deleteAccount] or
/// [AuthViewModel.reauthAndDeleteAccount] call.
///
/// Using a typed result rather than a bare bool lets the profile screen react
/// to the specific case that needs reauthentication without polling
/// [AuthViewModel.error] after the fact.
sealed class AccountDeletionResult {
  const AccountDeletionResult();

  /// Deletion completed successfully.
  factory AccountDeletionResult.success() = AccountDeletionSuccess;

  /// Firebase rejected the deletion because the session is too old.
  /// The caller should prompt for the password and call
  /// [AuthViewModel.reauthAndDeleteAccount].
  factory AccountDeletionResult.requiresReauth() =
      AccountDeletionRequiresReauth;

  /// An unrecoverable error occurred.
  factory AccountDeletionResult.failure(String message) =
      AccountDeletionFailure;
}

final class AccountDeletionSuccess extends AccountDeletionResult {
  const AccountDeletionSuccess();
}

final class AccountDeletionRequiresReauth extends AccountDeletionResult {
  const AccountDeletionRequiresReauth();
}

final class AccountDeletionFailure extends AccountDeletionResult {
  const AccountDeletionFailure(this.message);
  final String message;
}

enum AuthStatus { uninitialized, authenticated, unauthenticated }

class AuthViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final IUserRepository _userRepository;

  AuthStatus _status = AuthStatus.uninitialized;
  AppUser? _currentUser;
  String? _error;
  bool _isLoading = false;

  AuthViewModel({
    required FirebaseAuth auth,
    required IUserRepository userRepository,
  })  : _auth = auth,
        _userRepository = userRepository {
    _init();
  }

  AuthStatus get status => _status;
  AppUser? get currentUser => _currentUser;
  String? get error => _error;
  bool get isLoading => _isLoading;
  User? get firebaseUser => _auth.currentUser;

  /// True when the signed-in user has disabled their own account. The
  /// [AuthGuard] uses this to block access until they reactivate.
  bool get isAccountDisabled => _currentUser?.accountDisabled ?? false;

  void _init() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user == null) {
      _status = AuthStatus.unauthenticated;
      _currentUser = null;
    } else {
      _status = AuthStatus.authenticated;
      await _loadUserData(user.uid);
    }
    notifyListeners();
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final appUser = await _userRepository.getUser(uid);
      if (appUser != null) {
        _currentUser = appUser;
      } else {
        // Create new user profile. Honour a currency the user explicitly chose
        // during onboarding (persisted to SharedPreferences) instead of blindly
        // defaulting to 'USD' — otherwise creating this document reverts their
        // selection on the next sign-in.
        final newUser = AppUser(
          uid: uid,
          email: _auth.currentUser?.email ?? '',
          baseCurrencyCode: await _resolveInitialCurrency(),
          onboardingCompleted: false,
          createdAt: DateTime.now(),
        );
        await _userRepository.saveUser(newUser);
        _currentUser = newUser;
      }
    } catch (e) {
      // Keep the user-facing message generic; log the detail separately so
      // backend/exception internals are never surfaced in the UI.
      _error = 'Could not load your account data. Please try again.';
      AppLogger.error('Error loading user data', error: e);
    }
  }

  /// Currency to stamp on a freshly created profile document.
  ///
  /// Returns the locally stored currency when the user has explicitly chosen
  /// one (onboarding, or the settings picker) — that choice outranks the
  /// 'USD' fallback. Any read failure degrades to 'USD' rather than blocking
  /// account creation.
  Future<String> _resolveInitialCurrency() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wasUserSet = prefs.getBool(_kCurrencyUserSetKey) ?? false;
      final saved = prefs.getString(_kCurrencyPrefKey);
      if (wasUserSet && saved != null && saved.isNotEmpty) {
        return saved;
      }
    } catch (e) {
      AppLogger.error('Could not read stored currency preference', error: e);
    }
    return 'USD';
  }

  Future<bool> signIn(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = _getAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _error = 'An unexpected error occurred';
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp(
    String email,
    String password, {
    required String firstName,
    required String lastName,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user profile with the provided name
      if (credential.user != null) {
        final newUser = AppUser(
          uid: credential.user!.uid,
          email: email,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          // Honour a currency the user already chose (onboarding / picker,
          // cached locally) instead of hardcoding 'USD', so the new Firestore
          // document — the source of truth — starts with the real preference.
          baseCurrencyCode: await _resolveInitialCurrency(),
          onboardingCompleted: false,
          createdAt: DateTime.now(),
        );
        await _userRepository.saveUser(newUser);
        _currentUser = newUser;

        // Send email verification
        await credential.user?.sendEmailVerification();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = _getAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _error = 'An unexpected error occurred';
      notifyListeners();
      return false;
    }
  }

  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  Future<void> refreshEmailVerificationStatus() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
    }
    notifyListeners();
  }

  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _auth.sendPasswordResetEmail(email: email);

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = _getAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _error = 'An unexpected error occurred';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Google Sign-In
  // ---------------------------------------------------------------------------

  /// Signs the user in (or up) with their Google account.
  ///
  /// Web: uses [FirebaseAuth.signInWithPopup] directly — no google_sign_in
  /// package involvement, no client ID to pass.
  /// Mobile: uses the google_sign_in package to obtain an OAuth credential
  /// which is then passed to [FirebaseAuth.signInWithCredential].
  ///
  /// New Google users get a Firestore profile document created via
  /// [_handleGoogleUser]. Returning users already have a document.
  ///
  /// Returns normally on success with [error] null. Sets [error] on failure.
  Future<void> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kIsWeb) {
        // Web: Firebase handles the OAuth popup flow natively — no client ID
        // required and no google_sign_in package involved.
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final userCredential = await _auth.signInWithPopup(googleProvider);
        final user = userCredential.user;
        if (user == null) throw Exception('Google sign-in failed');
        await _handleGoogleUser(user);
      } else {
        // Mobile: obtain OAuth tokens via google_sign_in, then exchange for a
        // Firebase credential. The client ID is read from google-services.json
        // (Android) / GoogleService-Info.plist (iOS) — not passed here.
        final googleSignIn = GoogleSignIn();
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) {
          // User cancelled the picker — not an error.
          _isLoading = false;
          notifyListeners();
          return;
        }
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final userCredential = await _auth.signInWithCredential(credential);
        final user = userCredential.user;
        if (user == null) throw Exception('Google sign-in failed');
        await _handleGoogleUser(user);
      }
    } on FirebaseAuthException catch (e) {
      _error = 'Google sign-in failed. Please try again.';
      AppLogger.error('Google sign-in failed', error: e);
    } catch (e) {
      _error = 'Google sign-in failed. Please try again.';
      AppLogger.error('Google sign-in error', error: e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Persists the Google profile name onto the user's Spendly document.
  ///
  /// Creates the document for a first-time Google user, and *backfills* the
  /// name when a document already exists without one.
  ///
  /// The backfill is not optional: signing in fires `authStateChanges`, so
  /// [_loadUserData] usually wins the race and creates a bare profile with no
  /// first/last name before this method runs. Without the backfill branch that
  /// nameless document would be treated as "already set up" and the Google
  /// name would be silently dropped — leaving the dashboard to fall back to the
  /// email prefix (e.g. "Hello, ek_dexter!").
  Future<void> _handleGoogleUser(User user) async {
    // Split on any run of whitespace so double spaces or tabs in a Google
    // profile name don't produce empty name parts.
    final fullName = (user.displayName ?? '').trim();
    final nameParts =
        fullName.isEmpty ? const <String>[] : fullName.split(RegExp(r'\s+'));
    final firstName = nameParts.isNotEmpty ? nameParts.first : '';
    final lastName =
        nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    final userDoc = await _userRepository.getUser(user.uid);

    if (userDoc == null) {
      final newUser = AppUser(
        uid: user.uid,
        email: user.email ?? '',
        firstName: firstName,
        lastName: lastName,
        baseCurrencyCode: await _resolveInitialCurrency(),
        onboardingCompleted: false,
        createdAt: DateTime.now(),
      );
      await _userRepository.saveUser(newUser);
      _currentUser = newUser;
      notifyListeners();
      return;
    }

    // Document exists. Fill in the name only when it is missing, so a name the
    // user has since edited in their profile is never overwritten by Google's.
    if (!userDoc.hasName && firstName.isNotEmpty) {
      final updated = userDoc.copyWith(
        firstName: firstName,
        lastName: lastName,
      );
      await _userRepository.updateUser(updated);
      _currentUser = updated;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      // Cached financial data must not outlive the session — otherwise the
      // next person to sign in on this device can read it through the
      // repositories' offline fallback path.
      await _clearLocalData();

      await _auth.signOut();

      // On mobile, sign out of Google too so the account picker appears on the
      // next sign-in instead of silently reusing the previous user's session.
      // On web, Firebase's own sign-out clears the Google session automatically.
      if (!kIsWeb) {
        try {
          await GoogleSignIn().signOut();
        } catch (_) {}
      }

      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } catch (e) {
      AppLogger.error('Error signing out', error: e);
      _error = 'Could not sign out. Please try again.';
      notifyListeners();
    }
  }

  /// Wipes every locally cached box holding user data.
  Future<void> _clearLocalData() async {
    const boxNames = [
      HiveBoxes.expenses,
      HiveBoxes.budgets,
      HiveBoxes.recurringExpenses,
      HiveBoxes.syncQueue,
    ];

    for (final name in boxNames) {
      try {
        if (Hive.isBoxOpen(name)) {
          await Hive.box(name).clear();
        }
      } catch (e) {
        AppLogger.error('Failed clearing box $name', error: e);
      }
    }
  }

  Future<void> completeOnboarding() async {
    if (_currentUser == null) return;

    final updatedUser = _currentUser!.copyWith(
      onboardingCompleted: true,
    );

    await _userRepository.updateUser(updatedUser);
    _currentUser = updatedUser;
    notifyListeners();
  }

  Future<void> updateBaseCurrency(String currencyCode) async {
    if (_currentUser == null) return;

    final updatedUser = _currentUser!.copyWith(
      baseCurrencyCode: currencyCode,
    );

    await _userRepository.updateUser(updatedUser);
    _currentUser = updatedUser;
    notifyListeners();
  }

  /// Marks the account disabled in Firestore, records retention metadata,
  /// then signs the user out.
  ///
  /// No user data (expenses, income, budgets, etc.) is deleted — the
  /// Firestore subcollections are left intact. [disabledAt] and
  /// [dataRetentionDeadline] are written so the Terms of Service 60-day
  /// promise is auditable.
  ///
  /// Returns true on success. [AuthGuard] blocks app access until the user
  /// explicitly reactivates from the [AccountDisabledScreen].
  Future<bool> disableAccount() async {
    if (_currentUser == null) return false;
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final now = DateTime.now();
      final updated = _currentUser!.copyWith(
        accountDisabled: true,
        disabledAt: now,
        dataRetentionDeadline: now.add(AppUser.retentionWindow),
      );
      // Persist BEFORE signing out so the flag survives the session end.
      await _userRepository.updateUser(updated);
      // Sign out clears only the local Hive caches — Firestore data is untouched.
      await signOut();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      AppLogger.error('Error disabling account', error: e);
      _error = 'Could not disable account. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Clears [accountDisabled] and the retention timestamps so the user can
  /// access the app again.
  ///
  /// Called from [AccountDisabledScreen] when the user taps "Reactivate".
  Future<bool> reactivateAccount() async {
    if (_currentUser == null) return false;
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final updated = _currentUser!.copyWith(
        accountDisabled: false,
        clearDisabledAt: true,
        clearDataRetentionDeadline: true,
      );
      await _userRepository.updateUser(updated);
      _currentUser = updated;

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      AppLogger.error('Error reactivating account', error: e);
      _error = 'Could not reactivate account. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Permanently deletes all Firestore data, then the Firebase Auth account.
  /// Irreversible.
  ///
  /// **Deletion order matters**: Firestore data is removed *while the user is
  /// still authenticated*, because the security rules only let a user delete
  /// their own documents — once the Auth account (and its token) is gone, those
  /// deletes would be denied and the data would be orphaned server-side. The
  /// Auth account is therefore deleted last.
  ///
  /// If the Auth deletion fails with `requires-recent-login`, the method returns
  /// [AccountDeletionResult.requiresReauth]; the caller reauthenticates and
  /// calls back in. On that retry the (already-removed) Firestore delete is a
  /// harmless no-op — deleting non-existent documents succeeds — so running
  /// this twice is safe.
  Future<AccountDeletionResult> deleteAccount() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null || _currentUser == null) {
      return AccountDeletionResult.failure(
        'No authenticated user found. Please sign in again.',
      );
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // 1. Remove all Firestore data FIRST, while the owner token is still
      //    valid — the rules require it. Idempotent, so a reauth retry is safe.
      await _userRepository.deleteUserData(firebaseUser.uid);

      // 2. Delete the Firebase Auth account. This is the step most likely to
      //    fail with requires-recent-login; if it does, the data is already
      //    gone and the reauth retry simply finishes the Auth deletion.
      await firebaseUser.delete();

      // 3. Wipe local caches so no stale data remains on the device.
      await _clearLocalData();

      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      _isLoading = false;
      notifyListeners();
      return AccountDeletionResult.success();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      AppLogger.error('FirebaseAuthException deleting account', error: e);
      if (e.code == 'requires-recent-login') {
        notifyListeners();
        return AccountDeletionResult.requiresReauth();
      }
      _error = 'Could not delete account: ${e.message ?? e.code}';
      notifyListeners();
      return AccountDeletionResult.failure(_error!);
    } catch (e) {
      _isLoading = false;
      AppLogger.error('Error deleting account', error: e);
      _error = 'Could not delete account. Please try again.';
      notifyListeners();
      return AccountDeletionResult.failure(_error!);
    }
  }

  /// Reauthenticates with [password] then retries [deleteAccount].
  ///
  /// Only meaningful after [deleteAccount] returns
  /// [AccountDeletionResult.requiresReauth]. Passes the result back so the
  /// caller's UI logic stays in one place.
  Future<AccountDeletionResult> reauthAndDeleteAccount(
    String password,
  ) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      return AccountDeletionResult.failure('No authenticated user found.');
    }

    final email = firebaseUser.email ?? '';
    if (email.isEmpty) {
      return AccountDeletionResult.failure(
        'Cannot reauthenticate: email address is unknown.',
      );
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await firebaseUser.reauthenticateWithCredential(credential);

      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = e.code == 'wrong-password' || e.code == 'invalid-credential'
          ? 'Incorrect password. Please try again.'
          : 'Reauthentication failed: ${e.message ?? e.code}';
      notifyListeners();
      return AccountDeletionResult.failure(_error!);
    } catch (e) {
      _isLoading = false;
      _error = 'Reauthentication failed. Please try again.';
      notifyListeners();
      return AccountDeletionResult.failure(_error!);
    }

    // Now retry the actual deletion with a fresh credential.
    return deleteAccount();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  String _getAuthError(String code) {
    switch (code) {
      // user-not-found, wrong-password and invalid-credential are collapsed
      // into one generic message so an attacker cannot tell whether an email
      // is registered (account enumeration).
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-email':
        return 'Incorrect email or password';
      case 'email-already-in-use':
        // Only surfaced on the sign-up path.
        return 'An account already exists with this email';
      case 'weak-password':
        return 'Password is too weak';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return 'Authentication failed. Please try again';
    }
  }
}
