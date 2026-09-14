import 'dart:async';
import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/app_logger.dart';
import '../models/reminder.dart';

/// View model for the Reminders feature.
///
/// Streams the user's reminders from Firestore and exposes CRUD operations.
/// After loading reminders it also calls
/// [checkAndCreateReminderNotifications] so that the notification bell
/// receives reminder-derived entries in `users/{uid}/reminder_notifications`.
class ReminderViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore;
  String _userId;

  List<Reminder> _reminders = [];
  bool _isLoading = false;
  String? _error;

  StreamSubscription<List<Reminder>>? _subscription;

  ReminderViewModel({
    required FirebaseFirestore firestore,
    required String userId,
  })  : _firestore = firestore,
        _userId = userId {
    if (_userId.isNotEmpty) {
      _listen();
    }
  }

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  List<Reminder> get reminders => UnmodifiableListView(_reminders);

  List<Reminder> get activeReminders =>
      UnmodifiableListView(_reminders.where((r) => r.isActive).toList());

  bool get isLoading => _isLoading;

  String? get error => _error;

  // ---------------------------------------------------------------------------
  // Auth update
  // ---------------------------------------------------------------------------

  /// Called by the [ChangeNotifierProxyProvider] in main.dart when auth state
  /// changes. Tears down the old subscription and opens a new one.
  void sync({required String userId}) {
    if (userId == _userId) return;

    _subscription?.cancel();
    _subscription = null;

    _reminders = [];
    _isLoading = false;
    _userId = userId;

    notifyListeners();

    if (_userId.isNotEmpty) {
      _listen();
    }
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  Future<void> addReminder(Reminder reminder) async {
    _setLoading(true);
    try {
      await _collection(_userId).doc(reminder.id).set(reminder.toMap());
      _setLoading(false);
    } on FirebaseException catch (e) {
      AppLogger.error('Error adding reminder', error: e);
      _setError('Could not save reminder: ${e.message}');
    } catch (e) {
      _setError('Unknown error saving reminder: $e');
    }
  }

  Future<void> updateReminder(Reminder reminder) async {
    _setLoading(true);
    try {
      await _collection(_userId).doc(reminder.id).update(reminder.toMap());
      _setLoading(false);
    } on FirebaseException catch (e) {
      AppLogger.error('Error updating reminder', error: e);
      _setError('Could not update reminder: ${e.message}');
    } catch (e) {
      _setError('Unknown error updating reminder: $e');
    }
  }

  Future<void> deleteReminder(String reminderId) async {
    // Optimistic removal: drop the card from the UI immediately. The Firestore
    // stream is the source of truth and will restore it if the delete fails.
    final previous = _reminders;
    _reminders = _reminders.where((r) => r.id != reminderId).toList();
    _error = null;
    notifyListeners();

    try {
      await _collection(_userId).doc(reminderId).delete();
    } on FirebaseException catch (e) {
      AppLogger.error('Error deleting reminder', error: e);
      _reminders = previous;
      _setError('Could not delete reminder: ${e.message}');
    } catch (e) {
      _reminders = previous;
      _setError('Unknown error deleting reminder: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Reminder notifications generation
  // ---------------------------------------------------------------------------

  /// Checks each active reminder and creates a notification document under
  /// `users/{uid}/reminder_notifications` when the due date is within the
  /// 4-day window.
  ///
  /// Uses a compound document id (`{reminderId}_{dateKey}`) so generation is
  /// idempotent — running this multiple times on the same day never produces
  /// duplicate notifications.
  Future<void> checkAndCreateReminderNotifications() async {
    if (_userId.isEmpty || FirebaseAuth.instance.currentUser == null) return;

    final notifCollection = _firestore
        .collection('users')
        .doc(_userId)
        .collection('reminder_notifications');

    final dateKeyFormatter = DateFormat('yyyyMMdd');

    for (final reminder in _reminders) {
      if (!reminder.isActive) continue;

      final days = reminder.daysUntilDue;

      // Auto-renew: once the due date has passed, roll it forward month-by-month
      // until it lands on today or a future date, then persist. The stream
      // re-emits with the new date and this method re-runs to notify near it, so
      // the user sets a reminder once and it repeats every month until deleted.
      if (days < 0) {
        var nextDueDate = DateTime(
          reminder.dueDate.year,
          reminder.dueDate.month + 1,
          reminder.dueDate.day,
        );
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        while (nextDueDate.isBefore(today)) {
          nextDueDate = DateTime(
            nextDueDate.year,
            nextDueDate.month + 1,
            nextDueDate.day,
          );
        }
        await updateReminder(reminder.copyWith(dueDate: nextDueDate));
        continue;
      }

      // Only create a notification for reminders inside the [0, 4] day window.
      if (days > Reminder.notificationWindowDays) continue;

      final dateKey = dateKeyFormatter.format(reminder.dueDate);
      final docId = '${reminder.id}_$dateKey';

      try {
        final existing = await notifCollection.doc(docId).get();
        if (existing.exists) continue; // already created for this window

        final title = _buildTitle(reminder.serviceName, days);
        final dueDateFormatted =
            DateFormat('MMM d, yyyy').format(reminder.dueDate);
        final body =
            'Your ${reminder.serviceName} of '
            '${reminder.amount.toStringAsFixed(2)} ${reminder.currency} '
            'is due on $dueDateFormatted.';

        await notifCollection.doc(docId).set({
          'title': title,
          'body': body,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'reminder',
          'reminderId': reminder.id,
        });

        AppLogger.debug('Created reminder notification: $docId');
      } on FirebaseException catch (e) {
        // Log and continue — a failed notification must not break the loop.
        AppLogger.error(
          'Error creating reminder notification for ${reminder.id}',
          error: e,
        );
      } catch (e) {
        AppLogger.error(
          'Unexpected error creating reminder notification for ${reminder.id}',
          error: e,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore.collection('users').doc(uid).collection('reminders');

  void _listen() {
    final uid = _userId;
    if (uid.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    _subscription = _collection(uid)
        .orderBy('dueDate')
        .snapshots()
        .map((snap) => snap.docs.map(Reminder.fromFirestore).toList())
        .listen(
          (reminders) {
            _reminders = reminders;
            _isLoading = false;
            _error = null;
            notifyListeners();
            // Generate notifications whenever the list updates.
            checkAndCreateReminderNotifications();
          },
          onError: (Object e) {
            AppLogger.error('Error streaming reminders', error: e);
            _isLoading = false;
            _error = 'Could not load reminders.';
            notifyListeners();
          },
        );
  }

  void _setLoading(bool value) {
    _isLoading = value;
    _error = null;
    notifyListeners();
  }

  void _setError(String message) {
    _isLoading = false;
    _error = message;
    notifyListeners();
  }

  static String _buildTitle(String serviceName, int daysUntil) {
    if (daysUntil == 0) return '⏰ $serviceName due TODAY';
    if (daysUntil == 1) return '⏰ $serviceName due TOMORROW';
    return '⏰ $serviceName due in $daysUntil days';
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
