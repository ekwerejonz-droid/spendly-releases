import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/support_contact.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Shown by [AuthGuard] when an authenticated user has [accountDisabled] set
/// to true. The user can reactivate their account without contacting support
/// (a "Reactivate Account" button sets the flag back to false), or they can
/// sign out and reach out to the support team for help.
class AccountDisabledScreen extends StatelessWidget {
  const AccountDisabledScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authViewModel = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.pause_circle_outline,
                    size: 72,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Account Disabled',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Your account is disabled. Contact support to reactivate.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Your data is preserved and will be fully available once you '
                  'reactivate.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                // Primary action: reactivate account in one tap.
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: authViewModel.isLoading
                        ? null
                        : () => _reactivate(context),
                    child: authViewModel.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Text('Reactivate Account'),
                  ),
                ),
                const SizedBox(height: 12),
                // Secondary: open the support email client.
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => launchSupportEmail(context),
                    icon: const Icon(Icons.email_outlined),
                    label: const Text('Contact Support'),
                  ),
                ),
                const SizedBox(height: 12),
                // Tertiary: leave the disabled account state.
                TextButton(
                  onPressed: authViewModel.isLoading
                      ? null
                      : () => context.read<AuthViewModel>().signOut(),
                  child: const Text('Sign Out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reactivate(BuildContext context) async {
    final authViewModel = context.read<AuthViewModel>();
    final success = await authViewModel.reactivateAccount();

    if (!context.mounted) return;

    if (success) {
      // AuthGuard rebuilds automatically when isAccountDisabled becomes false.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account reactivated. Welcome back!')),
      );
    } else if (authViewModel.error != null) {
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
