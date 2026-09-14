import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// Hide the older self-contained sign-out button so the animated app-bar icon
// set (which defines its own AnimatedSignOutButton) is unambiguous.
import '../../features/dashboard/views/dashboard_screen.dart'
    hide AnimatedSignOutButton;
import '../../features/expenses/views/expense_history_screen.dart';
import '../../features/expenses/views/add_edit_expense_screen.dart';
import '../../features/reminders/views/reminders_screen.dart';
import '../../features/income/views/income_screen.dart';
import '../../features/insights/views/insights_screen.dart';
import '../../features/profile/views/profile_screen.dart';
import '../../features/currency/widgets/fx_converter_sheet.dart';
import '../../features/notifications/viewmodels/notification_viewmodel.dart';
import '../../features/notifications/widgets/notification_panel.dart';
import '../../features/auth/viewmodels/auth_viewmodel.dart';
import '../theme/app_colors.dart';
import 'animated_app_bar_icons.dart';

class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({super.key});

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  int _currentIndex = 0;
  int _incomeTabCounter = 0;

  void _onTabChanged(int newIndex) {
    if (newIndex == _currentIndex) return;

    setState(() {
      // Incrementing the key forces IncomeScreen to rebuild so its
      // session-only currency selection resets each time we re-enter it.
      if (newIndex == 3) {
        _incomeTabCounter++;
      }
      _currentIndex = newIndex;
    });
  }

  /// Confirms then signs the user out. Preserves the previous behaviour; only
  /// the trigger widget's visual style changed.
  Future<void> _confirmSignOut(BuildContext context) async {
    final authViewModel = context.read<AuthViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
      ),
    );
    if (confirmed == true) {
      await authViewModel.signOut();
    }
  }

  // Static screens. Income is built inline in [build] so its ValueKey can
  // reference the instance counter — an instance field cannot be read from a
  // field initializer.
  static const List<Widget> _screens = [
    DashboardScreen(),
    ExpenseHistoryScreen(),
    RemindersScreen(),
    SizedBox.shrink(), // placeholder — index 3 is built inline (Income)
    InsightsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spendly'),
        actions: [
          // 1) Calculator icon (FX converter) — available on ALL tabs.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AnimatedCalculatorButton(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const FxConverterSheet(),
                );
              },
            ),
          ),
          // 2) Bell + 3) Logout only on the Home tab.
          if (_currentIndex == 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Consumer<NotificationViewModel>(
                builder: (context, notificationViewModel, _) =>
                    AnimatedNotificationButton(
                  unreadCount: notificationViewModel.unreadCount,
                  onTap: () => showNotificationPanel(context),
                ),
              ),
            ),
          if (_currentIndex == 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: AnimatedSignOutButton(
                onTap: () => _confirmSignOut(context),
              ),
            ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _screens[0],
          _screens[1],
          _screens[2],
          // Keyed so the session-only currency selection resets on re-entry.
          IncomeScreen(key: ValueKey(_incomeTabCounter)),
          _screens[4],
          _screens[5],
        ],
      ),
      floatingActionButton: SizedBox(
        width: 48,
        height: 48,
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddEditExpenseScreen(),
              ),
            );
          },
          backgroundColor: AppColors.primary,
          elevation: 4,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        height: 64,
        padding: EdgeInsets.zero,
        child: Row(
          // Symmetrical layout: 3 items left, FAB, 3 items right.
          // Each side has equal weight (2 each), so the notch stays centered.
          children: [
            _buildNavItem(
                Icons.grid_view_rounded, Icons.grid_view, 'Home', 0),
            _buildNavItem(Icons.history_rounded, Icons.history, 'History', 1),
            _buildNavItem(
                Icons.notifications_active_rounded,
                Icons.notifications_active,
                'Reminders',
                2),
            // Spacer for centered FAB
            const SizedBox(width: 56),
            _buildNavItem(
                Icons.account_balance_wallet_rounded,
                Icons.account_balance_wallet,
                'Income',
                3),
            _buildNavItem(
                Icons.lightbulb_outlined, Icons.lightbulb, 'Insights', 4),
            _buildNavItem(Icons.person_outline, Icons.person, 'Profile', 5),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
      IconData icon, IconData activeIcon, String label, int index) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? AppColors.primary : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: () => _onTabChanged(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSelected ? activeIcon : icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
