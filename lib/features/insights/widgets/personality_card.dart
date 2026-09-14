import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/personality_analyzer.dart';
import '../../../models/expense.dart';

/// A visually striking card that displays the user's spending personality.
///
/// The card is generated from [expenses] (expected to be the current month's
/// expenses, already in the display currency) by [SpendingPersonalityAnalyzer].
/// If fewer than 5 expenses exist the widget returns [SizedBox.shrink].
class PersonalityCard extends StatelessWidget {
  final List<Expense> expenses;
  final double monthlyBudget;

  const PersonalityCard({
    super.key,
    required this.expenses,
    this.monthlyBudget = 0,
  });

  @override
  Widget build(BuildContext context) {
    final result = SpendingPersonalityAnalyzer.analyze(
      monthExpenses: expenses,
      monthlyBudget: monthlyBudget,
    );
    if (result == null) return const SizedBox.shrink();

    return _PersonalityCardContent(
      archetype: result.archetype,
      secondary: result.secondary,
      signals: result.signals,
    );
  }
}

class _PersonalityCardContent extends StatelessWidget {
  final SpendingPersonalityArchetype archetype;
  final SpendingPersonalityArchetype? secondary;
  final List<String> signals;

  const _PersonalityCardContent({
    required this.archetype,
    this.secondary,
    this.signals = const [],
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    // Soft tint of archetype color as a gradient background
    final gradient = LinearGradient(
      colors: [
        archetype.color.withOpacity(0.15),
        archetype.color.withOpacity(0.05),
        Colors.transparent,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: archetype.color.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: archetype.color.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label above the card
          Text(
            'Your Spending Profile',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: archetype.color,
            ),
          ),
          const SizedBox(height: 12),

          // Large emoji and name
          Row(
            children: [
              // Large centered emoji (shown left in the card)
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: archetype.color.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: archetype.color.withOpacity(0.4),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    archetype.emoji,
                    style: const TextStyle(fontSize: 36),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      archetype.name,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: archetype.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      archetype.tagline,
                      style: textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: dark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description
          Text(
            archetype.description,
            style: textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: dark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Secondary trait (only when a close runner-up exists)
          if (secondary != null) ...[
            Row(
              children: [
                Text(secondary!.emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Secondary trait: ${secondary!.name}',
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: dark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Data signals that drove this result
          if (signals.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: archetype.color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Based on your spending:',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: archetype.color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...signals.map(
                    (s) => _BulletPoint(text: s, color: archetype.color),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Divider
          Divider(
            color: archetype.color.withOpacity(0.3),
            thickness: 1,
          ),
          const SizedBox(height: 12),

          // Two columns: Strengths and Watch Out For
          Row(
            children: [
              // Strengths
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.thumb_up,
                          color: archetype.color,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Your Strengths',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: archetype.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...archetype.strengths.map((s) => _BulletPoint(text: s, color: archetype.color)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Watch Out For
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: archetype.color,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Watch Out For',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: archetype.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...archetype.watchouts.map((w) => _BulletPoint(text: w, color: archetype.color)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Updated monthly label
          Row(
            children: [
              Icon(
                Icons.schedule,
                size: 14,
                color: dark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Updated weekly',
                style: textTheme.labelSmall?.copyWith(
                  color: dark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Simple bullet point for strengths and watchouts.
class _BulletPoint extends StatelessWidget {
  final String text;
  final Color color;

  const _BulletPoint({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
