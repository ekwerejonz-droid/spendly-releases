import 'package:cloud_firestore/cloud_firestore.dart';

/// An admin-authored announcement surfaced to all users via the bell icon.
///
/// Documents live in the top-level `announcements` Firestore collection.
/// In production, write access should be restricted to admin/service accounts
/// via Firestore security rules; client code only reads.
class Announcement {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String type; // 'feature', 'bugfix', 'announcement'

  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.type,
  });

  // ---------------------------------------------------------------------------
  // Firestore serialisation
  // ---------------------------------------------------------------------------

  /// Deserialise a Firestore [DocumentSnapshot] into an [Announcement].
  ///
  /// Tolerates missing or wrong-typed fields (returns sensible defaults) so a
  /// malformed document never crashes the stream.
  factory Announcement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data();
    if (data == null || data is! Map<String, dynamic>) {
      return Announcement(
        id: doc.id,
        title: '',
        body: '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        type: 'announcement',
      );
    }
    return Announcement.fromMap({'id': doc.id, ...data});
  }

  factory Announcement.fromMap(Map<String, dynamic> map) {
    DateTime resolvedDate;
    final rawDate = map['createdAt'] ?? map['date'];
    if (rawDate is Timestamp) {
      resolvedDate = rawDate.toDate();
    } else if (rawDate is int) {
      resolvedDate = DateTime.fromMillisecondsSinceEpoch(rawDate);
    } else {
      resolvedDate = DateTime.fromMillisecondsSinceEpoch(0);
    }

    return Announcement(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? (map['message'] as String?) ?? '',
      createdAt: resolvedDate,
      type: (map['type'] as String?) ?? 'announcement',
    );
  }

  // Deprecated getters for backward compatibility with old code.
  String get message => body;
  DateTime get date => createdAt;
  String get icon => type;
  String? get version => null;

  @override
  String toString() => 'Announcement(id: $id, title: $title, type: $type)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Announcement &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
