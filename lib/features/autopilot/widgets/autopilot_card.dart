import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/expense_predictor.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../features/expenses/viewmodels/expense_viewmodel.dart';
import '../views/forecast_screen.dart';

// Premium fintech colors for autopilot card
const _autopilotBgStart = Color(0xFF1A1025);
const _autopilotBgEnd = Color(0xFF0D1F2C);
const _autopilotPurple = Color(0xFF7C4DFF);
const _autopilotTeal = Color(0xFF18FFFF);

/// Dashboard card showing today's expense prediction with an AI autopilot theme.
///
/// Only renders when confidence > 30 (sufficient history). Shows predicted
/// amount, confidence bar, top 2 categories, and a high-spend warning banner
/// when the next 3 days are historically expensive.
class AutopilotCard extends StatelessWidget {
  const AutopilotCard({super.key});

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseViewModel>().expenses;
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final symbol = CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    // Build predictor and analyze
    final predictor = ExpensePredictor(
      convert: (amount, from) => currencyViewModel.convert(amount, from: from),
    );
    predictor.analyzePastPatterns(expenses);

    final bool hasData = predictor.hasEnoughData;
    final TodayPrediction? prediction =
        hasData ? predictor.predictToday(expenses) : null;
    // Show real predictions at confidence >= 20; placeholder below that.
    final bool hasConfidence = prediction != null && prediction.confidenceScore >= 20;
    final showWarning = hasConfidence && predictor.detectHighSpendWarning();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ForecastScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_autopilotBgStart, _autopilotBgEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _autopilotPurple.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: _autopilotPurple.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Animated icon + Title + AI Badge
            Row(
              children: [
                const _AutopilotIcon(),
                const SizedBox(width: 10),
                Text(
                  'Expense Autopilot',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkTextPrimary
                            : const Color(0xFF1A1A2E),
                      ),
                ),
                const Spacer(),
                const _AIBadge(),
              ],
            ),
            const SizedBox(height: 10),

            if (!hasConfidence) ...[
              Text(
                'AI predictions loading...',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'Add expenses across a few days to unlock AI spending predictions.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
            ] else ...[
              // Prediction amount, sized to read as the headline figure
              // without the display-scale bulk.
              Text(
                AppFormatters.formatCurrency(
                  prediction.predictedAmount,
                  symbol: symbol,
                ),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _autopilotTeal,
                      height: 1.1,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'Today\'s predicted spend',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 10),

              // Straight confidence bar with tiered label.
              _ConfidenceBar(
                confidenceScore: prediction.confidenceScore,
              ),

              // Predicted categories
              if (prediction.predictedCategories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: prediction.predictedCategories.take(2).map((cat) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: cat.color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cat.icon, size: 12, color: cat.color),
                          const SizedBox(width: 4),
                          Text(
                            cat.label,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: cat.color,
                                ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],

              // High spend warning banner
              if (showWarning) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.warning,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Historically high spend period ahead',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],

            // View Forecast link
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'View Forecast',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: _autopilotTeal,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: _autopilotTeal,
                  size: 14,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated robot icon for the autopilot card.
class _AutopilotIcon extends StatefulWidget {
  const _AutopilotIcon();

  @override
  State<_AutopilotIcon> createState() => _AutopilotIconState();
}

class _AutopilotIconState extends State<_AutopilotIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulse = Tween<double>(begin: 0.8, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulse.value,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_autopilotPurple, _autopilotTeal],
              ),
              borderRadius: BorderRadius.circular(9),
              boxShadow: [
                BoxShadow(
                  color: _autopilotPurple.withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
        );
      },
    );
  }
}

/// AI badge for the autopilot card.
class _AIBadge extends StatelessWidget {
  const _AIBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_autopilotPurple, _autopilotTeal],
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'AI',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Straight horizontal confidence indicator with a tiered plain-English
/// label, so the percentage reads as a judgement the user can act on.
class _ConfidenceBar extends StatelessWidget {
  final int confidenceScore;

  const _ConfidenceBar({required this.confidenceScore});

  @override
  Widget build(BuildContext context) {
    final confidence = (confidenceScore.clamp(0, 100) / 100.0);

    final confidenceLabel = switch (confidenceScore) {
      <= 40 => 'Low confidence',
      <= 65 => 'Moderate confidence',
      <= 80 => 'Good confidence',
      _ => 'High confidence',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Confidence',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
            Text(
              '$confidenceScore%',
              style: const TextStyle(
                color: Color(0xFF00D4AA),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          confidenceLabel,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: confidence,
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            valueColor: const AlwaysStoppedAnimation<Color>(
              Color(0xFF6C47FF),
            ),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

