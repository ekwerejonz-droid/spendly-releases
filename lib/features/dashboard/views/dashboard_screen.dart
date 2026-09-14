import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/dashboard_summary.dart';
import '../widgets/spending_chart.dart';
import '../../expenses/widgets/expense_item.dart';
import '../../../core/widgets/empty_state.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../widgets/daily_reminder_banner.dart';
import '../../autopilot/widgets/autopilot_card.dart';
import '../../budget/widgets/budget_progress_card.dart';
import '../../budget/viewmodels/monthly_budget_viewmodel.dart';
import '../../income/viewmodels/income_viewmodel.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // No AppBar here: MainNavigationWrapper owns the single app bar for every
    // tab. Rendering one here too is what produced a duplicate bell icon.
    return Scaffold(
      body: Consumer<DashboardViewModel>(
        builder: (context, viewModel, child) {
          final authViewModel = context.watch<AuthViewModel>();
          final currencyViewModel = context.watch<CurrencyViewModel>();

          // Wait for currency to sync before showing data. Without this, the
          // dashboard may show $0.00 because the conversion runs with stale/zero
          // rates before CurrencyViewModel has finished loading the user's saved
          // currency from Firestore. CurrencyViewModel caps this wait at 3
          // seconds internally, so this skeleton is only ever shown briefly —
          // a dashboard-shaped skeleton with a thin progress bar reads faster
          // to the user than a blank full-screen spinner.
          if (!currencyViewModel.isReady) {
            return const _DashboardSkeleton();
          }

          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final monthlyBudgetViewModel =
              context.watch<MonthlyBudgetViewModel>();

          // Wait for monthly budget to load before showing budget-dependent
          // sections. Without this, the dashboard may briefly show stale/wrong
          // budget figures from a previous session while the Firestore stream
          // is still fetching the current user's budget.
          if (monthlyBudgetViewModel.isLoading) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading budget...'),
                ],
              ),
            );
          }

          final symbol = CurrencyHelpers.symbolFor(
            currencyViewModel.selectedCurrency,
          );
          final displayName = authViewModel.currentUser?.displayName ?? 'there';
          // Over/under budget is vs the monthly limit (already converted),
          // not the sum of unused per-category budgets.
          final remainingBudget = monthlyBudgetViewModel.hasBudget
              ? monthlyBudgetViewModel.remaining
              : 0.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner lives outside the scroll view so it stays pinned below
              // the AppBar and doesn't scroll away.
              DailyReminderBanner(hasExpenseToday: viewModel.hasExpenseToday),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => viewModel.ensureDataLoaded(),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, $displayName!',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),
                        DashboardSummary(
                          monthlySpend: viewModel.monthlySpend,
                          remainingBudget: remainingBudget,
                          previousMonthSpend: viewModel.previousMonthSpend,
                          currencySymbol: symbol,
                          hasMonthlyBudget: monthlyBudgetViewModel.hasBudget,
                        ),
                        const _IncomeDashboardStrip(),
                        const SizedBox(height: 16),
                        // Monthly budget: progress when set, prompt when not.
                        // Each renders SizedBox.shrink() in the other state.
                        const BudgetProgressCard(),
                        const SetMonthlyBudgetPrompt(),
                        const SizedBox(height: 32),
                        // Autopilot: predictions once confidence >= 20,
                        // a loading placeholder below that.
                        const AutopilotCard(),
                        const SizedBox(height: 32),
                        _buildSectionHeader(context, 'Weekly Trends'),
                        const SizedBox(height: 16),
                        SpendingChart(weeklyTrend: viewModel.weeklyTrend()),
                        const SizedBox(height: 32),
                        _buildSectionHeader(context, 'Recent Expenses'),
                        const SizedBox(height: 16),
                        if (viewModel.expenses.isEmpty)
                          const EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'No expenses yet',
                            message:
                                'Tap the + button to add your first expense!',
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: viewModel.recentExpenses().length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final expense = viewModel.recentExpenses()[index];
                              return ExpenseItem(expense: expense);
                            },
                          ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

/// Dashboard-shaped placeholder shown while [CurrencyViewModel] is settling
/// the display currency. A thin [LinearProgressIndicator] pinned to the top
/// signals activity while the rest of the layout previews the page structure
/// so the app doesn't feel like it's stuck on a blank loading screen.
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final placeholderColor =
        Theme.of(context).colorScheme.surfaceContainerHighest;

    Widget block({double height = 16, double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: placeholderColor,
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LinearProgressIndicator(minHeight: 3),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                block(height: 24, width: 180),
                const SizedBox(height: 20),
                block(height: 100),
                const SizedBox(height: 16),
                block(height: 60),
                const SizedBox(height: 32),
                block(height: 20, width: 140),
                const SizedBox(height: 16),
                block(height: 140),
                const SizedBox(height: 32),
                block(height: 20, width: 160),
                const SizedBox(height: 16),
                block(height: 72),
                const SizedBox(height: 12),
                block(height: 72),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Income, remaining cash, and savings rate — hidden until income exists.
class _IncomeDashboardStrip extends StatelessWidget {
  const _IncomeDashboardStrip();

  @override
  Widget build(BuildContext context) {
    final incomeViewModel = context.watch<IncomeViewModel>();
    final currencyViewModel = context.watch<CurrencyViewModel>();

    final incomeTotal = incomeViewModel.monthlyTotalConverted(
      (amount, fromCurrency) =>
          currencyViewModel.convert(amount, from: fromCurrency),
    );
    if (incomeTotal <= 0) return const SizedBox.shrink();

    final monthlySpend = context.watch<DashboardViewModel>().monthlySpend;
    final remaining = incomeTotal - monthlySpend;
    final savingsRate = ((remaining / incomeTotal) * 100).clamp(0, 100);
    final symbol = CurrencyHelpers.symbolFor(
      currencyViewModel.selectedCurrency,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Income ${AppFormatters.formatCurrency(incomeTotal, symbol: symbol)} | '
            'Spent ${AppFormatters.formatCurrency(monthlySpend, symbol: symbol)} | '
            'Remaining ${AppFormatters.formatCurrency(remaining, symbol: symbol)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Saving ${savingsRate.toStringAsFixed(0)}% of income this month',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

/// Sign-out action for the app bar. Public so [MainNavigationWrapper] can place
/// it alongside the other actions — the app bar lives there, not on this screen.
class AnimatedSignOutButton extends StatefulWidget {
  const AnimatedSignOutButton({super.key});

  @override
  State<AnimatedSignOutButton> createState() => _AnimatedSignOutButtonState();
}

class _AnimatedSignOutButtonState extends State<AnimatedSignOutButton>
    with TickerProviderStateMixin {
  static const _tapDuration = Duration(milliseconds: 420);
  static const _glowDuration = Duration(milliseconds: 900);

  /// How long the attention-drawing pulse runs before settling. Roughly three
  /// in-and-out cycles, after which the glow fades out and stays quiet so it
  /// does not distract for the life of the screen.
  static const _pulseWindow = Duration(milliseconds: 900 * 6);

  late final AnimationController _glowController;
  late final AnimationController _tapController;

  late final Animation<double> _glow;
  late final Animation<double> _tapRotation;
  late final Animation<double> _tapFade;

  @override
  void initState() {
    super.initState();

    _glowController = AnimationController(vsync: this, duration: _glowDuration);

    _tapController = AnimationController(vsync: this, duration: _tapDuration);

    _glow = CurvedAnimation(parent: _glowController, curve: Curves.easeInOut);

    final tapCurve = CurvedAnimation(
      parent: _tapController,
      curve: Curves.easeOutCubic,
    );

    // A three-quarter turn as the icon fades back — reads as the icon
    // "spinning away" at the moment the session ends.
    _tapRotation = Tween<double>(begin: 0, end: 0.75).animate(tapCurve);
    _tapFade = Tween<double>(begin: 1, end: 0.15).animate(tapCurve);

    _glowController.repeat(reverse: true);

    // Stop drawing attention once the user has had a chance to notice it.
    Future.delayed(_pulseWindow, () {
      if (!mounted) return;
      _glowController.stop();
      _glowController.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    // Capture before any await so we never touch an unmounted context.
    final authViewModel = context.read<AuthViewModel>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign out of Spendly?'),
          content: const Text(
            'You will need to sign in again to view your expenses.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    // Let the icon spin and fade before the screen swaps out.
    await _tapController.forward(from: 0);

    if (!mounted) return;
    await authViewModel.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_glowController, _tapController]),
      builder: (context, child) {
        final glow = _glow.value;

        return Container(
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withOpacity(0.10 * glow),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.30 * glow),
                blurRadius: 8 + (10 * glow),
              ),
            ],
          ),
          child: child,
        );
      },
      child: IconButton(
        tooltip: 'Sign out',
        onPressed: _handleTap,
        icon: RotationTransition(
          turns: _tapRotation,
          child: FadeTransition(
            opacity: _tapFade,
            child: const Icon(Icons.logout_rounded),
          ),
        ),
      ),
    );
  }
}
