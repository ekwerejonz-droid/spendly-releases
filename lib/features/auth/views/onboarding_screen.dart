import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/currencies.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';
import '../../budget/viewmodels/monthly_budget_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';

// ---------------------------------------------------------------------------
// Design tokens
// ---------------------------------------------------------------------------

/// Palette and timings for the animated onboarding experience.
///
/// Kept local to this file: these values describe the onboarding's bespoke
/// "deep space" look and are deliberately not part of the app-wide
/// [AppColors] palette, which drives the rest of the product.
class _Onboarding {
  const _Onboarding._();

  // Backdrop
  static const Color bgTop = Color(0xFF050510);
  static const Color bgBottom = Color(0xFF0A0A1F);

  // Accents
  static const Color purple = Color(0xFF6C47FF);
  static const Color teal = Color(0xFF00D4AA);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color gold = Color(0xFFFFD54F);
  static const Color goldDeep = Color(0xFFFFA000);
  static const Color amber = Color(0xFFFFB74D);

  // Text
  static const Color textPrimary = Colors.white;
  static const Color textMuted = Color(0xFF9AA0B4);

  // Layout
  static const double heroSize = 200;
  static const int totalSteps = 3;
  static const int particleCount = 20;

  static const Duration slide = Duration(milliseconds: 380);
  static const Curve slideCurve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------------------
// OnboardingScreen
// ---------------------------------------------------------------------------

/// 3-step animated onboarding wizard shown once for new users.
///
/// Step 1: Welcome + feature highlights
/// Step 2: Currency picker (all supported currencies, defaults to NGN)
/// Step 3: Monthly budget input (skippable)
///
/// Steps are swipeable via [PageView]; the Next/Back buttons drive the same
/// [PageController], so both interactions stay in sync.
///
/// Completion persists the chosen currency through [CurrencyViewModel] so it
/// is flagged as a deliberate user choice, then calls
/// [AuthViewModel.completeOnboarding], which sets `onboardingCompleted = true`
/// in Firestore and lets `AuthGuard` route to the dashboard.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _budgetController = TextEditingController();

  int _currentStep = 0;
  String _selectedCurrency = 'NGN';
  bool _isSaving = false;

  /// True when the budget field currently holds a usable positive amount.
  ///
  /// Gates the final call-to-action so the wizard cannot be completed with an
  /// empty or malformed budget — "Skip for now" remains the deliberate escape
  /// hatch for users who would rather set it later.
  bool _hasValidBudget = false;

  @override
  void initState() {
    super.initState();
    _budgetController.addListener(_onBudgetChanged);
  }

  @override
  void dispose() {
    _budgetController.removeListener(_onBudgetChanged);
    _pageController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _onBudgetChanged() {
    final parsed = double.tryParse(_budgetController.text.trim());
    final isValid = parsed != null && parsed > 0;
    if (isValid != _hasValidBudget) {
      setState(() => _hasValidBudget = isValid);
    }
  }

  // -------------------------------------------------------------------------
  // Navigation
  // -------------------------------------------------------------------------

  void _goForward() {
    _pageController.nextPage(
      duration: _Onboarding.slide,
      curve: _Onboarding.slideCurve,
    );
  }

  void _goBack() {
    _pageController.previousPage(
      duration: _Onboarding.slide,
      curve: _Onboarding.slideCurve,
    );
  }

  // -------------------------------------------------------------------------
  // Completion
  // -------------------------------------------------------------------------

  Future<void> _complete({bool skipBudget = false}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final authVm = context.read<AuthViewModel>();
      final currencyVm = context.read<CurrencyViewModel>();
      final monthlyBudgetVm = context.read<MonthlyBudgetViewModel>();

      // Route the choice through CurrencyViewModel rather than writing
      // Firestore directly: it marks the selection as an explicit user
      // preference (`currency_user_set`), caches it locally, and pushes
      // `baseCurrencyCode` to Firestore. Without that flag a stale 'USD'
      // default on the profile document would silently revert the choice on
      // the next cold start.
      await currencyVm.setSelectedCurrency(_selectedCurrency);

      // setSelectedCurrency short-circuits when the code already matches the
      // in-memory selection (e.g. the user picked the current default), which
      // would skip the Firestore write. Writing here as well keeps the profile
      // document authoritative in that case; the write is idempotent.
      await authVm.updateBaseCurrency(_selectedCurrency);

      // Persist the monthly budget unless the user skipped.
      if (!skipBudget) {
        final raw = double.tryParse(_budgetController.text.trim());
        if (raw != null && raw > 0) {
          final now = DateTime.now();
          // The amount was typed in the currency just chosen above, which is
          // now the user's base currency. Store it verbatim: applying an FX
          // conversion here would divide by a stale base→display rate (the
          // view model has not re-synced to the new currency yet) and inflate
          // the budget — e.g. 300 EUR becoming ~461,865.
          await monthlyBudgetVm.setBudget(
            displayAmount: raw,
            year: now.year,
            month: now.month,
            isAISuggested: false,
            amountIsInBaseCurrency: true,
          );
        }
      }

      // Set onboardingCompleted = true in Firestore.
      // AuthGuard re-evaluates and routes to the dashboard automatically.
      await authVm.completeOnboarding();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isLastStep = _currentStep == _Onboarding.totalSteps - 1;

    // Force dark theme regardless of the device/user preference so the
    // onboarding always matches the intended visual design.
    return Theme(
      data: AppTheme.darkTheme,
      child: Scaffold(
        backgroundColor: _Onboarding.bgTop,
        // The budget field sits low on step 3; resizing lets it scroll clear
        // of the keyboard instead of overflowing.
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            // Ambient animated backdrop, isolated from content repaints.
            const Positioned.fill(
              child: RepaintBoundary(child: _AnimatedBackground()),
            ),
            SafeArea(
              child: Column(
                children: [
                  _TopBar(
                    currentStep: _currentStep,
                    onBack: _goBack,
                  ),

                  // Hero graphic crossfades as the user moves between steps.
                  RepaintBoundary(
                    child: SizedBox(
                      height: _Onboarding.heroSize,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 450),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: _heroForStep(_currentStep),
                      ),
                    ),
                  ),

                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: (i) => setState(() => _currentStep = i),
                      children: [
                        const _StepWrapper(child: _Step1()),
                        _StepWrapper(
                          child: _Step2(
                            selectedCurrency: _selectedCurrency,
                            onCurrencySelected: (code) =>
                                setState(() => _selectedCurrency = code),
                          ),
                        ),
                        _StepWrapper(
                          child: _Step3(
                            currencyCode: _selectedCurrency,
                            budgetController: _budgetController,
                          ),
                        ),
                      ],
                    ),
                  ),

                  _ProgressDots(
                    totalSteps: _Onboarding.totalSteps,
                    controller: _pageController,
                    currentStep: _currentStep,
                  ),

                  _ActionArea(
                    currentStep: _currentStep,
                    isSaving: _isSaving,
                    // The wizard can only be finished with a real budget;
                    // everything before the last step advances freely.
                    isPrimaryEnabled: !isLastStep || _hasValidBudget,
                    onPrimary: () {
                      if (!isLastStep) {
                        _goForward();
                      } else {
                        _complete();
                      }
                    },
                    onSkip: () => _complete(skipBudget: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroForStep(int step) {
    return switch (step) {
      0 => const _WelcomeHero(key: ValueKey('hero-welcome')),
      1 => _CurrencyHero(
          key: const ValueKey('hero-currency'),
          selectedCurrency: _selectedCurrency,
        ),
      _ => const _BudgetHero(key: ValueKey('hero-budget')),
    };
  }
}

// ---------------------------------------------------------------------------
// Animated background: gradient + nebula blobs + particles + rotating ring
// ---------------------------------------------------------------------------

class _AnimatedBackground extends StatefulWidget {
  const _AnimatedBackground();

  @override
  State<_AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<_AnimatedBackground>
    with TickerProviderStateMixin {
  late final AnimationController _purpleBlob;
  late final AnimationController _tealBlob;
  late final AnimationController _coralBlob;
  late final AnimationController _particles;
  late final AnimationController _ring;

  @override
  void initState() {
    super.initState();
    _purpleBlob = _loop(seconds: 15, reverse: true);
    _tealBlob = _loop(seconds: 18, reverse: true);
    _coralBlob = _loop(seconds: 12, reverse: true);
    _particles = _loop(seconds: 24);
    _ring = _loop(seconds: 20);
  }

  AnimationController _loop({required int seconds, bool reverse = false}) {
    return AnimationController(
      vsync: this,
      duration: Duration(seconds: seconds),
    )..repeat(reverse: reverse);
  }

  @override
  void dispose() {
    _purpleBlob.dispose();
    _tealBlob.dispose();
    _coralBlob.dispose();
    _particles.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Onboarding.bgTop, _Onboarding.bgBottom],
        ),
      ),
      child: Stack(
        children: [
          // Drifting nebula blobs.
          _NebulaBlob(
            animation: _purpleBlob,
            color: _Onboarding.purple,
            opacity: 0.15,
            diameter: 320,
            begin: const Alignment(-1.1, -1.0),
            end: const Alignment(-0.45, -0.55),
          ),
          _NebulaBlob(
            animation: _tealBlob,
            color: _Onboarding.teal,
            opacity: 0.12,
            diameter: 320,
            begin: const Alignment(1.1, 1.0),
            end: const Alignment(0.45, 0.5),
          ),
          _NebulaBlob(
            animation: _coralBlob,
            color: _Onboarding.coral,
            opacity: 0.10,
            diameter: 240,
            begin: const Alignment(-0.25, 0.1),
            end: const Alignment(0.3, -0.15),
          ),

          // Slowly rotating accent ring.
          Center(
            child: RotationTransition(
              turns: _ring,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _Onboarding.purple.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),

          // Drifting particle field.
          Positioned.fill(
            child: CustomPaint(
              painter: _ParticlePainter(progress: _particles),
            ),
          ),
        ],
      ),
    );
  }
}

/// A soft, blurred colour wash that drifts between two alignments.
///
/// Uses a [RadialGradient] that fades to fully transparent rather than an
/// [ImageFilter] blur: it reads the same at these opacities and avoids a
/// full-screen backdrop filter on every frame.
class _NebulaBlob extends StatelessWidget {
  const _NebulaBlob({
    required this.animation,
    required this.color,
    required this.opacity,
    required this.diameter,
    required this.begin,
    required this.end,
  });

  final Animation<double> animation;
  final Color color;
  final double opacity;
  final double diameter;
  final Alignment begin;
  final Alignment end;

  @override
  Widget build(BuildContext context) {
    final drift = AlignmentTween(begin: begin, end: end).animate(
      CurvedAnimation(parent: animation, curve: Curves.easeInOut),
    );

    return AnimatedBuilder(
      animation: drift,
      builder: (context, child) => Align(
        alignment: drift.value,
        child: child,
      ),
      child: IgnorePointer(
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * 0.45),
                color.withValues(alpha: 0),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints [_Onboarding.particleCount] slow-rising motes of light.
///
/// Positions are derived from a fixed seed so the field is stable across
/// rebuilds, and the whole set is driven by a single repeating controller.
class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.progress}) : super(repaint: progress);

  final Animation<double> progress;

  static final List<_Particle> _seeds = List.generate(
    _Onboarding.particleCount,
    (i) {
      final rng = math.Random(i * 7919);
      return _Particle(
        x: rng.nextDouble(),
        phase: rng.nextDouble(),
        radius: 0.8 + rng.nextDouble() * 1.6,
        drift: (rng.nextDouble() - 0.5) * 0.08,
        opacity: 0.18 + rng.nextDouble() * 0.35,
      );
    },
  );

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final t = progress.value;

    for (final p in _seeds) {
      // Each particle rises continuously and wraps around at the top.
      final travel = (p.phase + t) % 1.0;
      final dy = size.height * (1.0 - travel);
      final dx = size.width * (p.x + p.drift * math.sin(travel * math.pi * 2));

      // Fade in and out at the extremes so wrapping is invisible.
      final fade = math.sin(travel * math.pi).clamp(0.0, 1.0);

      paint.color = Colors.white.withValues(alpha: p.opacity * fade);
      canvas.drawCircle(Offset(dx, dy), p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => false;
}

class _Particle {
  const _Particle({
    required this.x,
    required this.phase,
    required this.radius,
    required this.drift,
    required this.opacity,
  });

  final double x;
  final double phase;
  final double radius;
  final double drift;
  final double opacity;
}

// ---------------------------------------------------------------------------
// Hero graphics
// ---------------------------------------------------------------------------

/// Soft radial glow drawn behind a hero graphic.
class _HeroGlow extends StatelessWidget {
  const _HeroGlow({required this.color, required this.scale});

  final Color color;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Container(
        width: 170,
        height: 170,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Step 1 hero — a stack of gold coins bobbing over a pulsing purple glow.
class _WelcomeHero extends StatefulWidget {
  const _WelcomeHero({super.key});

  @override
  State<_WelcomeHero> createState() => _WelcomeHeroState();
}

class _WelcomeHeroState extends State<_WelcomeHero>
    with TickerProviderStateMixin {
  late final AnimationController _float;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Coins are offset vertically and staggered in time so the stack reads as
    // three separate discs rather than one rigid block.
    const layout = [
      (size: 78.0, dy: 26.0, delay: 0.0),
      (size: 64.0, dy: -6.0, delay: 0.33),
      (size: 52.0, dy: -38.0, delay: 0.66),
    ];

    return SizedBox(
      width: _Onboarding.heroSize,
      height: _Onboarding.heroSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => _HeroGlow(
              color: _Onboarding.purple,
              scale: 0.9 + _pulse.value * 0.25,
            ),
          ),
          for (final coin in layout)
            AnimatedBuilder(
              animation: _float,
              builder: (context, child) {
                // Phase-shift each coin so they bob out of step.
                final phase = (_float.value + coin.delay) % 1.0;
                final lift = math.sin(phase * math.pi * 2) * 6;
                return Transform.translate(
                  offset: Offset(0, coin.dy + lift),
                  child: child,
                );
              },
              child: _Coin(size: coin.size),
            ),
        ],
      ),
    );
  }
}

class _Coin extends StatelessWidget {
  const _Coin({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Onboarding.gold, _Onboarding.goldDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: _Onboarding.goldDeep.withValues(alpha: 0.45),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.66,
        height: size * 0.66,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Step 2 hero — currency glyphs orbiting a teal core.
///
/// The glyph matching the current selection grows and brightens, giving the
/// picker below immediate visual feedback.
class _CurrencyHero extends StatefulWidget {
  const _CurrencyHero({super.key, required this.selectedCurrency});

  final String selectedCurrency;

  @override
  State<_CurrencyHero> createState() => _CurrencyHeroState();
}

class _CurrencyHeroState extends State<_CurrencyHero>
    with TickerProviderStateMixin {
  late final AnimationController _orbit;
  late final AnimationController _pulse;

  static const _glyphs = [
    (symbol: '₦', code: 'NGN'),
    (symbol: '\$', code: 'USD'),
    (symbol: '£', code: 'GBP'),
    (symbol: '€', code: 'EUR'),
  ];

  @override
  void initState() {
    super.initState();
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orbit.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const radius = 66.0;

    // The symbol shown in the core: the selection when it is one of the
    // orbiting glyphs, otherwise the selected currency's own symbol.
    final selectedInfo = supportedCurrencies.firstWhere(
      (c) => c.code == widget.selectedCurrency,
      orElse: () => supportedCurrencies.first,
    );

    return SizedBox(
      width: _Onboarding.heroSize,
      height: _Onboarding.heroSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => _HeroGlow(
              color: _Onboarding.teal,
              scale: 0.9 + _pulse.value * 0.22,
            ),
          ),

          // Orbit guide.
          Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _Onboarding.teal.withValues(alpha: 0.22),
              ),
            ),
          ),

          // Core showing the active selection.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              selectedInfo.symbol,
              key: ValueKey(selectedInfo.code),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Orbiting glyphs.
          for (var i = 0; i < _glyphs.length; i++)
            AnimatedBuilder(
              animation: _orbit,
              builder: (context, child) {
                final angle =
                    (_orbit.value + i / _glyphs.length) * 2 * math.pi;
                return Transform.translate(
                  offset: Offset(
                    math.cos(angle) * radius,
                    math.sin(angle) * radius,
                  ),
                  child: child,
                );
              },
              child: _OrbitGlyph(
                symbol: _glyphs[i].symbol,
                isActive: _glyphs[i].code == widget.selectedCurrency,
              ),
            ),
        ],
      ),
    );
  }
}

class _OrbitGlyph extends StatelessWidget {
  const _OrbitGlyph({required this.symbol, required this.isActive});

  final String symbol;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      scale: isActive ? 1.35 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive
              ? _Onboarding.teal.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: isActive
                ? _Onboarding.teal
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Text(
          symbol,
          style: TextStyle(
            color: isActive ? _Onboarding.teal : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Step 3 hero — a progress arc sweeping to 75% over a growing bar chart.
class _BudgetHero extends StatefulWidget {
  const _BudgetHero({super.key});

  @override
  State<_BudgetHero> createState() => _BudgetHeroState();
}

class _BudgetHeroState extends State<_BudgetHero>
    with TickerProviderStateMixin {
  late final AnimationController _entry;
  late final AnimationController _pulse;

  static const _barHeights = [0.35, 0.62, 0.45, 0.85, 0.55];

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entry.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arc = CurvedAnimation(
      parent: _entry,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
    );

    return SizedBox(
      width: _Onboarding.heroSize,
      height: _Onboarding.heroSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => _HeroGlow(
              color: _Onboarding.coral,
              scale: 0.9 + _pulse.value * 0.2,
            ),
          ),

          // Sweeping progress arc, 0 -> 75%.
          AnimatedBuilder(
            animation: arc,
            builder: (context, _) => CustomPaint(
              size: const Size(150, 150),
              painter: _ArcPainter(progress: arc.value * 0.75),
            ),
          ),

          // Bar chart growing with a staggered delay per bar.
          SizedBox(
            height: 62,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _barHeights.length; i++)
                  AnimatedBuilder(
                    animation: _entry,
                    builder: (context, child) {
                      final start = 0.15 + i * 0.1;
                      final t = Interval(
                        start,
                        (start + 0.4).clamp(0.0, 1.0),
                        curve: Curves.easeOutBack,
                      ).transform(_entry.value).clamp(0.0, 1.0);
                      return SizedBox(
                        height: 62 * _barHeights[i] * t,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: const LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [_Onboarding.coral, _Onboarding.amber],
                        ),
                      ),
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

class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress});

  /// Fraction of the full circle to sweep, 0..1.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const stroke = 7.0;
    final inset = rect.deflate(stroke / 2);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.08);

    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [_Onboarding.coral, _Onboarding.amber],
      ).createShader(inset);

    canvas.drawArc(inset, 0, math.pi * 2, false, track);
    canvas.drawArc(
      inset,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ---------------------------------------------------------------------------
// Top bar (back button on steps 2 & 3)
// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({required this.currentStep, required this.onBack});

  final int currentStep;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          if (currentStep > 0)
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              tooltip: 'Back',
              onPressed: onBack,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress dots
// ---------------------------------------------------------------------------

/// Progress indicator that tracks the [PageController] offset, so the dots
/// morph continuously while the user drags rather than snapping on release.
class _ProgressDots extends StatelessWidget {
  const _ProgressDots({
    required this.totalSteps,
    required this.controller,
    required this.currentStep,
  });

  final int totalSteps;
  final PageController controller;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          // `page` is null until the controller is attached to a viewport.
          final page = controller.hasClients && controller.page != null
              ? controller.page!
              : currentStep.toDouble();

          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalSteps, (i) {
              // 1.0 when this dot is centred, falling to 0 one page away.
              final t = (1.0 - (page - i).abs()).clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 10 + 18 * t,
                height: 10,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: Color.lerp(
                    Colors.white.withValues(alpha: 0.25),
                    Colors.white,
                    t,
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Action area (primary button + optional skip link)
// ---------------------------------------------------------------------------

class _ActionArea extends StatelessWidget {
  const _ActionArea({
    required this.currentStep,
    required this.isSaving,
    required this.isPrimaryEnabled,
    required this.onPrimary,
    required this.onSkip,
  });

  final int currentStep;
  final bool isSaving;
  final bool isPrimaryEnabled;
  final VoidCallback onPrimary;
  final VoidCallback onSkip;

  static const _labels = ['Get Started', 'Continue', 'Start Tracking →'];

  @override
  Widget build(BuildContext context) {
    final isEnabled = isPrimaryEnabled && !isSaving;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // "Skip for now" only on the budget step.
          if (currentStep == 2) ...[
            TextButton(
              onPressed: isSaving ? null : onSkip,
              child: Text(
                'Skip for now',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _Onboarding.textMuted,
                      decoration: TextDecoration.underline,
                      decorationColor: _Onboarding.textMuted,
                    ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          _GradientButton(
            label: _labels[currentStep.clamp(0, _labels.length - 1)],
            isEnabled: isEnabled,
            isBusy: isSaving,
            onPressed: onPrimary,
          ),
        ],
      ),
    );
  }
}

/// Pill-shaped primary CTA with a purple→teal gradient and a soft glow.
class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.label,
    required this.isEnabled,
    required this.isBusy,
    required this.onPressed,
  });

  final String label;
  final bool isEnabled;
  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isEnabled ? 1.0 : 0.45,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [_Onboarding.purple, _Onboarding.teal],
          ),
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: _Onboarding.purple.withValues(alpha: 0.45),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: isEnabled ? onPressed : null,
            child: Center(
              child: isBusy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step wrapper — entrance fade + scale animation
// ---------------------------------------------------------------------------

/// Wraps each onboarding step in a subtle fade-and-scale entrance animation.
///
/// PageView builds a page the first time it scrolls into view, so
/// [AnimationController.forward] fires at exactly the right moment — as the
/// slide completes and the step becomes visible.
class _StepWrapper extends StatefulWidget {
  const _StepWrapper({required this.child});
  final Widget child;

  @override
  State<_StepWrapper> createState() => _StepWrapperState();
}

class _StepWrapperState extends State<_StepWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _fade = curved;
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(curved);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared step typography
// ---------------------------------------------------------------------------

/// Step heading. Scales down rather than wrapping, so titles such as
/// "Welcome to Spendly" always occupy exactly one line on every screen size.
class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: _Onboarding.textPrimary,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
      ),
    );
  }
}

class _StepSubtitle extends StatelessWidget {
  const _StepSubtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: _Onboarding.textMuted,
            height: 1.6,
          ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1 — Welcome
// ---------------------------------------------------------------------------

class _Step1 extends StatelessWidget {
  const _Step1();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepTitle('Welcome to Spendly'),
          const SizedBox(height: 14),
          const _StepSubtitle(
            'Smart expense tracking with AI-powered insights',
          ),
          const SizedBox(height: 36),
          const _FeatureRow(
            emoji: '🤖',
            text: 'Predicts your spending before it happens',
          ),
          const SizedBox(height: 20),
          const _FeatureRow(
            emoji: '🧠',
            text: 'Learns your financial personality',
          ),
          const SizedBox(height: 20),
          _FeatureRow(
            emoji: '💱',
            text: 'Tracks in ${supportedCurrencies.length} currencies '
                'with live rates',
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 — Currency picker
// ---------------------------------------------------------------------------

class _Step2 extends StatelessWidget {
  const _Step2({
    required this.selectedCurrency,
    required this.onCurrencySelected,
  });

  final String selectedCurrency;
  final ValueChanged<String> onCurrencySelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepTitle('Choose your currency'),
          const SizedBox(height: 12),
          const _StepSubtitle('You can change this anytime in settings'),
          const SizedBox(height: 28),

          // Full supported set — kept in sync with the rest of the app by
          // reading the shared `supportedCurrencies` constant.
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.4,
            ),
            itemCount: supportedCurrencies.length,
            itemBuilder: (context, index) {
              final currency = supportedCurrencies[index];
              return _CurrencyTile(
                currency: currency,
                isSelected: currency.code == selectedCurrency,
                onTap: () => onCurrencySelected(currency.code),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.currency,
    required this.isSelected,
    required this.onTap,
  });

  final CurrencyInfo currency;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? _Onboarding.purple.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _Onboarding.purple
                : Colors.white.withValues(alpha: 0.12),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _Onboarding.purple.withValues(alpha: 0.35),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(currency.flag, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    currency.code,
                    style: TextStyle(
                      color: isSelected
                          ? _Onboarding.textPrimary
                          : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    currency.name,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.8)
                          : _Onboarding.textMuted,
                      fontSize: 10,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3 — Monthly budget
// ---------------------------------------------------------------------------

class _Step3 extends StatelessWidget {
  const _Step3({
    required this.currencyCode,
    required this.budgetController,
  });

  final String currencyCode;
  final TextEditingController budgetController;

  @override
  Widget build(BuildContext context) {
    final symbol = supportedCurrencies
        .firstWhere(
          (c) => c.code == currencyCode,
          orElse: () => supportedCurrencies.first,
        )
        .symbol;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepTitle('Set your monthly budget'),
          const SizedBox(height: 12),
          const _StepSubtitle("We'll track every expense against this"),
          const SizedBox(height: 32),

          // Large amount input
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _Onboarding.purple.withValues(alpha: 0.45),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  symbol,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: _Onboarding.teal,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: budgetController,
                    autofocus: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style:
                        Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      hintStyle: TextStyle(color: _Onboarding.textMuted),
                      // Remove all borders and fill — the container provides
                      // them.
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'Set a realistic limit you can stick to. '
            'You can update it anytime from the Budget screen.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _Onboarding.textMuted,
                  height: 1.6,
                ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared: feature highlight row (step 1)
// ---------------------------------------------------------------------------

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.emoji, required this.text});

  final String emoji;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Emoji badge
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _Onboarding.purple.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _Onboarding.purple.withValues(alpha: 0.3),
            ),
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 16),

        // Description
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}
