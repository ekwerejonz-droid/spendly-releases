import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../viewmodels/notification_viewmodel.dart';
import 'notification_panel.dart';

/// AppBar action that shows the notifications bell with an unread badge.
///
/// The badge pulses while [NotificationViewModel.unreadCount] is greater than
/// zero. Tapping opens the notification panel (which marks items as read).
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationViewModel>(
      builder: (context, viewModel, _) {
        return _PulsingBellButton(
          unreadCount: viewModel.unreadCount,
          onPressed: () => showNotificationPanel(context),
        );
      },
    );
  }
}

class _PulsingBellButton extends StatefulWidget {
  const _PulsingBellButton({
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback onPressed;

  @override
  State<_PulsingBellButton> createState() => _PulsingBellButtonState();
}

class _PulsingBellButtonState extends State<_PulsingBellButton>
    with SingleTickerProviderStateMixin {
  static const _pulseDuration = Duration(milliseconds: 900);

  late final AnimationController _pulseController;
  late final Animation<double> _pulse;

  bool get _hasUnread => widget.unreadCount > 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: _pulseDuration,
    );
    _pulse = CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut);
    if (_hasUnread) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _PulsingBellButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hadUnread = oldWidget.unreadCount > 0;
    if (_hasUnread && !hadUnread) {
      _pulseController.repeat(reverse: true);
    } else if (!_hasUnread && hadUnread) {
      _pulseController
        ..stop()
        ..animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.unreadCount > 9 ? '9+' : '${widget.unreadCount}';

    return IconButton(
      tooltip: _hasUnread
          ? '$label unread notification${widget.unreadCount == 1 ? '' : 's'}'
          : 'Notifications',
      onPressed: widget.onPressed,
      icon: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final glow = _hasUnread ? _pulse.value : 0.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                _hasUnread ? Icons.notifications : Icons.notifications_none,
                color: Color.lerp(
                  IconTheme.of(context).color,
                  AppColors.primary,
                  glow * 0.35,
                ),
              ),
              if (_hasUnread)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Transform.scale(
                    scale: 0.92 + (0.16 * glow),
                    child: _UnreadBadge(label: label, glow: glow),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.label, required this.glow});

  final String label;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppColors.error.withOpacity(0.45 * glow),
            blurRadius: 6 + (6 * glow),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
