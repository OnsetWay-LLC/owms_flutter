import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';

class NotificationPanel extends StatelessWidget {
  final VoidCallback onClose;
  final void Function(AppNotification notification) onTapNotification;

  const NotificationPanel({
    super.key,
    required this.onClose,
    required this.onTapNotification,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClose,
      child: Container(
        color: Colors.black.withOpacity(0.2),
        child: Align(
          alignment: Alignment.topRight,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: 420,
              margin: const EdgeInsets.only(top: 8, right: 8, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(context),
                  const Divider(height: 1),
                  Flexible(child: _buildBody(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final np = context.watch<NotificationProvider>();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_rounded, color: AppColors.gold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (np.unreadCount > 0)
                  Text(
                    '${np.unreadCount} unread',
                    style: GoogleFonts.openSans(
                      fontSize: 11,
                      color: AppColors.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          if (np.notifications.any((n) => !n.isRead))
            _headerAction(
              icon: Icons.done_all_rounded,
              tooltip: 'Mark all read',
              onTap: () => np.markAllAsRead(),
            ),
          if (np.notifications.isNotEmpty)
            _headerAction(
              icon: Icons.delete_sweep_rounded,
              tooltip: 'Clear all',
              onTap: () => np.clearAll(),
            ),
          _headerAction(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onTap: onClose,
          ),
        ],
      ),
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final np = context.watch<NotificationProvider>();

    if (np.isLoading && np.notifications.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.gold),
          ),
        ),
      );
    }

    if (np.notifications.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 40,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'All caught up!',
              style: GoogleFonts.playfairDisplay(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'No notifications at the moment',
              style: GoogleFonts.openSans(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: np.notifications.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 20, endIndent: 20),
      itemBuilder: (context, index) {
        final n = np.notifications[index];
        return _NotificationTile(
          notification: n,
          onTap: () {
            if (!n.isRead) {
              np.markAsRead(n.id);
            }
            onTapNotification(n);
          },
          onDismiss: () => np.dismissOne(n.id),
        );
      },
    );
  }
}

class _NotificationTile extends StatefulWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  State<_NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<_NotificationTile> {
  bool _hovered = false;

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'high':
        return AppColors.danger;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.info;
    }
  }

  IconData _typeIcon(String? type) {
    switch (type) {
      case 'task_assigned':
        return Icons.assignment_ind_rounded;
      case 'status_changed':
        return Icons.swap_horiz_rounded;
      case 'moved_to_testing':
        return Icons.science_rounded;
      case 'task_approved':
        return Icons.check_circle_rounded;
      case 'bug_reported':
        return Icons.bug_report_rounded;
      case 'returned_to_dev':
        return Icons.replay_rounded;
      case 'sprint_started':
        return Icons.rocket_launch_rounded;
      case 'sprint_completed':
        return Icons.flag_rounded;
      case 'sprint_ending':
        return Icons.timer_rounded;
      case 'added_to_project':
        return Icons.group_add_rounded;
      case 'comment_added':
        return Icons.chat_bubble_rounded;
      case 'deadline_approaching':
        return Icons.alarm_rounded;
      case 'overdue':
        return Icons.warning_amber_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.notification;
    final pColor = _priorityColor(n.priority);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: !n.isRead
              ? AppColors.gold.withOpacity(0.04)
              : _hovered
                  ? AppColors.surface
                  : Colors.transparent,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: pColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_typeIcon(n.type), size: 18, color: pColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (!n.isRead)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            n.title.isNotEmpty ? n.title : _fallbackTitle(n.type),
                            style: GoogleFonts.openSans(
                              fontSize: 13,
                              fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _PriorityBadge(priority: n.priority),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      n.message,
                      style: GoogleFonts.openSans(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (n.entityType != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              n.entityType!.toUpperCase(),
                              style: GoogleFonts.openSans(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          n.timeAgo,
                          style: GoogleFonts.openSans(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_hovered)
                Tooltip(
                  message: 'Dismiss',
                  child: InkWell(
                    onTap: widget.onDismiss,
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close, size: 14, color: AppColors.textMuted),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _fallbackTitle(String? type) {
    switch (type) {
      case 'task_assigned':
        return 'Task Assigned';
      case 'status_changed':
        return 'Status Changed';
      case 'moved_to_testing':
        return 'Moved to Testing';
      case 'task_approved':
        return 'Task Approved';
      case 'bug_reported':
        return 'Bug Reported';
      case 'returned_to_dev':
        return 'Returned to Dev';
      case 'sprint_started':
        return 'Sprint Started';
      case 'sprint_completed':
        return 'Sprint Completed';
      case 'sprint_ending':
        return 'Sprint Ending Soon';
      case 'added_to_project':
        return 'Added to Project';
      case 'comment_added':
        return 'New Comment';
      case 'deadline_approaching':
        return 'Deadline Approaching';
      case 'overdue':
        return 'Overdue';
      default:
        return 'Notification';
    }
  }
}

class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    switch (priority) {
      case 'high':
        color = AppColors.danger;
        label = 'HIGH';
        break;
      case 'medium':
        color = AppColors.warning;
        label = 'MED';
        break;
      default:
        color = AppColors.info;
        label = 'LOW';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.openSans(
          fontSize: 8,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class NotificationBell extends StatefulWidget {
  final VoidCallback onTap;

  const NotificationBell({super.key, required this.onTap});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 0.05), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.05, end: -0.05), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -0.05, end: 0.03), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.03, end: -0.02), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -0.02, end: 0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotificationProvider>();

    if (np.unreadCount > _prevCount && np.unreadCount > 0) {
      _shakeController.forward(from: 0);
    }
    _prevCount = np.unreadCount;

    return Tooltip(
      message: np.hasUnread
          ? '${np.unreadCount} unread notifications'
          : 'Notifications',
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: np.hasUnread
                ? AppColors.gold.withOpacity(0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: np.hasUnread
                ? Border.all(color: AppColors.gold.withOpacity(0.2))
                : null,
          ),
          child: AnimatedBuilder(
            animation: _shakeAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _shakeAnimation.value,
                child: child,
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  np.hasUnread
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  size: 22,
                  color: np.hasUnread ? AppColors.gold : AppColors.textMuted,
                ),
                if (np.hasUnread)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        np.unreadCount > 99 ? '99+' : '${np.unreadCount}',
                        style: GoogleFonts.openSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
