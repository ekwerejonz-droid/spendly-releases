import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'sign_up_screen.dart';
import 'password_reset_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authModel = context.read<AuthViewModel>();
    final success = await authModel.signIn(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (success && mounted) {
      // Clear navigation stack completely and let AuthGuard rebuild from root
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (mounted && authModel.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authModel.error!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    final authViewModel = context.read<AuthViewModel>();
    await authViewModel.signInWithGoogle();
    if (!mounted) return;
    if (authViewModel.error == null) {
      // AuthGuard at the root rebuilds to the main app once Firebase reports
      // authenticated; pop any overlay (welcome → sign-in) so it can.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authViewModel.error!),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authModel = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              const Center(child: SpendlyLogoWidget()),
              const SizedBox(height: 24),
              Text(
                'Welcome Back',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to continue tracking your expenses',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                        hintText: 'name@example.com',
                      ),
                      validator: (val) => Validators.validateEmail(val),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (val) => Validators.validatePassword(val),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PasswordResetScreen(),
                            ),
                          );
                        },
                        child: const Text('Forgot Password?'),
                      ),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: authModel.isLoading ? null : _submit,
                      child: authModel.isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                          : const Text('Sign In'),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        children: [
                          const Expanded(child: Divider(color: Colors.grey)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'OR',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider(color: Colors.grey)),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed:
                            authModel.isLoading ? null : _signInWithGoogle,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: Colors.grey.shade300,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          backgroundColor: Colors.white,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'G',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF4285F4),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Continue with Google',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account? "),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignUpScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Sign Up',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Branded Spendly logo: a light card holding the wordmark, tagline, and a
/// custom-painted emblem (a 300° purple→teal progress arc with an arrowhead,
/// an up-trending chart line, a central shield/checkmark, and a teal coin
/// stack). Compact (~200×200) so it sits neatly above the sign-in copy.
class SpendlyLogoWidget extends StatelessWidget {
  const SpendlyLogoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: Center(
        child: Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F8F8),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Text(
                'Spendly',
                style: TextStyle(
                  color: Color(0xFF1A2E4A),
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'SMART BUDGETING & SAVING',
                style: TextStyle(
                  color: Color(0xFF5A7A8A),
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CustomPaint(
                    painter: _SpendlyEmblemPainter(),
                    size: Size.infinite,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the Spendly emblem: progress arc + arrowhead, chart line, shield with
/// checkmark, and a coin stack. All geometry is derived from [size] so it
/// scales with whatever box the [CustomPaint] is given.
class _SpendlyEmblemPainter extends CustomPainter {
  static const _purple = Color(0xFF6C47FF);
  static const _teal = Color(0xFF00D4AA);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final radius = math.min(size.width, size.height) * 0.40;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final gradient = const LinearGradient(
      colors: [_purple, _teal],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(rect);

    // Progress arc: 300° sweep, purple→teal.
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..shader = gradient;
    const startAngle = math.pi / 12; // 15°
    const sweep = 300 * math.pi / 180;
    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);

    // Arrowhead at the arc's end, pointing up-right along the tangent.
    const endAngle = startAngle + sweep;
    final endPoint = Offset(
      center.dx + radius * math.cos(endAngle),
      center.dy + radius * math.sin(endAngle),
    );
    _drawArrowHead(canvas, endPoint, Offset(-math.sin(endAngle), math.cos(endAngle)));

    // Up-trending chart line inside the arc.
    final chartPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = gradient;
    final base = center.dy + radius * 0.30;
    final left = center.dx - radius * 0.45;
    final span = radius * 0.9;
    final chart = Path()
      ..moveTo(left, base)
      ..lineTo(left + span * 0.33, base - radius * 0.22)
      ..lineTo(left + span * 0.62, base - radius * 0.08)
      ..lineTo(left + span, base - radius * 0.48);
    canvas.drawPath(chart, chartPaint);

    // Central shield with white checkmark.
    _drawShield(canvas, center.translate(0, -radius * 0.06), radius * 0.34);

    // Coin stack at the bottom of the arc.
    _drawCoins(canvas, Offset(center.dx, center.dy + radius * 0.72), radius);
  }

  void _drawArrowHead(Canvas canvas, Offset tip, Offset direction) {
    const length = 12.0;
    final unit = direction / direction.distance;
    final back = tip - unit * length;
    final perp = Offset(-unit.dy, unit.dx) * (length * 0.55);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(back.dx + perp.dx, back.dy + perp.dy)
      ..lineTo(back.dx - perp.dx, back.dy - perp.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = _teal
        ..style = PaintingStyle.fill,
    );
  }

  void _drawShield(Canvas canvas, Offset c, double s) {
    final w = s;
    final h = s * 1.15;
    final shield = Path()
      ..moveTo(c.dx, c.dy - h / 2)
      ..lineTo(c.dx + w / 2, c.dy - h / 2 + h * 0.18)
      ..lineTo(c.dx + w / 2, c.dy + h * 0.05)
      ..quadraticBezierTo(c.dx + w / 2, c.dy + h * 0.35, c.dx, c.dy + h / 2)
      ..quadraticBezierTo(
          c.dx - w / 2, c.dy + h * 0.35, c.dx - w / 2, c.dy + h * 0.05)
      ..lineTo(c.dx - w / 2, c.dy - h / 2 + h * 0.18)
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..color = _purple
        ..style = PaintingStyle.fill,
    );

    final check = Path()
      ..moveTo(c.dx - w * 0.20, c.dy)
      ..lineTo(c.dx - w * 0.04, c.dy + h * 0.16)
      ..lineTo(c.dx + w * 0.24, c.dy - h * 0.16);
    canvas.drawPath(
      check,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawCoins(Canvas canvas, Offset base, double radius) {
    final coinW = radius * 0.55;
    final coinH = radius * 0.16;
    final fill = Paint()
      ..color = _teal
      ..style = PaintingStyle.fill;
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(base.dx, base.dy - i * coinH * 0.9),
          width: coinW,
          height: coinH,
        ),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpendlyEmblemPainter oldDelegate) => false;
}
