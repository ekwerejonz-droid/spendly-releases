import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_viewmodel.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isResendCooldown = false;
  int _cooldownSeconds = 0;

  void _startCooldown() {
    setState(() {
      _isResendCooldown = true;
      _cooldownSeconds = 60;
    });

    Future.delayed(const Duration(seconds: 1), _decrementCooldown);
  }

  void _decrementCooldown() {
    if (!mounted) return;

    setState(() {
      _cooldownSeconds--;
    });

    if (_cooldownSeconds > 0) {
      Future.delayed(const Duration(seconds: 1), _decrementCooldown);
    } else {
      setState(() {
        _isResendCooldown = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.firebaseUser;
    final email = user?.email ?? 'your email';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Your Email 📧'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.email_outlined,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            Text(
              'Verify Your Email',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'We\'ve sent a verification link to',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 4),
            Text(
              email,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Please check your inbox and click the link to continue.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  // Captured before the await so no BuildContext is used
                  // across the async gap.
                  final messenger = ScaffoldMessenger.of(context);
                  await auth.refreshEmailVerificationStatus();
                  if (!mounted) return;
                  if (auth.isEmailVerified) {
                    // AuthGuard rebuilds into the main app on its own once
                    // the refreshed emailVerified flag propagates.
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Email verified! Welcome to Spendly 🎉'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Email not verified yet. Please check your inbox.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('I\'ve Verified My Email'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isResendCooldown
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await auth.resendEmailVerification();
                        if (!mounted) return;
                        _startCooldown();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Verification email sent!'),
                          ),
                        );
                      },
                child: Text(
                  _isResendCooldown
                      ? 'Resend Email ($_cooldownSeconds s)'
                      : 'Resend Email',
                ),
              ),
            ),
            const SizedBox(height: 32),
            TextButton(
              onPressed: () => auth.signOut(),
              child: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}