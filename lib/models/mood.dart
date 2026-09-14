/// The emotional context a user can optionally attach to an expense.
///
/// Stored on [Expense] as a nullable string key (see [Mood.key]). Keeping the
/// canonical list here means the model, the picker, and the insights all agree
/// on the same six moods and their presentation.
enum Mood {
  happy,
  stressed,
  bored,
  celebratory,
  sad,
  neutral,
}

extension MoodX on Mood {
  /// Stable persistence key. Never localise or reorder — it is written to
  /// storage and Firestore.
  String get key => switch (this) {
        Mood.happy => 'happy',
        Mood.stressed => 'stressed',
        Mood.bored => 'bored',
        Mood.celebratory => 'celebratory',
        Mood.sad => 'sad',
        Mood.neutral => 'neutral',
      };

  /// Emoji shown in the picker, on expense rows, and in mood insights.
  String get emoji => switch (this) {
        Mood.happy => '😊',
        Mood.stressed => '😰',
        Mood.bored => '😴',
        Mood.celebratory => '🎉',
        Mood.sad => '😢',
        Mood.neutral => '😐',
      };

  /// Human-readable label.
  String get label => switch (this) {
        Mood.happy => 'Happy',
        Mood.stressed => 'Stressed',
        Mood.bored => 'Bored',
        Mood.celebratory => 'Celebratory',
        Mood.sad => 'Sad',
        Mood.neutral => 'Neutral',
      };

  /// Parses a stored key back into a [Mood]. Returns null for null, empty, or
  /// unrecognised values so legacy/foreign data degrades gracefully.
  static Mood? fromKey(String? value) {
    if (value == null || value.isEmpty) return null;
    return switch (value) {
      'happy' => Mood.happy,
      'stressed' => Mood.stressed,
      'bored' => Mood.bored,
      'celebratory' => Mood.celebratory,
      'sad' => Mood.sad,
      'neutral' => Mood.neutral,
      _ => null,
    };
  }
}

/// All moods in display order, for building selectors.
const List<Mood> allMoods = Mood.values;
