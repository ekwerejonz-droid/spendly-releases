import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/app_logger.dart';
import '../../domain/repositories/i_notification_repository.dart';
import '../../models/announcement.dart';

class NotificationRepositoryImpl implements INotificationRepository {
  NotificationRepositoryImpl({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _announcements =>
      _firestore.collection('announcements');

  CollectionReference<Map<String, dynamic>> _readAnnouncements(String uid) =>
      _firestore.collection('users').doc(uid).collection('read_announcements');

  @override
  Stream<List<Announcement>> watchAnnouncements() {
    return _announcements
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(Announcement.fromFirestore).toList(),
        );
  }

  @override
  Stream<Set<String>> watchReadIds(String uid) {
    if (uid.isEmpty) {
      return Stream.value(<String>{});
    }

    return _readAnnouncements(uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  @override
  Future<void> markAsRead(String uid, String announcementId) async {
    if (uid.isEmpty || announcementId.isEmpty) {
      return;
    }

    try {
      await _readAnnouncements(uid).doc(announcementId).set({
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      AppLogger.error('Error marking announcement as read', error: e);
      rethrow;
    }
  }

  @override
  Future<void> markAllAsRead(
    String uid,
    Iterable<String> announcementIds,
  ) async {
    if (uid.isEmpty || announcementIds.isEmpty) {
      return;
    }

    try {
      final batch = _firestore.batch();
      for (final id in announcementIds) {
        batch.set(_readAnnouncements(uid).doc(id), {
          'readAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      AppLogger.error('Error marking all announcements as read', error: e);
      rethrow;
    }
  }

  @override
  Future<void> seedAnnouncements() async {
    // Runs on every launch. Each seed is checked individually so a new
    // announcement added to [_seeds] in a later release lands for users whose
    // collection is already populated — the old "skip if the collection has
    // any document" check silently dropped every announcement after the
    // first release.
    //
    // Documents that already exist are left untouched, so an announcement
    // edited in the Firebase console is never overwritten by the seed copy.
    for (final seed in _seeds) {
      try {
        final ref = _announcements.doc(seed.docId);
        final snapshot = await ref.get();
        if (snapshot.exists) {
          continue;
        }

        await ref.set({
          'title': seed.title,
          'body': seed.message,
          'type': seed.type,
          'createdAt': FieldValue.serverTimestamp(),
          'icon': seed.type,
        });
      } on FirebaseException catch (e) {
        // permission-denied means announcements are console-managed and the
        // client holds read-only access. Seeding is best-effort and must never
        // break the notification stream, so stop quietly rather than retrying
        // the remaining seeds against the same denial.
        if (e.code == 'permission-denied') {
          AppLogger.debug(
            'Skipped seeding announcements — collection is read-only for '
            'clients. Author announcements in the Firebase console.',
          );
          return;
        }
        // A single failed seed should not block the rest.
        AppLogger.error(
          'Error seeding announcement ${seed.docId}',
          error: e,
        );
      }
    }
  }

  /// Announcement content shipped with the app.
  ///
  /// Doc IDs are fixed so re-running the seed is idempotent. Append new
  /// entries here — never renumber or reuse an existing ID, or the
  /// corresponding per-user read state would point at the wrong content.
  static const _seeds = [
    (
      docId: 'announcement_001',
      title: 'Welcome to Spendly! 🎉',
      message: 'Track expenses, set budgets, and get AI-powered insights.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_002',
      title: 'New: FX Converter 💱',
      message:
          'Tap the calculator icon to convert between 25 currencies.',
      type: 'feature',
    ),
    (
      docId: 'announcement_003',
      title: 'New: Overspending Alerts ⚠️',
      message:
          'Spendly alerts you at 80% and 100% of your monthly budget.',
      type: 'feature',
    ),
    (
      docId: 'announcement_004',
      title: '25 Currencies Supported 🌍',
      message: 'We now support GHS, KES, INR, BRL, SGD and 20 more.',
      type: 'feature',
    ),
    (
      docId: 'announcement_005',
      title: 'New: Export to CSV & PDF 📊',
      message:
          'Export your expense history and income as a spreadsheet or '
          'formatted PDF. Find the download button in History or Profile.',
      type: 'feature',
    ),
    (
      docId: 'announcement_006',
      title: 'Edit & Delete Expenses ✏️',
      message:
          'Tap ⋮ on any expense in History to edit or delete it. Same for '
          'Income entries.',
      type: 'feature',
    ),
    (
      docId: 'announcement_007',
      title: 'Send Feedback 💬',
      message:
          'Report bugs, request features, or share thoughts via '
          'Profile → Send Feedback.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_008',
      title: 'Financial Time Machine Updated ⏳',
      message:
          'Now uses correct compound interest. Select 1, 3, 5, or 10 year '
          'projections to see your spending\'s investment potential.',
      type: 'feature',
    ),
    (
      docId: 'announcement_009',
      title: '7-Day Forecast Improved 🤖',
      message:
          'Forecast now starts from today and correctly labels future '
          'predictions. Accuracy tracking also fixed.',
      type: 'feature',
    ),
    (
      docId: 'announcement_010',
      title: 'Currency Now Persists After Sign Out 🌍',
      message:
          'Your preferred currency now survives sign out and sign back in. '
          'No more resetting to USD.',
      type: 'feature',
    ),
    (
      docId: 'announcement_011',
      title: 'New: Subscription Reminders ⏰',
      message: 'Never miss a bill again. Add reminders for Netflix, '
          'DSTV, MTN, Spotify and 20+ services. Get notified 4 days '
          'before each due date. Find it in the Reminders tab.',
      type: 'feature',
    ),
    (
      docId: 'announcement_012',
      title: 'New: Reminders Tab Added 🔔',
      message: 'Check your new Reminders tab in the bottom nav. Set '
          'due dates for your recurring subscriptions and we will '
          'remind you before they expire.',
      type: 'feature',
    ),
    (
      docId: 'announcement_013',
      title: 'New: Export to CSV & PDF 📊',
      message: 'Export your expenses and income as a spreadsheet or '
          'PDF report. Tap the download icon in History or go to '
          'Profile → Export Data.',
      type: 'feature',
    ),
    (
      docId: 'announcement_014',
      title: 'Feedback Fixed 💬',
      message: 'Sending feedback now works with or without email. '
          'Long messages are delivered in full. '
          'Profile → Send Feedback.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_015',
      title: 'New Look 🎨',
      message: 'Spendly has a fresh brand icon, updated browser tab '
          'and a redesigned sign in screen. Smart Budgeting and Saving.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_016',
      title: '7-Day Forecast Fixed 🤖',
      message: 'Autopilot forecast now starts from today and labels '
          'future days as Predicted. Accuracy tracking also fixed.',
      type: 'feature',
    ),
    (
      docId: 'announcement_017',
      title: 'Security Update 🛡️',
      message: 'Full security audit completed. Your data is protected '
          'with AES-256 encryption and TLS 1.3. All findings resolved.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_018',
      title: 'Currency Now Persists 🌍',
      message: 'Your preferred currency now survives sign out, sign '
          'in, and browser restarts. No more resetting to USD.',
      type: 'feature',
    ),
    (
      docId: 'announcement_019',
      title: 'Income Button Updated ➕',
      message: 'The Add Income button is now a compact animated '
          'circular button in the top right of the Income tab.',
      type: 'feature',
    ),
    (
      docId: 'announcement_020',
      title: 'Edit & Delete Expenses ✏️',
      message: 'Tap the three dot menu on any expense in History '
          'to edit or delete it. Same for Income entries.',
      type: 'feature',
    ),
    (
      docId: 'announcement_021',
      title: 'Reminders Now Work Correctly ✅',
      message: 'Saved reminders now appear instantly. '
          'Services scroll on all devices. Due dates default '
          'to today. Reminders auto-renew monthly until deleted.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_022',
      title: 'More Services Added ⏰',
      message: 'Reminder services expanded globally. Disney+, '
          'HBO Max, Xbox Game Pass, Notion, Slack, Paystack, '
          'Calm, Duolingo and 20+ more now available.',
      type: 'feature',
    ),
    (
      docId: 'announcement_023',
      title: 'Dashboard Loading Fixed 💰',
      message: 'Dashboard now waits for your currency preference '
          'to load before showing figures. No more \$0.00 on '
          'first sign in.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_024',
      title: 'Sign In Flow Fixed 🔐',
      message: 'Signing in after tapping Skip on the welcome '
          'screen now works correctly without needing a '
          'page refresh.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_025',
      title: 'Reminders Auto-Renew 🔁',
      message: 'Set a subscription reminder once and it repeats '
          'every month automatically. No need to re-enter it. '
          'Delete it when you no longer need it.',
      type: 'feature',
    ),
    (
      docId: 'announcement_026',
      title: 'App Icons Redesigned ✨',
      message: 'The app bar icons (currency converter, '
          'notifications, sign out) are now modern animated '
          '3D gradient buttons with glow effects.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_027',
      title: 'Dashboard Cards Updated 💰',
      message: 'Spent This Month, Under Budget and Over Budget '
          'cards now have animated floating 3D icons with '
          'color-coded glows.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_028',
      title: 'Reminder Icons Upgraded ⏰',
      message: 'The Add Reminder button and all service icons '
          'in the reminder grid are now animated with brand '
          'colours and floating 3D effects.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_029',
      title: 'AI Subscriptions Added to Reminders 🤖',
      message: 'You can now set reminders for ChatGPT, Claude, '
          'Gemini, Grok, Kimi, DeepSeek, Perplexity, C‍opilot '
          'and more AI tools. Never miss an AI subscription '
          'renewal again.',
      type: 'feature',
    ),
    (
      docId: 'announcement_030',
      title: 'More AI Tools in Reminders 🧠',
      message: 'Midjourney, Runway, ElevenLabs, Suno, Jasper, '
          'GitHub C‍opilot, C‍ursor and more AI services are now '
          'available in the Reminders tab.',
      type: 'feature',
    ),
    (
      docId: 'announcement_031',
      title: 'New: Sign in with Google 🔐',
      message: 'You can now sign in or create an account with '
          'one tap using your Google account. Look for the '
          '"Continue with Google" button on the sign in page.',
      type: 'feature',
    ),
    (
      docId: 'announcement_032',
      title: 'Faster Sign Up with Google 🚀',
      message: 'No more filling in email and password. Just tap '
          '"Continue with Google" and you are in. Works on '
          'sign in and sign up screens.',
      type: 'feature',
    ),
    (
      docId: 'announcement_033',
      title: 'Dashboard Loading Fixed 🏠',
      message: 'Dashboard now shows correct budget and spending '
          'figures immediately after sign in. No more wrong '
          'amounts that only fix after visiting Profile.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_034',
      title: 'Your Name Now Shows Correctly 👤',
      message: 'The dashboard greeting now shows your real first '
          'name instead of your username. Google Sign-In users '
          'also see their Google name automatically.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_035',
      title: 'Onboarding Budget Fixed 💰',
      message: 'The budget amount you set during onboarding now '
          'saves correctly and matches what you see on your '
          'dashboard. No more incorrect conversions.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_036',
      title: 'Email Verification Updated ✉️',
      message: 'Verification and password reset emails now come '
          'branded as Spendly. Check your spam folder and mark '
          'us as safe to ensure you receive future emails.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_037',
      title: 'Spending Personality Upgraded 🧠',
      message: 'Your Spending Profile is now powered by a smarter '
          'AI engine. 20 unique personality types based on your '
          'mood patterns, category breakdown, savings rate and '
          'spending frequency. Check Insights to see yours.',
      type: 'feature',
    ),
    (
      docId: 'announcement_038',
      title: 'Why You Spend the Way You Do 💡',
      message: 'Your spending personality now explains the signals '
          'behind your profile — mood triggers, top categories, '
          'budget habits. Plus a secondary personality trait '
          'when your patterns show mixed signals.',
      type: 'feature',
    ),
    (
      docId: 'announcement_039',
      title: 'Date Format Updated 📅',
      message: 'Dates in expense and income forms now show in a '
          'friendly format like Sep 07, 2026 instead of '
          '2026-09-07.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_040',
      title: 'Income Currency Symbol Fixed 💱',
      message: 'When you select a different currency on the Income '
          'tab, the Add Income amount field now shows the correct '
          'currency symbol automatically.',
      type: 'announcement',
    ),
    (
      docId: 'announcement_041',
      title: 'Smarter Spending Forecast 🤖',
      message: 'The 7-Day Forecast is now powered by a 5-signal '
          'ensemble AI model. It factors in your recent trend, '
          'day-of-week patterns, category habits, monthly '
          'position and mood data for much more accurate '
          'predictions.',
      type: 'feature',
    ),
    (
      docId: 'announcement_042',
      title: 'Forecast Now Shows Confidence 📊',
      message: 'Each day in your 7-Day Forecast now shows a '
          'confidence percentage and the signals behind the '
          'prediction. Tap any day to see what is driving '
          'the forecast.',
      type: 'feature',
    ),
    (
      docId: 'announcement_043',
      title: 'Dashboard Loads Faster ⚡',
      message: 'The dashboard now loads immediately without '
          'waiting too long on slower connections. Data '
          'appears progressively as it becomes available.',
      type: 'announcement',
    ),
  ];
}
