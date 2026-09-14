class AppUser {
  final String uid;
  final String email;

  /// Optional so accounts created before name capture keep working; those
  /// users fall back to their email prefix for display.
  final String firstName;
  final String lastName;

  final String baseCurrencyCode;
  final bool onboardingCompleted;
  final DateTime createdAt;

  /// Whether the user has temporarily disabled their account. Disabled users
  /// stay signed out of the app until they reactivate by signing back in; their
  /// data is preserved. Defaults to false for accounts created before this flag
  /// existed.
  final bool accountDisabled;

  /// When the account was disabled, or null if it is active.
  final DateTime? disabledAt;

  /// The moment retained data becomes eligible for permanent deletion —
  /// [disabledAt] plus [retentionWindow]. Null while the account is active.
  ///
  /// Disabling never deletes anything; this date is what the user is promised
  /// in the Terms of Service and is enforced by a separate backend cleanup
  /// job, not by the client.
  final DateTime? dataRetentionDeadline;

  /// How long a disabled account's data is kept before it may be purged.
  static const Duration retentionWindow = Duration(days: 60);

  const AppUser({
    required this.uid,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    required this.baseCurrencyCode,
    required this.onboardingCompleted,
    required this.createdAt,
    this.accountDisabled = false,
    this.disabledAt,
    this.dataRetentionDeadline,
  });

  /// Whole days left before a disabled account's data may be purged.
  ///
  /// Returns null for an active account, and 0 once the deadline has passed.
  int? get retentionDaysRemaining {
    final deadline = dataRetentionDeadline;
    if (!accountDisabled || deadline == null) return null;
    final remaining = deadline.difference(DateTime.now()).inDays;
    return remaining < 0 ? 0 : remaining;
  }

  /// "First Last", "First", or empty when no name has been saved.
  String get fullName => [firstName, lastName]
      .where((part) => part.trim().isNotEmpty)
      .join(' ')
      .trim();

  bool get hasName => fullName.isNotEmpty;

  /// The name to greet the user by: their first name when known, otherwise the
  /// part of their email before the '@'.
  String get displayName {
    if (firstName.trim().isNotEmpty) return firstName.trim();
    if (lastName.trim().isNotEmpty) return lastName.trim();
    final prefix = email.split('@').first;
    return prefix.isNotEmpty ? prefix : 'there';
  }

  /// Returns a copy with the given fields replaced.
  ///
  /// [clearDisabledAt] and [clearDataRetentionDeadline] reset those nullable
  /// fields back to null — passing null for the value itself cannot express
  /// "clear this" under the `??` idiom, and reactivation must clear both.
  AppUser copyWith({
    String? uid,
    String? email,
    String? firstName,
    String? lastName,
    String? baseCurrencyCode,
    bool? onboardingCompleted,
    DateTime? createdAt,
    bool? accountDisabled,
    DateTime? disabledAt,
    DateTime? dataRetentionDeadline,
    bool clearDisabledAt = false,
    bool clearDataRetentionDeadline = false,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      createdAt: createdAt ?? this.createdAt,
      accountDisabled: accountDisabled ?? this.accountDisabled,
      disabledAt: clearDisabledAt ? null : (disabledAt ?? this.disabledAt),
      dataRetentionDeadline: clearDataRetentionDeadline
          ? null
          : (dataRetentionDeadline ?? this.dataRetentionDeadline),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'baseCurrencyCode': baseCurrencyCode,
      'onboardingCompleted': onboardingCompleted,
      'createdAtEpochMs': createdAt.millisecondsSinceEpoch,
      'accountDisabled': accountDisabled,
      // Written explicitly as null when cleared, so a reactivation actually
      // removes the stale deadline from the stored document.
      'disabledAtEpochMs': disabledAt?.millisecondsSinceEpoch,
      'dataRetentionDeadlineEpochMs':
          dataRetentionDeadline?.millisecondsSinceEpoch,
    };
  }

  static AppUser fromMap(Map<String, dynamic> map) {
    final createdAtEpochMs =
        (map['createdAtEpochMs'] as num?)?.toInt() ?? 0;

    return AppUser(
      uid: (map['uid'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      // Absent for users created before names were captured.
      firstName: (map['firstName'] as String?) ?? '',
      lastName: (map['lastName'] as String?) ?? '',
      baseCurrencyCode: (map['baseCurrencyCode'] as String?) ?? 'USD',
      onboardingCompleted: (map['onboardingCompleted'] as bool?) ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtEpochMs),
      // Absent for accounts created before the disable feature shipped.
      accountDisabled: (map['accountDisabled'] as bool?) ?? false,
      disabledAt: _epochOrNull(map['disabledAtEpochMs']),
      dataRetentionDeadline:
          _epochOrNull(map['dataRetentionDeadlineEpochMs']),
    );
  }

  static DateTime? _epochOrNull(Object? value) {
    final ms = (value as num?)?.toInt();
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}
