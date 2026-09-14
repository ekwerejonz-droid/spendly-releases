extension DateTimeHelpers on DateTime {
  DateTime get startOfMonth {
    return DateTime(year, month, 1);
  }

  DateTime get endOfMonth {
    return DateTime(year, month + 1, 0, 23, 59, 59);
  }

  /// Number of days in this month (used for calculating spending consistency).
  int get daysInMonth {
    return DateTime(year, month + 1, 0).day;
  }

  DateTime get startOfWeek {
    final daysToSubtract = weekday - DateTime.monday;
    return subtract(Duration(days: daysToSubtract));
  }

  DateTime get endOfWeek {
    final daysToAdd = DateTime.sunday - weekday;
    return add(Duration(days: daysToAdd));
  }

  DateTime get startOfYear {
    return DateTime(year, 1, 1);
  }

  DateTime get endOfYear {
    return DateTime(year, 12, 31, 23, 59, 59);
  }

  bool get isWeekend {
    return weekday == DateTime.saturday || weekday == DateTime.sunday;
  }

  DateTime previousMonth() {
    if (month == 1) {
      return DateTime(year - 1, 12);
    }
    return DateTime(year, month - 1);
  }

  DateTime nextMonth() {
    if (month == 12) {
      return DateTime(year + 1, 1);
    }
    return DateTime(year, month + 1);
  }

  Map<String, dynamic> get monthAndYear {
    return {'month': month, 'year': year};
  }

  static Map<String, dynamic> get currentMonth {
    final now = DateTime.now();
    return {'month': now.month, 'year': now.year};
  }
}
