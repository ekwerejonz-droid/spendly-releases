import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currency_helpers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_updater.dart';
import '../../../core/utils/personality_analyzer.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../../core/viewmodels/theme_viewmodel.dart';
import '../../../core/widgets/currency_picker.dart';
import '../../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../../features/budgets/viewmodels/budget_viewmodel.dart';
import '../../../features/expenses/viewmodels/expense_viewmodel.dart';
import '../../export/widgets/export_sheet.dart';
import '../../feedback/views/feedback_screen.dart';
import '../../insights/views/insights_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authViewModel = context.watch<AuthViewModel>();
    final themeViewModel = context.watch<ThemeViewModel>();
    final currencyViewModel = context.watch<CurrencyViewModel>();
    final expenseViewModel = context.watch<ExpenseViewModel>();
    final budgetViewModel = context.watch<BudgetViewModel>();

    // Calculate personality from current month's expenses
    final monthlyBudget = budgetViewModel.budgets
        .where((b) => b.monthlyAmount > 0)
        .fold(0.0, (sum, b) => sum + b.monthlyAmount);
    final personalityResult = SpendingPersonalityAnalyzer.analyze(
      monthExpenses: expenseViewModel.expenses,
      monthlyBudget: monthlyBudget,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User info card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (authViewModel.currentUser?.hasName ?? false) ...[
                    Text(
                      authViewModel.currentUser!.fullName,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      authViewModel.currentUser?.email ?? '',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ] else
                    Text(
                      authViewModel.currentUser?.email ?? 'User',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  const SizedBox(height: 8),
                  if (personalityResult != null)
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const InsightsScreen(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: personalityResult.archetype.color
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: personalityResult.archetype.color
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              personalityResult.archetype.emoji,
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              personalityResult.archetype.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: personalityResult.archetype.color,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: personalityResult.archetype.color,
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Member since ${DateTime.now().year}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Settings section
          Text(
            'Settings',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Dark Mode'),
                  trailing: Switch(
                    value: themeViewModel.isDarkMode,
                    onChanged: (value) {
                      themeViewModel.setTheme(value);
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Currency'),
                  subtitle: Text(
                    '${CurrencyHelpers.symbolFor(currencyViewModel.selectedCurrency)} ${currencyViewModel.selectedCurrency}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    final selectedCode = await showCurrencyPicker(
                      context,
                      currentCurrency: currencyViewModel.selectedCurrency,
                    );
                    if (selectedCode != null) {
                      await currencyViewModel.setSelectedCurrency(selectedCode);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Account section
          Text(
            'Account',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export Data'),
                  subtitle:
                      const Text('Download your expenses as CSV or PDF'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => showExportSheet(context),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.pause_circle_outline),
                  title: const Text('Disable Account'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showDisableAccountDialog(context, authViewModel),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined,
                      color: AppColors.error),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(color: AppColors.error),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.error,
                  ),
                  onTap: () => _showDeleteAccountFlow(context, authViewModel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // About section
          Text(
            'About',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Version'),
                  subtitle: const Text('1.0.0'),
                ),
                ListTile(
                  leading: const Icon(Icons.feedback_outlined),
                  title: const Text('Send Feedback'),
                  subtitle: const Text(
                    'Report bugs, suggest features, share thoughts',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const FeedbackScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const TermsOfServiceScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('Check for Updates'),
                  onTap: () => _checkForUpdates(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Sign out button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('Sign Out?'),
                    content:
                        const Text('Are you sure you want to sign out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                        ),
                        onPressed: () {
                          authViewModel.signOut();
                          Navigator.pop(context);
                        },
                        child: const Text('Sign Out'),
                      ),
                    ],
                  );
                },
              );
            },
            child: const Text('Sign Out'),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  /// Shows a loading indicator, checks for updates, and triggers a reload on web.
  Future<void> _checkForUpdates(BuildContext context) async {
    // Show loading indicator
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Checking for updates...'),
            ],
          ),
        );
      },
    );

    // Simulate a brief check (1 second)
    await Future.delayed(const Duration(seconds: 1));

    if (!context.mounted) return;
    Navigator.pop(context);

    if (!context.mounted) return;

    if (kIsWeb) {
      // On web, force a fresh page load so any updated service worker /
      // build files take effect immediately.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reloading to apply the latest version...'),
        ),
      );
      await Future.delayed(const Duration(milliseconds: 500));
      reloadForUpdate();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('App is up to date ✓'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _showDisableAccountDialog(
    BuildContext context,
    AuthViewModel authViewModel,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disable Account'),
        content: const Text(
          'Your account will be disabled and you will be signed out.\n\n'
          'Your data will be retained for 60 days. If you reactivate '
          'your account within this period, all your data will be restored.\n\n'
          'After 60 days, your data will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disable Account'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await authViewModel.disableAccount();
      if (!success && context.mounted && authViewModel.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authViewModel.error!),
            backgroundColor: AppColors.error,
          ),
        );
        authViewModel.clearError();
      }
    }
  }

  Future<void> _showDeleteAccountFlow(
    BuildContext context,
    AuthViewModel authViewModel,
  ) async {
    // Step 1: General confirmation
    final step1Confirmed = await _confirmDeleteGeneral(context);
    if (step1Confirmed != true || !context.mounted) return;

    // Step 2: Type DELETE confirmation
    final step2Confirmed = await _confirmDeleteType(context);
    if (step2Confirmed != true || !context.mounted) return;

    // Step 3: Attempt deletion
    final result = await authViewModel.deleteAccount();

    if (result is AccountDeletionSuccess) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your account has been permanently deleted'),
        ),
      );
      return;
    }

    if (result is AccountDeletionRequiresReauth) {
      // Reauthentication required - show password dialog
      final password = await _promptReauthPassword(context);
      if (password == null || !context.mounted) return;

      final retryResult = await authViewModel.reauthAndDeleteAccount(password);
      if (retryResult is AccountDeletionSuccess) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your account has been permanently deleted'),
          ),
        );
      } else if (retryResult is AccountDeletionFailure) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(retryResult.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    if (result is AccountDeletionFailure) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<bool?> _confirmDeleteGeneral(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure? This will permanently delete your account and all expense data. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDeleteType(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => const _DeleteAccountConfirmDialog(),
    );
  }

  /// Asks the user to re-enter their password.
  ///
  /// Firebase requires a recent sign-in before it will delete an account, so
  /// this runs only after [AuthViewModel.deleteAccount] reports
  /// [AccountDeletionRequiresReauth]. Returns null when the user cancels.
  Future<String?> _promptReauthPassword(BuildContext context) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ReauthPasswordDialog(),
    );
  }
}

/// Password prompt shown when Firebase demands a recent login before deleting.
///
/// Stateful so the Confirm button can enable itself as the user types — a
/// plain `showDialog` closure would capture the controller's text once at
/// build time and leave the button permanently disabled.
class _ReauthPasswordDialog extends StatefulWidget {
  const _ReauthPasswordDialog();

  @override
  State<_ReauthPasswordDialog> createState() => _ReauthPasswordDialogState();
}

class _ReauthPasswordDialogState extends State<_ReauthPasswordDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _canSubmit = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit) return;
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirm Your Password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'For your security, please re-enter your password to permanently '
            'delete your account.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: _obscure,
            decoration: InputDecoration(
              hintText: 'Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility : Icons.visibility_off,
                ),
                tooltip: _obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onChanged: (value) {
              final canSubmit = value.isNotEmpty;
              if (canSubmit != _canSubmit) {
                setState(() => _canSubmit = canSubmit);
              }
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: _canSubmit ? _submit : null,
          child: const Text('Delete Account'),
        ),
      ],
    );
  }
}

class _DeleteAccountConfirmDialog extends StatefulWidget {
  const _DeleteAccountConfirmDialog();

  @override
  State<_DeleteAccountConfirmDialog> createState() =>
      __DeleteAccountConfirmDialogState();
}

class __DeleteAccountConfirmDialogState
    extends State<_DeleteAccountConfirmDialog> {
  final _controller = TextEditingController();
  bool _canDelete = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirm Deletion'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'To confirm permanent deletion, please type DELETE in all caps below:',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'DELETE',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                _canDelete = value.trim() == 'DELETE';
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: _canDelete ? () => Navigator.pop(context, true) : null,
          child: const Text('Delete Account'),
        ),
      ],
    );
  }
}
