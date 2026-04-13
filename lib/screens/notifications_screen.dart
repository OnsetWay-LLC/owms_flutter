import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  final void Function(String entityType)? onNavigate;
  const NotificationsScreen({super.key, this.onNavigate});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  List<AppNotification> _filtered(List<AppNotification> list) {
    switch (_filter) {
      case 'unread':
        return list.where((n) => !n.isRead).toList();
      case 'high':
        return list.where((n) => n.priority == 'high').toList();
      case 'medium':
        return list.where((n) => n.priority == 'medium').toList();
      case 'low':
        return list.where((n) => n.priority == 'low').toList();
      default:
        return list;
    }
  }

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotificationProvider>();
    final filtered = _filtered(np.notifications);

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.notifications_active_rounded, color: AppColors.gold, size: 24),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notifications',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${np.unreadCount} unread of ${np.notifications.length} total',
                    style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
              const Spacer(),
              if (np.notifications.any((n) => !n.isRead))
                OutlinedButton.icon(
                  onPressed: () => np.markAllAsRead(),
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text('Mark All Read'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.gold),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              const SizedBox(width: 8),
              if (np.notifications.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => np.clearAll(),
                  icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                  label: const Text('Clear All'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => np.fetchNotifications(),
                icon: np.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.gold),
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, color: AppColors.textMuted),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _FilterChip(label: 'All', value: 'all', selected: _filter, onTap: () => setState(() => _filter = 'all')),
              _FilterChip(label: 'Unread', value: 'unread', selected: _filter, onTap: () => setState(() => _filter = 'unread')),
              _FilterChip(label: 'High', value: 'high', selected: _filter, color: AppColors.danger, onTap: () => setState(() => _filter = 'high')),
              _FilterChip(label: 'Medium', value: 'medium', selected: _filter, color: AppColors.warning, onTap: () => setState(() => _filter = 'medium')),
              _FilterChip(label: 'Low', value: 'low', selected: _filter, color: AppColors.info, onTap: () => setState(() => _filter = 'low')),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.notifications_none_rounded, size: 48, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filter == 'all' ? 'No notifications yet' : 'No ${_filter} notifications',
                          style: GoogleFonts.openSans(fontSize: 16, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _NotificationCard(
                        notification: filtered[index],
                        onTap: () {
                          if (!filtered[index].isRead) {
                            np.markAsRead(filtered[index].id);
                          }
                          if (filtered[index].entityType != null && widget.onNavigate != null) {
                            widget.onNavigate!(filtered[index].entityType!);
                          }
                        },
                        onDismiss: () => np.dismissOne(filtered[index].id),
                        onMarkRead: () => np.markAsRead(filtered[index].id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    final c = color ?? AppColors.gold;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? c.withOpacity(0.15) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? c : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.openSans(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? c : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatefulWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final VoidCallback onMarkRead;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDismiss,
    required this.onMarkRead,
  });

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard> {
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

  @override
  Widget build(BuildContext context) {
    final n = widget.notification;
    final pColor = _priorityColor(n.priority);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: !n.isRead ? Colors.white : (_hovered ? Colors.white : AppColors.surface),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: !n.isRead ? AppColors.gold.withOpacity(0.3) : AppColors.border,
            ),
            boxShadow: !n.isRead
                ? [BoxShadow(color: AppColors.gold.withOpacity(0.08), blurRadius: 8)]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: pColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_typeIcon(n.type), size: 20, color: pColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: const BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            n.title.isNotEmpty ? n.title : _fallbackTitle(n.type),
                            style: GoogleFonts.openSans(
                              fontSize: 14,
                              fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        _buildPriorityBadge(n.priority, pColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.message,
                      style: GoogleFonts.openSans(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (n.entityType != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              n.entityType!.toUpperCase(),
                              style: GoogleFonts.openSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Icon(Icons.access_time_rounded, size: 12, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          n.timeAgo,
                          style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted),
                        ),
                        const Spacer(),
                        if (_hovered) ...[
                          if (!n.isRead)
                            _actionButton(
                              icon: Icons.done_rounded,
                              tooltip: 'Mark as read',
                              onTap: widget.onMarkRead,
                            ),
                          _actionButton(
                            icon: Icons.close_rounded,
                            tooltip: 'Dismiss',
                            onTap: widget.onDismiss,
                          ),
                        ],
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

  Widget _buildPriorityBadge(String priority, Color color) {
    final String label;
    switch (priority) {
      case 'high':
        label = 'HIGH';
        break;
      case 'medium':
        label = 'MEDIUM';
        break;
      default:
        label = 'LOW';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.openSans(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 16, color: AppColors.textMuted),
        ),
      ),
    );
  }
}
