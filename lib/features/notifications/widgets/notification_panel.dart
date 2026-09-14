import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/announcement_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/announcement.dart';
import '../viewmodels/notification_viewmodel.dart';

/// Opens the notifications panel as a modal bottom sheet.
///
/// Captures the [NotificationViewModel] from the calling context so the sheet
/// (a new route) can still watch the same instance. Per-card unread styling is
/// frozen at open time so the user still sees which items were unread this
/// session, while [NotificationViewModel.markAllAsRead] is fired immediately
/// so the AppBar badge clears.
Future<void> showNotificationPanel(BuildContext context) {
  final viewModel = context.read<NotificationViewModel>();
  final unreadAtOpen = viewModel.announcements
      .where((a) => !viewModel.isRead(a.id))
      .map((a) => a.id)
      .toSet();

  // Spec: mark notifications as read when the user opens the panel.
  // Fire-and-forget; the sheet still paints using [unreadAtOpen].
  viewModel.markAllAsRead();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return ChangeNotifierProvider<NotificationViewModel>.value(
        value: viewModel,
        child: _NotificationPanel(unreadAtOpen: unreadAtOpen),
      );
    },
  );
}

class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel({required this.unreadAtOpen});

  /// Announcement ids that were unread when the sheet opened. Used so cards
  /// keep their highlight for this viewing even after mark-all-as-read.
  final Set<String> unreadAtOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.75;

    return Consumer<NotificationViewModel>(
      builder: (context, viewModel, _) {
        return SizedBox(
          height: maxHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Notifications',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed:
                          unreadAtOpen.isEmpty && viewModel.unreadCount == 0
                          ? null
                          : () => viewModel.markAllAsRead(),
                      child: const Text('Mark all as read'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _buildBody(context, viewModel, theme)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    NotificationViewModel viewModel,
    ThemeData theme,
  ) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.announcements.isEmpty) {
      return const EmptyState(
        icon: Icons.notifications_none,
        title: 'No notifications yet',
        message: 'Product updates and announcements will show up here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: viewModel.announcements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final announcement = viewModel.announcements[index];
        final isUnread =
            unreadAtOpen.contains(announcement.id) ||
            !viewModel.isRead(announcement.id);
        return _AnnouncementCard(
          announcement: announcement,
          isUnread: isUnread,
        );
      },
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement, required this.isUnread});

  final Announcement announcement;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconColor = isUnread
        ? announcementIconColor(announcement.type)
        : theme.disabledColor;
    final borderColor = isUnread
        ? AppColors.primary
        : theme.dividerColor.withOpacity(0.4);
    final background = isUnread
        ? AppColors.primary.withOpacity(isDark ? 0.12 : 0.06)
        : theme.colorScheme.surfaceContainerHighest.withOpacity(0.4);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: isUnread ? 1 : 0.62,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(color: borderColor, width: isUnread ? 4 : 2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: iconColor.withOpacity(0.15),
                child: Icon(
                  announcementIcon(announcement.type),
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      announcement.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: isUnread
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      announcement.body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color?.withOpacity(
                          isUnread ? 0.9 : 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppFormatters.formatRelativeDate(announcement.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(
                          0.7,
                        ),
                      ),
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
