# Spendly — Full Security Review

**Date:** 2026-09-05
**Project:** expense_tracker (Flutter + Firebase)
**Scope:** Dart source (`lib/`), Firestore & Storage rules, web shell, dependency & config audit
**Method:** Manual code review. Findings marked *(runtime-confirm)* are reasoned from
rules/SDK behavior and should be verified against a live project before relying on them.

---

## Executive Summary

| Severity | Count | Items |
|----------|-------|-------|
| Critical | 0 | — |
| High | 1 | Public announcement injection (broadcast to all users) |
| Medium | 5 | Account-deletion leaves data / broken flow; signup & reset enumeration; feedback rule lacks validation; no App Check |
| Low / Info | ~8 | Formspree PII egress, error-string leakage, monthly_budgets rule, dead rule, deps, etc. |

**Overall:** The architecture is sound — per-user subtree isolation, a catch-all deny,
encrypted local boxes with keys in the platform keystore, and collapsed auth errors on
sign-in. The issues below are mostly at the **rules boundary** (where the real controls
live) and in the **account-deletion** path.

---

## HIGH

### H-1 — Any authenticated user can publish app-wide announcements
**Files:** `firestore.rules` (announcements block), `lib/data/repositories/notification_repository_impl.dart`

```
match /announcements/{announcementId} {
  allow read:   if request.auth != null;
  allow create: if request.auth != null;   // <-- any signed-in user
  allow update, delete: if false;
}
```

Announcements are read by **every** authenticated user and surfaced in the notification
bell. The `create` rule lets *any* signed-in account write *any* announcement doc, with
any ID and any `title`/`body`. The `Announcement` model even documents that this should be
"restricted to admin/service accounts."

**Impact:** A malicious user can broadcast phishing / scam / defacement text to the entire
user base ("Your account is locked — verify at evil-link"). Content renders as Flutter
`Text` (no XSS/code execution), so the risk is **content integrity & social engineering**,
not RCE — but it hits all users at once and updates/deletes are locked, so injected docs
can't be removed via the client.

**Fix:** Make the collection console/admin-managed only:
```
allow create, update, delete: if false;
```
Seed the four launch announcements from the Firebase console (or an admin SDK / Cloud
Function). `seedIfEmpty()` already swallows `permission-denied` gracefully, so the client
needs no change.

---

## MEDIUM

### M-1 — Account deletion leaves Firestore data behind and reports failure *(runtime-confirm)*
**Files:** `lib/features/auth/viewmodels/auth_viewmodel.dart` (`deleteAccount`),
`lib/data/repositories/user_repository_impl.dart` (`deleteUserData`), `firestore.rules`

Two concrete problems:

1. **The user document can never be deleted by the client.** `deleteAccount()` deletes the
   Firebase Auth user first, then calls `deleteUserData()`, which ends with
   `userDoc.delete()`. But the rule is `match /users/{uid} { allow delete: if false; }`.
   That call always throws `permission-denied`, so `deleteAccount()` falls into its catch
   and returns `failure(...)` — the user sees *"Could not delete account. Please try again."*
   **even though their Auth account is already gone.** Retrying can't help (no auth user).

2. **Subcollection cleanup targets the wrong collection.** `deleteUserData` deletes
   `readNotifications`, but the app actually writes read-state to `read_announcements`
   (see `NotificationRepositoryImpl._readAnnouncements`). `read_announcements` and the
   top-level `feedback` docs are never purged.

Combined with the Terms-of-Service promise of permanent deletion, this is a **data-erasure /
GDPR completeness** gap plus a broken UX flow.

**Fix:** Delete Firestore data *while still authenticated*, then delete the Auth account
last; OR move deletion server-side (Cloud Function with Admin SDK, which also cascades
subcollections reliably). Relax the users delete rule for the owner, or don't call
`userDoc.delete()` from the client. Correct the subcollection name to `read_announcements`.

### M-2 — Account enumeration on password reset (unfixed) and sign-up
**Files:** `lib/features/auth/views/password_reset_screen.dart:79`,
`lib/features/auth/viewmodels/auth_viewmodel.dart` (`_getAuthError`)

- **Reset:** The "Check Your Email" success screen only appears when the email exists (an
  unknown email returns an error), and it also echoes the raw address back
  (`...link to ${_emailController.text}`). Both signal whether an account exists.
- **Sign-up:** `email-already-in-use` maps to *"An account already exists with this email"* —
  a direct enumeration oracle on the registration form.

Sign-*in* is correctly collapsed to a single generic message; these two paths are not.

**Fix:** Always show the same generic confirmation on reset regardless of outcome ("If an
account exists, a reset link has been sent"), and enable **Firebase Auth → Email
enumeration protection** in the console (makes `sendPasswordResetEmail` / sign-up stop
leaking existence server-side). Consider a generic signup error too.

### M-3 — `feedback` create rule has no payload validation or size cap
**File:** `firestore.rules` (feedback block)

```
match /feedback/{docId} {
  allow create: if request.auth != null;   // no userId check, no size limit
  ...
}
```

Any authenticated client can create feedback docs with a spoofed `userId` (attribute
feedback to another user) and arbitrarily large `message` fields (storage/cost abuse).
Read is correctly restricted to the owner.

**Fix:**
```
allow create: if request.auth != null
  && request.resource.data.userId == request.auth.uid
  && request.resource.data.message is string
  && request.resource.data.message.size() <= 5000;
```

### M-4 — No Firebase App Check
**Files:** `pubspec.yaml`, `lib/main.dart`

The Firebase API keys in `lib/firebase_options.dart` are **public by design** (they're
project identifiers, not secrets), so anyone can stand up a client, authenticate, and call
Firestore/Auth directly. The *only* backstops are the security rules. Without App Check,
the H-1 and M-3 abuse paths are reachable by scripted clients, not just the app UI.

**Fix:** Add `firebase_app_check`, enforce it on Firestore/Storage/Auth. Defense-in-depth
for every rule that currently trusts "any authenticated user."

### M-5 — Third-party PII egress to Formspree
**File:** `lib/features/feedback/views/feedback_screen.dart`

Feedback submission POSTs the user's **email, UID, and message** to
`https://formspree.io/f/mvkoqnkn` (a third party) in addition to Firestore. This is user
PII leaving to an external processor.

**Fix:** Ensure this is disclosed in the privacy policy and covered by a data-processing
basis; or drop the Formspree path now that feedback is already persisted in Firestore.

---

## LOW / INFO

- **L-1 — Error string leaks exception detail.** `auth_viewmodel._loadUserData` sets
  `_error = 'Error loading user data: $e'`, which can surface backend detail in the UI. Use
  a generic message; log `$e` via `AppLogger` only.
- **L-2 — PII in debug logs.** Several `AppLogger.error` calls include uids/doc paths. All
  are compiled out of release by the `kDebugMode` guard in `AppLogger`, so this is **low**
  (was flagged Medium previously; the guard downgrades it). Keep the guard; avoid paths.
- **L-3 — `monthly_budgets` rule has no field validation.** `allow read, write: if
  isOwner(uid)` — unlike sibling collections it accepts any shape. Add `year`/`month`/
  amount checks.
- **L-4 — Dead / mismatched rule.** `users/{uid}/readNotifications` is defined in rules and
  targeted by deletion, but the app uses `read_announcements`. Remove the dead rule and
  align names (see M-1).
- **L-5 — Outdated dependencies.** `cloud_firestore`, `firebase_auth`, `firebase_core`,
  `flutter_secure_storage` are one major version behind. Run
  `flutter pub upgrade --major-versions` and re-test. `flutter_secure_storage_macos` / `js`
  are discontinued transitive deps resolved by the upgrade.
- **L-6 — Web at-rest encryption is obfuscation only.** Documented in `hive_encryption.dart`;
  acceptable because Firestore rules are the real boundary on web. No action needed beyond
  the existing note.
- **L-7 — `web/dashboard.html`** is a static marketing page that ships to the hosting
  public dir (`build/web`). Not sensitive, but confirm it should be publicly reachable.
- **L-8 — Validator polish (cosmetic).** Email regex is permissive and password policy is
  letters+digits ≥ 8; Firebase validates server-side so these are UX-only.

---

## Verified good practices

- Per-user subtree model with `isOwner` / `ownsPayload` and a **catch-all deny** last rule.
- `isPositiveAmount`, description length, and 3-char currency checks in rules.
- Sign-in auth errors collapsed → no enumeration on the login path.
- Local financial boxes encrypted (AES) with a key in Keychain / EncryptedSharedPreferences,
  never written to the Hive file; cleared on sign-out to prevent cross-session leakage.
- Storage rules: receipts scoped to owner, 8 MB cap, image MIME allow-list, catch-all deny.
- Secrets: `.env` is a placeholder; `firebase_options.dart` / `google-services.json` are
  gitignored; no real secrets hardcoded. (Firebase API keys present are public-by-design.)
- Account-deletion **ordering** intent (auth-before-data) is well-reasoned — it just needs
  the rule/cleanup fixes in M-1.

---

## Priority checklist

**Before launch**
1. [ ] H-1 — lock `announcements` create to `false`; seed via console.
2. [ ] M-1 — fix account-deletion order/rules + `read_announcements` cleanup (verify data is actually purged).
3. [ ] M-2 — generic reset confirmation + enable Email Enumeration Protection.
4. [ ] M-3 — validate & size-cap `feedback` writes.

**Strongly recommended**
5. [ ] M-4 — add & enforce Firebase App Check.
6. [ ] M-5 — disclose/curtail Formspree PII egress.
7. [ ] L-1/L-3/L-4 — generic error string, monthly_budgets validation, remove dead rule.
8. [ ] L-5 — upgrade Firebase dependencies.

---

*Supersedes the 2026-09-03 report. New this pass: H-1, M-1, M-3, M-4, M-5. The prior
"HIGH #1 password-reset enumeration" is retained here as M-2 (still unfixed) and broadened
to the sign-up path.*
