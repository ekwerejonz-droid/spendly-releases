import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// The tone of an insight, which drives its icon tint and accent color.
enum InsightSeverity {
  /// Good news — under budget, spending down, savings opportunity realised.
  positive,

  /// Neutral, informational observation.
  info,

  /// Something to keep an eye on — spending up, weekend-heavy, etc.
  warning,

  /// Needs attention now — over budget, unusually large single expense.
  alert,
}

extension InsightSeverityStyle on InsightSeverity {
  Color get color => switch (this) {
        InsightSeverity.positive => AppColors.success,
        InsightSeverity.info => AppColors.primary,
        InsightSeverity.warning => AppColors.warning,
        InsightSeverity.alert => AppColors.error,
      };
}

/// The type of insight generated.
enum InsightType {
  general,
  savingsOpportunity,
  overspendingAlert,
}

/// A single, self-contained spending insight rendered as a card.
class Insight {
  final IconData icon;
  final String title;
  final String message;
  final InsightSeverity severity;
  final InsightType type;

  const Insight({
    required this.icon,
    required this.title,
    required this.message,
    this.severity = InsightSeverity.info,
    this.type = InsightType.general,
  });
}
