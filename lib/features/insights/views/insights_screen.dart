import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../../models/expense_category.dart';
import '../../budgets/viewmodels/budget_viewmodel.dart';
import '../../expenses/viewmodels/expense_viewmodel.dart';
import '../models/insight.dart';
import '../services/ai_analyzer.dart';
import '../widgets/mood_insights_card.dart';
import '../widgets/personality_card.dart';
import '../../time_machine/views/time_machine_screen.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  /// Titles of overspending alerts dismissed this session. Deliberately held
  /// in State (not persisted) so dismissals reset on app restart.
  final Set<String> _dismissedAlerts = {};

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseViewModel>().expenses;
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final budgetViewModel = context.watch<BudgetViewModel>();

    final symbol =
        CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency);

    // Budgets keyed by category so the analyzer can flag over/near-limit spend.
    final budgets = <ExpenseCategoryId, double>{
      for (final b in budgetViewModel.budgets)
        if (b.monthlyAmount > 0) b.categoryId: b.monthlyAmount,
    };

    // The user's base currency is needed so budget amounts (always stored in
    // the base currency) are correctly converted before comparison.
    final baseCurrency =
        context.watch<AuthViewModel>().currentUser?.baseCurrencyCode ?? 'USD';

    // Converter closure: converts each amount from its stored currency into
    // the active display currency, falling back to the raw amount when rates
    // have not loaded yet.
    double convert(double amount, String fromCurrency) =>
        currencyViewModel.convert(amount, from: fromCurrency);

    final insights = AIAnalyzer.generate(
      expenses,
      symbol: symbol,
      budgets: budgets,
      convert: convert,
      baseCurrency: baseCurrency,
    );
    final overspendingAlerts = AIAnalyzer.generateOverspendingAlerts(
      expenses,
      symbol: symbol,
      budgets: budgets,
      convert: convert,
      baseCurrency: baseCurrency,
    ).where((a) => !_dismissedAlerts.contains(a.title)).toList();
    final savingsOpportunities = AIAnalyzer.generateSavingsOpportunities(
      expenses,
      symbol: symbol,
      convert: convert,
    );
    final summary = AIAnalyzer.plainEnglishSummary(
      expenses,
      symbol: symbol,
      convert: convert,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overspending Alerts (top, hidden if none)
            if (overspendingAlerts.isNotEmpty) ...[
              Text(
                'Overspending Alerts',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...overspendingAlerts.map(
                (insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _OverspendingAlertCard(
                    insight: insight,
                    onDismiss: () {
                      setState(() {
                        _dismissedAlerts.add(insight.title);
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text(
              'Your Spending Profile',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            PersonalityCard(
              expenses: expenses,
              monthlyBudget: budgetViewModel.budgets
                  .where((b) => b.monthlyAmount > 0)
                  .fold(0, (sum, b) => sum + b.monthlyAmount),
            ),
            const SizedBox(height: 24),
            _SummaryCard(summary: summary),
            const SizedBox(height: 24),
            // Mood & Spending section - only shows when >=3 mood-tagged expenses
            MoodInsightsCard(expenses: expenses),
            const SizedBox(height: 24),
            if (savingsOpportunities.isNotEmpty) ...[
              Text(
                'Savings Opportunities',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...savingsOpportunities.map(
                (insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _InsightCard(insight: insight),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'AI Insights',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              insights.isEmpty
                  ? 'Insights appear once you start tracking.'
                  : '${insights.length} insights from your spending',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            if (insights.isEmpty)
              const _EmptyInsights()
            else
              ...insights.map(
                (insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _InsightCard(insight: insight),
                ),
              ),
            const SizedBox(height: 24),
            // Financial Time Machine button
            _TimeMachineButton(),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

/// An overspending alert card with a dismiss button for session-only dismissal.
class _OverspendingAlertCard extends StatelessWidget {
  final Insight insight;
  final VoidCallback onDismiss;

  const _OverspendingAlertCard({
    required this.insight,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final accent = insight.severity.color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(insight.icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  insight.message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: onDismiss,
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}

/// A button card that navigates to the Financial Time Machine screen.
class _TimeMachineButton extends StatelessWidget {
  const _TimeMachineButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const TimeMachineScreen(),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF6C63FF),
              Color(0xFF5A52D9),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.access_time_rounded, color: Colors.white),
            const SizedBox(width: 12),
            const Text(
              '⏳ Financial Time Machine',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String summary;

  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Your Spending Summary',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final Insight insight;

  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    final accent = insight.severity.color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(insight.icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  insight.message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyInsights extends StatelessWidget {
  const _EmptyInsights();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: Theme.of(context).disabledColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No insights yet',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Add a few expenses and your personalised insights will appear '
              'here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
