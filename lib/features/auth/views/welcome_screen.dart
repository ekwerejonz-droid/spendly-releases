import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

// ---------------------------------------------------------------------------
// Design tokens
// ---------------------------------------------------------------------------

/// Palette and timings for the animated welcome screen experience.
///
/// Kept local to this file: these values describe the welcome screen's bespoke
/// "deep space" look and are deliberately not part of the app-wide
/// [AppColors] palette, which drives the rest of the product.
class _Welcome {
  const _Welcome._();

  // Backdrop
  static const Color bgTop = Color(0xFF050510);
  static const Color bgBottom = Color(0xFF0A0A1F);

  // Accents
  static const Color purple = Color(0xFF6C47FF);
  static const Color teal = Color(0xFF00D4AA);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color gold = Color(0xFFFFD54F);
  static const Color goldDeep = Color(0xFFFFA000);

  // Text
  static const Color textPrimary = Colors.white;
  static const Color textMuted = Color(0xFF9AA0B4);

  // Layout
  static const double heroSize = 200;
  static const int totalSlides = 4;
  static const int particleCount = 20;

  static const Duration slide = Duration(milliseconds: 380);
  static const Duration autoAdvance = Duration(seconds: 3);
  static const Duration resumeAfterIdle = Duration(seconds: 3);
  static const Curve slideCurve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------------------
// WelcomeScreen
// ---------------------------------------------------------------------------

/// 4-slide animated welcome wizard shown to unauthenticated users.
///
/// Slide 1: Brand Hero — "Spendly" title with animated wallet + coins
/// Slide 2: Purpose — "Built for your financial future" with trending chart
/// Slide 3: Features — 6 feature pills in a grid with phone mockup
/// Slide 4: Call to Action — "Sign In" and "Create Account" buttons
///
/// Slides are swipeable via [PageView]. Auto-advances every 4 seconds unless
/// the user swipes. A "Skip" button top-right jumps to the final slide.
/// Progress dots at the bottom indicate current slide.
///
/// Features:
/// - Continuous animated background with floating nebula blobs and particles
/// - Rotating decorative ring
/// - Each slide has a unique hero graphic with staggered animations
/// - Full immutability and proper resource cleanup
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _particleController;
  late final AnimationController _ringController;

  int _currentSlide = 0;
  Timer? _autoAdvanceTimer;
  Timer? _resumeTimer;
  bool _pauseAutoAdvance = false;
  bool _isProgrammaticAdvance = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pageController.addListener(_onPageChanged);

    _particleController = AnimationController(
      duration: const Duration(seconds: 15),
      vsync: this,
    )..repeat();

    _ringController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _startAutoAdvance();
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _resumeTimer?.cancel();
    _pageController.removeListener(_onPageChanged);
    _pageController.dispose();
    _particleController.dispose();
    _ringController.dispose();
    super.dispose();
  }

  void _onPageChanged() {
    final page = _pageController.page;
    if (page == null) return;
    final rounded = page.round();
    if (rounded == _currentSlide) return;
    setState(() {
      _currentSlide = rounded;
    });
  }

  void _startAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer.periodic(_Welcome.autoAdvance, (_) {
      _advanceIfIdle();
    });
  }

  void _advanceIfIdle() {
    if (!mounted || _pauseAutoAdvance) return;
    if (!_pageController.hasClients) return;

    final next = (_currentSlide + 1) % _Welcome.totalSlides;
    _isProgrammaticAdvance = true;
    _pageController
        .animateToPage(
          next,
          duration: _Welcome.slide,
          curve: _Welcome.slideCurve,
        )
        .whenComplete(() {
      _isProgrammaticAdvance = false;
    });
  }

  void _skipToSignIn() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SignInScreen(),
      ),
    );
  }

  void _pauseForUserInteraction() {
    if (_isProgrammaticAdvance) return;
    _pauseAutoAdvance = true;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(_Welcome.resumeAfterIdle, () {
      if (!mounted) return;
      _pauseAutoAdvance = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_Welcome.bgTop, _Welcome.bgBottom],
          ),
        ),
        child: Stack(
          children: [
            // Animated background elements
            _AnimatedBackground(
              particleController: _particleController,
              ringController: _ringController,
            ),

            // Main page view
            PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (_) {
                _pauseForUserInteraction();
              },
              children: const [
                _Slide1BrandHero(),
                _Slide2Purpose(),
                _Slide3Features(),
                _Slide4CTA(),
              ],
            ),

            // Top controls (Skip button)
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(
                child: TextButton(
                  onPressed: _skipToSignIn,
                  child: Text(
                    'Skip',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _Welcome.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
              ),
            ),

            // Bottom controls (Progress dots)
            Positioned(
              bottom: 32,
              left: 0,
              right: 0,
              child: _ProgressIndicator(
                currentSlide: _currentSlide,
                totalSlides: _Welcome.totalSlides,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Animated Background
// ---------------------------------------------------------------------------

class _AnimatedBackground extends StatelessWidget {
  const _AnimatedBackground({
    required this.particleController,
    required this.ringController,
  });

  final AnimationController particleController;
  final AnimationController ringController;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Floating nebula blobs
        _NebulaBlob(
          color: _Welcome.purple.withOpacity(0.15),
          size: 250,
          duration: const Duration(seconds: 15),
          blur: 80,
          offset: const Offset(50, 100),
        ),
        _NebulaBlob(
          color: _Welcome.teal.withOpacity(0.12),
          size: 300,
          duration: const Duration(seconds: 18),
          blur: 80,
          offset: const Offset(150, 200),
        ),
        _NebulaBlob(
          color: _Welcome.coral.withOpacity(0.1),
          size: 200,
          duration: const Duration(seconds: 12),
          blur: 60,
          offset: const Offset(-50, 300),
        ),

        // Particles
        _ParticleField(controller: particleController),

        // Rotating ring
        _RotatingRing(controller: ringController),
      ],
    );
  }
}

// Animated nebula blob
class _NebulaBlob extends StatefulWidget {
  const _NebulaBlob({
    required this.color,
    required this.size,
    required this.duration,
    required this.blur,
    required this.offset,
  });

  final Color color;
  final double size;
  final Duration duration;
  final double blur;
  final Offset offset;

  @override
  State<_NebulaBlob> createState() => _NebulaBlobState();
}

class _NebulaBlobState extends State<_NebulaBlob>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _driftAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    )..repeat(reverse: true);

    _driftAnimation = Tween<Offset>(
      begin: widget.offset,
      end: widget.offset + Offset(50, 50),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _driftAnimation,
      builder: (context, child) {
        return Positioned(
          left: _driftAnimation.value.dx,
          top: _driftAnimation.value.dy,
          child: IgnorePointer(
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: [
                  BoxShadow(
                    color: widget.color,
                    blurRadius: widget.blur,
                    spreadRadius: 0,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Particle field
class _ParticleField extends StatefulWidget {
  const _ParticleField({required this.controller});

  final AnimationController controller;

  @override
  State<_ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<_ParticleField> {
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _particles = List.generate(
      _Welcome.particleCount,
      (_) => _Particle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: 1 + random.nextDouble() * 3,
        opacity: 0.1 + random.nextDouble() * 0.3,
        duration: Duration(
          seconds: 3 + random.nextInt(4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _ParticlePainter(
            particles: _particles,
            animation: widget.controller,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.duration,
  });

  final double x;
  final double y;
  final double size;
  final double opacity;
  final Duration duration;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({
    required this.particles,
    required this.animation,
  });

  final List<_Particle> particles;
  final AnimationController animation;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _Welcome.purple
      ..strokeCap = StrokeCap.round;

    for (final particle in particles) {
      final elapsed = (animation.value * particle.duration.inMilliseconds) %
          particle.duration.inMilliseconds;
      final progress = elapsed / particle.duration.inMilliseconds;
      final newY = particle.y + progress * 0.3;

      paint.color = _Welcome.purple.withOpacity(
        particle.opacity * (1 - progress),
      );

      canvas.drawCircle(
        Offset(
          particle.x * size.width,
          (newY % 1.0) * size.height,
        ),
        particle.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}

// Rotating ring
class _RotatingRing extends StatelessWidget {
  const _RotatingRing({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: controller.value * 2 * math.pi,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _Welcome.purple.withOpacity(0.15),
                  width: 2,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slides
// ---------------------------------------------------------------------------

// Slide 1: Brand Hero
class _Slide1BrandHero extends StatefulWidget {
  const _Slide1BrandHero();

  @override
  State<_Slide1BrandHero> createState() => _Slide1BrandHeroState();
}

class _Slide1BrandHeroState extends State<_Slide1BrandHero>
    with SingleTickerProviderStateMixin {
  late AnimationController _contentController;

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _contentController,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RepaintBoundary(
                child: _WalletHero(controller: _contentController),
              ),
              const SizedBox(height: 48),
              Text(
                'Spendly',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: _Welcome.textPrimary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Your money. Your story.',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: _Welcome.textMuted,
                      fontWeight: FontWeight.w300,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Wallet hero graphic with animated coins
class _WalletHero extends StatefulWidget {
  const _WalletHero({required this.controller});

  final AnimationController controller;

  @override
  State<_WalletHero> createState() => _WalletHeroState();
}

class _WalletHeroState extends State<_WalletHero>
    with SingleTickerProviderStateMixin {
  late AnimationController _coinController;

  @override
  void initState() {
    super.initState();
    _coinController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _coinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _Welcome.heroSize,
      height: _Welcome.heroSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Wallet outline
          Container(
            width: 120,
            height: 80,
            decoration: BoxDecoration(
              border: Border.all(
                color: _Welcome.gold.withOpacity(0.6),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Icon(
                Icons.account_balance_wallet,
                color: _Welcome.gold,
                size: 40,
              ),
            ),
          ),

          // Animated floating coins
          ..._buildAnimatedCoins(),
        ],
      ),
    );
  }

  List<Widget> _buildAnimatedCoins() {
    return List.generate(3, (index) {
      return AnimatedBuilder(
        animation: _coinController,
        builder: (context, child) {
          final progress = (_coinController.value + index * 0.33) % 1.0;
          final angle = progress * 2 * math.pi;
          final radius = 60 + progress * 30;
          final dx = math.cos(angle) * radius;
          final dy = math.sin(angle) * radius - 30;

          return Positioned(
            left: _Welcome.heroSize / 2 + dx - 12,
            top: _Welcome.heroSize / 2 + dy - 12,
            child: Opacity(
              opacity: (1 - progress).clamp(0, 1),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_Welcome.gold, _Welcome.goldDeep],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _Welcome.gold.withOpacity(0.5),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '💰',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

// Slide 2: Purpose
class _Slide2Purpose extends StatefulWidget {
  const _Slide2Purpose();

  @override
  State<_Slide2Purpose> createState() => _Slide2PurposeState();
}

class _Slide2PurposeState extends State<_Slide2Purpose>
    with SingleTickerProviderStateMixin {
  late AnimationController _contentController;

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _contentController,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RepaintBoundary(
                child: _ChartHero(controller: _contentController),
              ),
              const SizedBox(height: 48),
              Text(
                'Built for your financial future',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: _Welcome.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text(
                'A financial management and budgeting tool that is aimed '
                'at promoting saving and expense tracking',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: _Welcome.textMuted,
                      height: 1.6,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Trending chart hero graphic
class _ChartHero extends StatefulWidget {
  const _ChartHero({required this.controller});

  final AnimationController controller;

  @override
  State<_ChartHero> createState() => _ChartHeroState();
}

class _ChartHeroState extends State<_ChartHero>
    with SingleTickerProviderStateMixin {
  late AnimationController _chartController;

  @override
  void initState() {
    super.initState();
    _chartController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _chartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _Welcome.heroSize,
      height: _Welcome.heroSize,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          ..._buildChartBars(),
          // Decorative currency symbols
          Positioned(
            top: 10,
            left: 10,
            child: Text(
              '₦',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: _Welcome.teal.withOpacity(0.3),
                  ),
            ),
          ),
          Positioned(
            top: 30,
            right: 20,
            child: Text(
              '\$',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: _Welcome.teal.withOpacity(0.3),
                  ),
            ),
          ),
          Positioned(
            bottom: 30,
            right: 10,
            child: Text(
              '£',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: _Welcome.teal.withOpacity(0.3),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChartBars() {
    const barCount = 5;
    const baseHeight = 30.0;

    return List.generate(barCount, (index) {
      return AnimatedBuilder(
        animation: _chartController,
        builder: (context, child) {
          final delay = index * 0.1;
          final progress = (_chartController.value + delay) % 1.0;
          final height = baseHeight * (0.5 + progress * 1.5);

          return Positioned(
            bottom: 10,
            left: 20 + (index * 25.0),
            child: Container(
              width: 20,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [_Welcome.teal, _Welcome.teal.withOpacity(0.5)],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

// Slide 3: Features
class _Slide3Features extends StatefulWidget {
  const _Slide3Features();

  @override
  State<_Slide3Features> createState() => _Slide3FeaturesState();
}

class _Slide3FeaturesState extends State<_Slide3Features>
    with SingleTickerProviderStateMixin {
  late AnimationController _contentController;

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _contentController,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Everything you need',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: _Welcome.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Powerful features built in',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: _Welcome.textMuted,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            RepaintBoundary(
              child: _PhoneHero(controller: _contentController),
            ),
            const SizedBox(height: 32),
            _FeatureGrid(controller: _contentController),
          ],
        ),
      ),
    );
  }
}

// Phone mockup hero
class _PhoneHero extends StatelessWidget {
  const _PhoneHero({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 200,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: _Welcome.purple.withOpacity(0.5),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            // Screen content — a miniature of the app dashboard.
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _Welcome.bgBottom,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const _MiniDashboard(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mini dashboard inside the phone mockup on slide 3.
///
/// Renders a teal app-bar strip, two dark stat cards, a 3-bar chart, and two
/// thin content lines — all purely decorative, scale-matched to the 120 × 200
/// phone mockup frame.
class _MiniDashboard extends StatelessWidget {
  const _MiniDashboard();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Teal app-bar strip
        Container(
          height: 6,
          width: 60,
          decoration: BoxDecoration(
            color: _Welcome.teal,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 6),

        // Two dark stat cards side-by-side
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _MiniCard(color: const Color(0xFF2D1B69)),
            const SizedBox(width: 4),
            _MiniCard(color: const Color(0xFF003D30)),
          ],
        ),
        const SizedBox(height: 6),

        // 3-bar mini chart
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 8,
              height: 20,
              decoration: BoxDecoration(
                color: _Welcome.purple,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 32,
              decoration: BoxDecoration(
                color: _Welcome.teal,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 24,
              decoration: BoxDecoration(
                color: _Welcome.purple,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Two thin content lines
        Container(
          width: 70,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 70,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

/// A single dark stat card shown inside [_MiniDashboard].
class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 16,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// Feature grid with staggered animation
class _FeatureGrid extends StatefulWidget {
  const _FeatureGrid({required this.controller});

  final AnimationController controller;

  @override
  State<_FeatureGrid> createState() => _FeatureGridState();
}

class _FeatureGridState extends State<_FeatureGrid>
    with SingleTickerProviderStateMixin {
  late AnimationController _cardsController;

  @override
  void initState() {
    super.initState();
    _cardsController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _cardsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const features = [
      ('🤖', 'Expense Autopilot'),
      ('😊', 'Mood Tracker'),
      ('⏳', 'Time Machine'),
      ('💱', 'FX Converter'),
      ('🧠', 'AI Insights'),
      ('🎭', 'Spending Profile'),
    ];

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.9,
      ),
      itemCount: features.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final feature = features[index];
        return _FeatureCard(
          emoji: feature.$1,
          label: feature.$2,
          index: index,
          controller: _cardsController,
        );
      },
    );
  }
}

// Individual feature card with staggered animation
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.emoji,
    required this.label,
    required this.index,
    required this.controller,
  });

  final String emoji;
  final String label;
  final int index;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final staggeredAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: controller,
        curve: Interval(
          index * 0.15,
          (index * 0.15) + 0.5,
          curve: Curves.easeOut,
        ),
      ),
    );

    return AnimatedBuilder(
      animation: staggeredAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, (1 - staggeredAnimation.value) * 30),
          child: Opacity(
            opacity: staggeredAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: _Welcome.purple.withOpacity(0.3),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    emoji,
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: _Welcome.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Slide 4: Call to Action
class _Slide4CTA extends StatefulWidget {
  const _Slide4CTA();

  @override
  State<_Slide4CTA> createState() => _Slide4CTAState();
}

class _Slide4CTAState extends State<_Slide4CTA>
    with SingleTickerProviderStateMixin {
  late AnimationController _contentController;

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _contentController,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 60),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RepaintBoundary(
                child: _SecurityHero(controller: _contentController),
              ),
              const SizedBox(height: 48),
              Text(
                'Start your journey',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: _Welcome.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Join thousands managing money smarter',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: _Welcome.textMuted,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              // Create Account button
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_Welcome.purple, _Welcome.teal],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _Welcome.purple.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SignUpScreen(),
                          ),
                        );
                      },
                      splashColor: _Welcome.textPrimary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Create Account',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: _Welcome.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Sign In button
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _Welcome.textPrimary,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SignInScreen(),
                          ),
                        );
                      },
                      splashColor: _Welcome.textPrimary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Sign In',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: _Welcome.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Free forever. No bank account required.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _Welcome.textMuted,
                      fontSize: 12,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Security shield hero
class _SecurityHero extends StatefulWidget {
  const _SecurityHero({required this.controller});

  final AnimationController controller;

  @override
  State<_SecurityHero> createState() => _SecurityHeroState();
}

class _SecurityHeroState extends State<_SecurityHero>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _Welcome.heroSize,
      height: _Welcome.heroSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulsing glow
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 140 + (_pulseController.value * 20),
                height: 140 + (_pulseController.value * 20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _Welcome.teal.withOpacity(
                    (1 - _pulseController.value) * 0.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _Welcome.teal.withOpacity(
                        (1 - _pulseController.value) * 0.3,
                      ),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                  ],
                ),
              );
            },
          ),
          // Shield icon
          Icon(
            Icons.verified_user,
            size: 80,
            color: _Welcome.teal,
          ),
        ],
      ),
    );
  }
}

// Progress indicator dots
class _ProgressIndicator extends StatelessWidget {
  const _ProgressIndicator({
    required this.currentSlide,
    required this.totalSlides,
  });

  final int currentSlide;
  final int totalSlides;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        totalSlides,
        (index) {
          final isActive = index == currentSlide;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive ? _Welcome.textPrimary : _Welcome.textMuted,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        },
      ),
    );
  }
}
