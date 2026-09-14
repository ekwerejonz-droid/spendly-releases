import 'package:cloud_firestore/cloud_firestore.dart';

/// A recurring subscription/bill reminder owned by a single user.
///
/// Documents live under `users/{uid}/reminders/{reminderId}`. The reminder
/// itself carries no notification state — notifications are materialised
/// separately into `users/{uid}/reminder_notifications` so the bell can read
/// them without re-deriving due dates on every render.
class Reminder {
  final String id;
  final String userId;
  final String serviceName;

  /// Emoji shown in the reminder card's leading circle (e.g. '🎬').
  final String serviceIcon;

  final double amount;
  final String currency;
  final DateTime dueDate;
  final bool isActive;

  /// Currently only 'monthly'. Kept as a string so additional cadences can be
  /// added without a migration.
  final String recurrenceType;

  final DateTime createdAt;

  const Reminder({
    required this.id,
    required this.userId,
    required this.serviceName,
    required this.serviceIcon,
    required this.amount,
    required this.currency,
    required this.dueDate,
    required this.isActive,
    this.recurrenceType = 'monthly',
    required this.createdAt,
  });

  // ---------------------------------------------------------------------------
  // Derived state
  // ---------------------------------------------------------------------------

  /// Whole days from the start of today until the start of [dueDate].
  ///
  /// Both sides are truncated to midnight so a reminder due later today reads
  /// as 0 ("due today") rather than as a negative fraction of a day.
  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return due.difference(today).inDays;
  }

  bool get isOverdue => daysUntilDue < 0;

  bool get isDueToday => daysUntilDue == 0;

  bool get isDueTomorrow => daysUntilDue == 1;

  /// True while the reminder sits inside the 4-day notification window.
  bool get isWithinNotificationWindow {
    final days = daysUntilDue;
    return days >= 0 && days <= notificationWindowDays;
  }

  /// How many days before the due date a notification is generated.
  static const int notificationWindowDays = 4;

  // ---------------------------------------------------------------------------
  // Copying
  // ---------------------------------------------------------------------------

  Reminder copyWith({
    String? id,
    String? userId,
    String? serviceName,
    String? serviceIcon,
    double? amount,
    String? currency,
    DateTime? dueDate,
    bool? isActive,
    String? recurrenceType,
    DateTime? createdAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      serviceName: serviceName ?? this.serviceName,
      serviceIcon: serviceIcon ?? this.serviceIcon,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      dueDate: dueDate ?? this.dueDate,
      isActive: isActive ?? this.isActive,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ---------------------------------------------------------------------------
  // Firestore serialisation
  // ---------------------------------------------------------------------------

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'serviceName': serviceName,
      'serviceIcon': serviceIcon,
      'amount': amount,
      'currency': currency,
      'dueDate': Timestamp.fromDate(dueDate),
      'isActive': isActive,
      'recurrenceType': recurrenceType,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Deserialise a Firestore document.
  ///
  /// Every field is read defensively: a malformed document yields a usable
  /// reminder with defaults rather than throwing and killing the whole stream.
  factory Reminder.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Reminder(
      id: (map['id'] as String?) ?? docId ?? '',
      userId: (map['userId'] as String?) ?? '',
      serviceName: (map['serviceName'] as String?) ?? '',
      serviceIcon: (map['serviceIcon'] as String?) ?? '🔔',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'USD',
      dueDate: _parseDate(map['dueDate']) ?? DateTime.now(),
      isActive: (map['isActive'] as bool?) ?? true,
      recurrenceType: (map['recurrenceType'] as String?) ?? 'monthly',
      createdAt:
          _parseDate(map['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  factory Reminder.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data();
    if (data is! Map<String, dynamic>) {
      return Reminder(
        id: doc.id,
        userId: '',
        serviceName: '',
        serviceIcon: '🔔',
        amount: 0,
        currency: 'USD',
        dueDate: DateTime.now(),
        isActive: false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
    }
    return Reminder.fromMap(data, docId: doc.id);
  }

  /// Accepts the shapes Firestore can hand back for a date: a [Timestamp], an
  /// epoch-millisecond int, or an ISO-8601 string. Returns null for anything
  /// else (including a pending serverTimestamp, which arrives as null).
  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  @override
  String toString() =>
      'Reminder(id: $id, serviceName: $serviceName, dueDate: $dueDate, '
      'isActive: $isActive)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reminder && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// One entry in the quick-select service grid on the add/edit sheet.
class ReminderService {
  final String name;
  final String icon;

  const ReminderService(this.name, this.icon);
}

/// Services offered in the add/edit sheet's quick-select grid.
///
/// 'Custom' is last and intentionally leaves the name field for the user to
/// fill in themselves.
const List<ReminderService> reminderServicePresets = [
  ReminderService('Netflix', '🎬'),
  ReminderService('Amazon Prime', '📦'),
  ReminderService('Spotify', '🎵'),
  ReminderService('YouTube Premium', '▶️'),
  ReminderService('Apple Music', '🎵'),
  ReminderService('DSTV', '📺'),
  ReminderService('GOtv', '📺'),
  ReminderService('Showmax', '🎥'),
  ReminderService('StarTimes', '📡'),
  ReminderService('Canal+', '📺'),
  ReminderService('MTN', '📱'),
  ReminderService('Airtel', '📱'),
  ReminderService('Glo', '📱'),
  ReminderService('9mobile', '📱'),
  ReminderService('Electricity', '⚡'),
  ReminderService('Microsoft 365', '💼'),
  ReminderService('Adobe', '🎨'),
  ReminderService('Canva', '🎨'),
  ReminderService('iCloud', '☁️'),
  ReminderService('Google One', '☁️'),
  ReminderService('Dropbox', '☁️'),
  ReminderService('LinkedIn Premium', '💼'),
  ReminderService('WhatsApp Business', '📲'),
  // Streaming & Entertainment
  ReminderService('Disney+', '🎬'),
  ReminderService('HBO Max', '🎬'),
  ReminderService('Apple TV+', '📺'),
  ReminderService('Hulu', '🎬'),
  ReminderService('Paramount+', '📺'),
  ReminderService('Crunchyroll', '🎌'),
  ReminderService('Twitch', '🎮'),
  // Music
  ReminderService('Tidal', '🎵'),
  ReminderService('Deezer', '🎵'),
  ReminderService('SoundCloud', '🎵'),
  ReminderService('Boomplay', '🎵'),
  // Gaming
  ReminderService('Xbox Game Pass', '🎮'),
  ReminderService('PlayStation Plus', '🎮'),
  ReminderService('Nintendo Switch Online', '🎮'),
  ReminderService('Steam', '🎮'),
  // Productivity & Cloud
  ReminderService('Notion', '📝'),
  ReminderService('Slack', '💼'),
  ReminderService('Zoom', '📹'),
  ReminderService('Grammarly', '✍️'),
  ReminderService('LastPass', '🔐'),
  ReminderService('NordVPN', '🔐'),
  ReminderService('ExpressVPN', '🔐'),
  // Finance
  ReminderService('Paystack', '💳'),
  ReminderService('Flutterwave', '💳'),
  ReminderService('QuickBooks', '💼'),
  ReminderService('Xero', '💼'),
  // Health & Fitness
  ReminderService('Calm', '🧘'),
  ReminderService('Headspace', '🧘'),
  ReminderService('MyFitnessPal', '💪'),
  ReminderService('Duolingo', '📚'),
  // ── AI ASSISTANTS ──
  ReminderService('ChatGPT', '🤖'),
  ReminderService('Claude', '🧠'),
  ReminderService('Gemini', '♊'),
  ReminderService('Copilot', '🪟'),
  ReminderService('Grok', '𝕏'),
  ReminderService('Perplexity', '🔍'),
  ReminderService('Kimi', '🌙'),
  ReminderService('DeepSeek', '🐋'),
  ReminderService('Mistral', '💫'),
  ReminderService('Poe', '💬'),
  ReminderService('Meta AI', '🔵'),
  // ── AI IMAGE & VIDEO ──
  ReminderService('Midjourney', '🎨'),
  ReminderService('Adobe Firefly', '🔥'),
  ReminderService('Runway', '🎬'),
  ReminderService('DALL-E', '🖼️'),
  // ── AI AUDIO ──
  ReminderService('ElevenLabs', '🎙️'),
  ReminderService('Suno', '🎵'),
  // ── AI WRITING ──
  ReminderService('Jasper', '✍️'),
  ReminderService('Writesonic', '✏️'),
  ReminderService('Copy.ai', '📝'),
  // ── AI CODING ──
  ReminderService('GitHub Copilot', '👾'),
  ReminderService('Cursor', '💻'),
  ReminderService('Tabnine', '⌨️'),
  // Custom stays last so its blank-name behaviour is predictable.
  ReminderService('Custom', '➕'),
];
