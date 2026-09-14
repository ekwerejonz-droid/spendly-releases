import '../../models/announcement.dart';

/// Repository interface for reading announcements and tracking per-user read state.
abstract class INotificationRepository {
  /// Watch all announcements, ordered from newest to oldest.
  Stream<List<Announcement>> watchAnnouncements();

  /// Watch the set of announcement IDs that the user has marked as read.
  ///
  /// The returned stream emits a `Set<String>` of announcement ids. Presence of
  /// an id in the set means the user has read that announcement.
  Stream<Set<String>> watchReadIds(String uid);

  /// Mark a single announcement as read for the user.
  Future<void> markAsRead(String uid, String announcementId);

  /// Mark multiple announcements as read for the user.
  ///
  /// Only the provided announcement ids are affected. To mark all unread as
  /// read, pass the list of unread announcement ids.
  Future<void> markAllAsRead(String uid, Iterable<String> announcementIds);

  /// Ensure every announcement shipped with the app exists in Firestore.
  ///
  /// Safe to call on every launch: each seed is checked individually and only
  /// created when its document is missing, so existing announcements (including
  /// ones edited in the Firebase console) are never overwritten.
  Future<void> seedAnnouncements();
}
