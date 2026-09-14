import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/summary_card.dart';

class DashboardSummary extends StatelessWidget {
  final double monthlySpend;
  final double remainingBudget;
  final double previousMonthSpend;
  final String currencySymbol;
  final bool hasMonthlyBudget;

  const DashboardSummary({
    super.key,
    required this.monthlySpend,
    required this.remainingBudget,
    required this.previousMonthSpend,
    this.currencySymbol = r'$',
    this.hasMonthlyBudget = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SummaryCard(
            label: 'Spent This Month',
            value: AppFormatters.formatCurrency(
              monthlySpend,
              symbol: currencySymbol,
            ),
            icon: Icons.arrow_downward,
            accent: AppColors.error,
            leadingIcon: const _AnimatedDashboardIcon(
              icon: Icons.arrow_downward_rounded,
              gradientColors: [Color(0xFFEF4444), Color(0xFFDC2626)],
              glowColor: Color(0xFFEF4444),
            ),
          ),
        ),
        if (hasMonthlyBudget) ...[
          const SizedBox(width: 12),
          Expanded(
            child: SummaryCard(
              label: remainingBudget >= 0 ? 'Under Budget' : 'Over Budget',
              value: AppFormatters.formatCurrency(
                remainingBudget.abs(),
                symbol: currencySymbol,
              ),
              icon: remainingBudget >= 0
                  ? Icons.savings_outlined
                  : Icons.warning_amber_rounded,
              accent: remainingBudget >= 0
                  ? AppColors.success
                  : AppColors.warning,
              leadingIcon: remainingBudget >= 0
                  ? const _AnimatedDashboardIcon(
                      icon: Icons.savings_rounded,
                      gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
                      glowColor: Color(0xFF10B981),
                    )
                  : const _AnimatedDashboardIcon(
                      icon: Icons.warning_rounded,
                      gradientColors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                      glowColor: Color(0xFFF59E0B),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A floating, glowing 3D-style gradient icon badge used on the dashboard
/// summary cards.
class _AnimatedDashboardIcon extends StatefulWidget {
  final IconData icon;
  final List<Color> gradientColors;
  final Color glowColor;
  const _AnimatedDashboardIcon({
    required this.icon,
    required this.gradientColors,
    required this.glowColor,
  });
  @override
  State<_AnimatedDashboardIcon> createState() =>
      _AnimatedDashboardIconState();
}

class _AnimatedDashboardIconState extends State<_AnimatedDashboardIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _float;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _float = Tween<double>(begin: -3.0, end: 3.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _float.value),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: widget.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor.withValues(alpha: _glow.value),
                blurRadius: 16,
                offset: const Offset(0, 6),
                spreadRadius: 1,
              ),
              BoxShadow(
                color: widget.glowColor.withValues(alpha: _glow.value * 0.3),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // 3D highlight at top
              Positioned(
                top: 4,
                left: 6,
                right: 6,
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.35),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              // Icon centered
              Center(
                child: Icon(
                  widget.icon,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
