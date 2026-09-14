import 'dart:async';
import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../../domain/repositories/i_notification_repository.dart';
import '../../../models/announcement.dart';

class NotificationViewModel extends ChangeNotifier {
  final INotificationRepository _repository;
  final FirebaseFirestore _firestore;
  String _userId;

  // Global announcements (seeded + admin-authored)
  List<Announcement> _announcements = [];

  // Reminder-derived notifications from users/{uid}/reminder_notifications
  List<Announcement> _reminderNotifications = [];

  // Unified read tracking for announcements (separate read_announcements doc)
  Set<String> _readIds = {};

  // Reminder notification docs track read state via their own isRead field;
  // we mirror the ids that are already read here for a uniform unread count.
  Set<String> _readReminderIds = {};

  bool _isLoading = true;
  String? _error;

  StreamSubscription<List<Announcement>>? _announcementsSubscription;
  StreamSubscription<Set<String>>? _readIdsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _reminderNotifSubscription;

  NotificationViewModel({
    required INotificationRepository repository,
    required FirebaseFirestore firestore,
    required String userId,
  })  : _repository = repository,
        _firestore = firestore,
        _userId = userId {
    if (_userId.isNotEmpty) {
      _maybeSeedAnnouncements();
      _subscribe();
    }
  }

  /// Update the user id when auth state changes.
  ///
  /// Called by the [ChangeNotifierProxyProvider] in main.dart whenever the
  /// signed-in user changes. Tears down old subscriptions and sets up new ones
  /// for the new uid.
  void updateUserId(String newUserId) {
    if (newUserId == _userId) return;

    _announcementsSubscription?.cancel();
    _readIdsSubscription?.cancel();
    _reminderNotifSubscription?.cancel();

    _announcements = [];
    _reminderNotifications = [];
    _readIds = {};
    _readReminderIds = {};
    _isLoading = true;
    _userId = newUserId;

    notifyListeners();

    if (_userId.isNotEmpty) {
      _maybeSeedAnnouncements();
      _subscribe();
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  /// All notifications (announcements + reminder-derived), newest first.
  List<Announcement> get announcements {
    final merged = [..._announcements, ..._reminderNotifications];
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return UnmodifiableListView(merged);
  }

  Set<String> get readIds =>
      UnmodifiableSetView({..._readIds, ..._readReminderIds});

  bool get isLoading => _isLoading;

  String? get error => _error;

  int get unreadCount {
    final unreadAnnouncements =
        _announcements.where((a) => !_readIds.contains(a.id)).length;
    final unreadReminders =
        _reminderNotifications.where((r) => !_readReminderIds.contains(r.id)).length;
    return unreadAnnouncements + unreadReminders;
  }

  bool isRead(String id) =>
      _readIds.contains(id) || _readReminderIds.contains(id);

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void dispose() {
    _announcementsSubscription?.cancel();
    _readIdsSubscription?.cancel();
    _reminderNotifSubscription?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> markAsRead(String announcementId) async {
    if (announcementId.isEmpty) return;

    // Determine whether this is a reminder notification or a global announcement.
    final isReminder = _reminderNotifications.any((r) => r.id == announcementId);

    if (isReminder) {
      // Optimistic update
      _readReminderIds = {..._readReminderIds, announcementId};
      notifyListeners();

      try {
        await _firestore
            .collection('users')
            .doc(_userId)
            .collection('reminder_notifications')
            .doc(announcementId)
            .update({'isRead': true});
      } on Exception catch (e) {
        AppLogger.error('Error marking reminder notification as read', error: e);
        _readReminderIds = {..._readReminderIds}..remove(announcementId);
        notifyListeners();
      }
    } else {
      // Optimistic update
      _readIds = {..._readIds, announcementId};
      notifyListeners();

      try {
        await _repository.markAsRead(_userId, announcementId);
      } on Exception catch (e) {
        AppLogger.error('Error marking announcement as read', error: e);
        _readIds = {..._readIds}..remove(announcementId);
        notifyListeners();
      }
    }
  }

  Future<void> markAllAsRead() async {
    final unreadAnnouncementIds = _announcements
        .where((a) => !_readIds.contains(a.id))
        .map((a) => a.id)
        .toList();

    final unreadReminderIds = _reminderNotifications
        .where((r) => !_readReminderIds.contains(r.id))
        .map((r) => r.id)
        .toList();

    if (unreadAnnouncementIds.isEmpty && unreadReminderIds.isEmpty) return;

    // Optimistic update
    _readIds = {..._readIds, ...unreadAnnouncementIds};
    _readReminderIds = {..._readReminderIds, ...unreadReminderIds};
    notifyListeners();

    // Mark global announcements
    if (unreadAnnouncementIds.isNotEmpty) {
      try {
        await _repository.markAllAsRead(_userId, unreadAnnouncementIds);
      } on Exception catch (e) {
        AppLogger.error('Error marking all announcements as read', error: e);
        _readIds = {..._readIds}..removeAll(unreadAnnouncementIds);
        notifyListeners();
      }
    }

    // Mark reminder notifications via Firestore batch
    if (unreadReminderIds.isNotEmpty) {
      try {
        final batch = _firestore.batch();
        final notifCol = _firestore
            .collection('users')
            .doc(_userId)
            .collection('reminder_notifications');
        for (final id in unreadReminderIds) {
          batch.update(notifCol.doc(id), {'isRead': true});
        }
        await batch.commit();
      } on Exception catch (e) {
        AppLogger.error('Error marking reminder notifications as read', error: e);
        _readReminderIds = {..._readReminderIds}..removeAll(unreadReminderIds);
        notifyListeners();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Private
  // ---------------------------------------------------------------------------

  void _maybeSeedAnnouncements() {
    if (FirebaseAuth.instance.currentUser == null) return;
    unawaited(_repository.seedAnnouncements());
  }

  void _subscribe() {
    _announcementsSubscription = _repository.watchAnnouncements().listen(
      _onAnnouncementsChanged,
      onError: _onAnnouncementsError,
    );

    _readIdsSubscription = _repository
        .watchReadIds(_userId)
        .listen(_onReadIdsChanged, onError: _onReadIdsError);

    if (_userId.isNotEmpty) {
      _subscribeReminderNotifications();
    }
  }

  void _subscribeReminderNotifications() {
    _reminderNotifSubscription?.cancel();

    _reminderNotifSubscription = _firestore
        .collection('users')
        .doc(_userId)
        .collection('reminder_notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _reminderNotifications = snap.docs.map((doc) {
              final data = doc.data();
              return Announcement.fromMap({
                'id': doc.id,
                'title': data['title'] ?? '',
                'body': data['body'] ?? '',
                'type': data['type'] ?? 'reminder',
                'createdAt': data['createdAt'],
              });
            }).toList();

            // Mirror read state from the docs' isRead field
            _readReminderIds = snap.docs
                .where((doc) => doc.data()['isRead'] == true)
                .map((doc) => doc.id)
                .toSet();

            notifyListeners();
          },
          onError: (Object e) {
            // Non-fatal — bell still shows global announcements.
            AppLogger.error('Error loading reminder notifications', error: e);
          },
        );
  }

  void _onAnnouncementsChanged(List<Announcement> announcements) {
    _announcements = announcements;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  void _onAnnouncementsError(Object error) {
    AppLogger.error('Error loading announcements', error: error);
    _announcements = [];
    _isLoading = false;
    _error = 'Could not load announcements.';
    notifyListeners();
  }

  void _onReadIdsChanged(Set<String> readIds) {
    _readIds = readIds;
    notifyListeners();
  }

  void _onReadIdsError(Object error) {
    AppLogger.error('Error loading notification read state', error: error);
    _readIds = {};
    notifyListeners();
  }
}
