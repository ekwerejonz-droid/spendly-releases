import 'dart:async';

import 'package:flutter/material.dart';

/// A gentle nudge shown below the AppBar when the user has not logged any
/// expense today.
///
/// Behaviour:
/// * Appears only after [_appearDelay] so it never flashes while the expense
///   stream is still loading on a cold start.
/// * Slides down and fades in; collapses back out when hidden so it takes no
///   layout space.
/// * Auto-hides the moment an expense dated today arrives, even if the user
///   never dismissed it.
/// * The X button dismisses it for the rest of the app session only. The flag
///   lives in a static so it survives the view model being rebuilt (which
///   happens on every currency/auth change) but resets on next app launch.
class DailyReminderBanner extends StatefulWidget {
  const DailyReminderBanner({super.key, required this.hasExpenseToday});

  /// Whether an expense dated today already exists. When true the banner stays
  /// hidden (or animates away if it was already showing).
  final bool hasExpenseToday;

  /// Resets the session dismissal. Exposed for tests; not called by the app.
  @visibleForTesting
  static void resetSessionDismissal() => _dismissedThisSession = false;

  /// Session-scoped, deliberately static: a new [DailyReminderBanner] State is
  /// created whenever the dashboard subtree rebuilds, and the dismissal must
  /// outlive that without persisting across app launches.
  static bool _dismissedThisSession = false;

  @override
  State<DailyReminderBanner> createState() => _DailyReminderBannerState();
}

class _DailyReminderBannerState extends State<DailyReminderBanner>
    with SingleTickerProviderStateMixin {
  /// Long enough that a normal Firestore/Hive load resolves first, so the
  /// banner never appears and then immediately vanishes.
  static const _appearDelay = Duration(seconds: 2);
  static const _revealDuration = Duration(milliseconds: 350);

  late final AnimationController _controller;
  late final Animation<double> _curve;
  late final Animation<Offset> _slide;

  Timer? _appearTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: _revealDuration);
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(_curve);

    _scheduleIfNeeded();
  }

  @override
  void didUpdateWidget(covariant DailyReminderBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasExpenseToday != oldWidget.hasExpenseToday) {
      if (widget.hasExpenseToday) {
        // An expense landed for today — retire the nudge.
        _appearTimer?.cancel();
        _controller.reverse();
      } else {
        _scheduleIfNeeded();
      }
    }
  }

  @override
  void dispose() {
    _appearTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool get _shouldOfferBanner =>
      !widget.hasExpenseToday && !DailyReminderBanner._dismissedThisSession;

  void _scheduleIfNeeded() {
    if (!_shouldOfferBanner || _appearTimer != null && _appearTimer!.isActive) {
      return;
    }

    _appearTimer?.cancel();
    _appearTimer = Timer(_appearDelay, () {
      // Re-check on fire: an expense may have arrived, or the user may have
      // dismissed the banner, during the delay.
      if (!mounted || !_shouldOfferBanner) return;
      _controller.forward();
    });
  }

  void _dismiss() {
    DailyReminderBanner._dismissedThisSession = true;
    _appearTimer?.cancel();
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: _curve,
      axisAlignment: -1,
      child: FadeTransition(
        opacity: _curve,
        child: SlideTransition(position: _slide, child: _buildBanner(context)),
      ),
    );
  }

  Widget _buildBanner(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Warm amber → orange. Slightly deeper in dark mode so the white text and
    // icon keep enough contrast against the surrounding dark surface.
    final gradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: isDark
          ? const [Color(0xFFB26A00), Color(0xFF8C4A00)]
          : const [Color(0xFFFFB74D), Color(0xFFFF9800)],
    );

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF9800).withOpacity(isDark ? 0.15 : 0.28),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Don't forget to log today's expenses! Tap + to add one.",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss reminder',
              onPressed: _dismiss,
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
