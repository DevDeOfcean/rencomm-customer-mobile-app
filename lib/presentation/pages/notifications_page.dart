import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/models/notification_model.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../blocs/notification/notification_bloc.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String _selectedFilter = 'all'; // 'all', 'unread', 'payment', 'repair'

  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(const LoadNotifications());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: _buildAppBar(context),
      body: BlocBuilder<NotificationBloc, NotificationState>(
        builder: (context, state) {
          if (state is NotificationLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state is NotificationError) {
            return _buildErrorState(context, state.message);
          }

          if (state is NotificationLoaded) {
            final allNotifications = state.notifications;
            final filteredNotifications = _filterNotifications(allNotifications);

            return RefreshIndicator(
              onRefresh: () async {
                context.read<NotificationBloc>().add(const LoadNotifications(isSilent: true));
              },
              child: Column(
                children: [
                  _buildFilterBar(allNotifications, state.unreadCount),
                  Expanded(
                    child: filteredNotifications.isEmpty
                        ? _buildEmptyState(context)
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            itemCount: filteredNotifications.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final notification = filteredNotifications[index];
                              return _buildNotificationItem(context, notification);
                            },
                          ),
                  ),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.gray900,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          Text(
            'Notifications',
            style: GoogleFonts.inter(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppTheme.gray900,
            ),
          ),
          const SizedBox(width: 8),
          BlocBuilder<NotificationBloc, NotificationState>(
            builder: (context, state) {
              if (state is NotificationLoaded && state.unreadCount > 0) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${state.unreadCount} new',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      actions: [
        BlocBuilder<NotificationBloc, NotificationState>(
          builder: (context, state) {
            final hasNotifications = state is NotificationLoaded && state.notifications.isNotEmpty;
            final hasUnread = state is NotificationLoaded && state.unreadCount > 0;

            return PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'Notification options',
              onSelected: (value) {
                if (value == 'read_all') {
                  context.read<NotificationBloc>().add(const MarkAllNotificationsRead());
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All notifications marked as read'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else if (value == 'clear_all') {
                  _showClearAllDialog(context);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'read_all',
                  enabled: hasUnread,
                  child: Row(
                    children: [
                      Icon(
                        Icons.done_all_rounded,
                        size: 20,
                        color: hasUnread ? AppTheme.primaryBlue : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      const Text('Mark all as read'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'clear_all',
                  enabled: hasNotifications,
                  child: const Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded, size: 20, color: AppTheme.errorColor),
                      SizedBox(width: 12),
                      Text('Clear all notifications', style: TextStyle(color: AppTheme.errorColor)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFilterBar(List<NotificationModel> notifications, int unreadCount) {
    final paymentCount = notifications.where((n) => n.type == 'payment').length;
    final repairCount = notifications.where((n) => n.type == 'repair').length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('all', 'All (${notifications.length})', Icons.all_inbox_rounded),
            const SizedBox(width: 8),
            _buildFilterChip('unread', 'Unread ($unreadCount)', Icons.mark_email_unread_rounded),
            const SizedBox(width: 8),
            _buildFilterChip('payment', 'Payments ($paymentCount)', Icons.account_balance_wallet_rounded),
            const SizedBox(width: 8),
            _buildFilterChip('repair', 'Repairs ($repairCount)', Icons.build_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, IconData icon) {
    final isSelected = _selectedFilter == key;

    return ChoiceChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        color: isSelected ? Colors.white : AppTheme.gray700,
      ),
      avatar: Icon(
        icon,
        size: 15,
        color: isSelected ? Colors.white : AppTheme.gray500,
      ),
      selectedColor: AppTheme.primaryBlue,
      backgroundColor: AppTheme.gray100,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryBlue : Colors.transparent,
        ),
      ),
      showCheckmark: false,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedFilter = key);
        }
      },
    );
  }

  List<NotificationModel> _filterNotifications(List<NotificationModel> list) {
    switch (_selectedFilter) {
      case 'unread':
        return list.where((n) => !n.isRead).toList();
      case 'payment':
        return list.where((n) => n.type == 'payment').toList();
      case 'repair':
        return list.where((n) => n.type == 'repair').toList();
      case 'all':
      default:
        return list;
    }
  }

  Widget _buildNotificationItem(BuildContext context, NotificationModel notification) {
    final typeConfig = _getTypeConfig(notification.type);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.errorColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
      ),
      onDismissed: (_) {
        context.read<NotificationBloc>().add(DeleteNotification(notification.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification removed'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (!notification.isRead) {
            context.read<NotificationBloc>().add(MarkNotificationRead(notification.id));
          }
          _showNotificationDetailsModal(context, notification);
        },
        child: Container(
          decoration: BoxDecoration(
            color: notification.isRead ? Colors.white : AppTheme.primaryBlueLighter.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: notification.isRead ? AppTheme.gray200 : AppTheme.primaryBlue.withValues(alpha: 0.3),
              width: notification.isRead ? 1 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Badge
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  typeConfig.icon,
                  color: typeConfig.iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: notification.isRead ? FontWeight.w600 : FontWeight.w700,
                              color: AppTheme.gray900,
                            ),
                          ),
                        ),
                        if (!notification.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.gray600,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 13,
                              color: AppTheme.gray400,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              notification.timeAgo,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.gray500,
                              ),
                            ),
                          ],
                        ),
                        if (typeConfig.actionLabel != null)
                          Text(
                            typeConfig.actionLabel!,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBlue,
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

  void _showNotificationDetailsModal(BuildContext context, NotificationModel notification) {
    final typeConfig = _getTypeConfig(notification.type);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.gray300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Header with icon
                Row(
                  children: [
                    Icon(
                      typeConfig.icon,
                      color: typeConfig.iconColor,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notification.title,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.gray900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            notification.timeAgo,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.gray500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),

                // Full Message
                Text(
                  notification.message,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppTheme.gray800,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  children: [
                    if (typeConfig.route != null)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(modalContext);
                            Navigator.pushNamed(context, typeConfig.route!);
                          },
                          icon: Icon(typeConfig.icon, size: 18),
                          label: Text(typeConfig.actionLabel ?? 'View Details'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    if (typeConfig.route != null) const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(modalContext);
                        context.read<NotificationBloc>().add(DeleteNotification(notification.id));
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.errorColor),
                      label: const Text('Delete', style: TextStyle(color: AppTheme.errorColor)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.errorColor),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showClearAllDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Clear all notifications?',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Text(
            'This action will permanently delete all your notifications.',
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.gray600),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<NotificationBloc>().add(const ClearAllNotifications());
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All notifications cleared'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications_off_outlined,
              size: 56,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(height: 20),
            Text(
              _selectedFilter == 'all'
                  ? 'No notifications yet'
                  : 'No $_selectedFilter notifications',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.gray900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "You're all caught up! Updates regarding rent payments, repairs, and leases will appear here.",
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppTheme.gray500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: AppTheme.errorColor),
            const SizedBox(height: 16),
            Text(
              'Failed to load notifications',
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: AppTheme.gray600),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                context.read<NotificationBloc>().add(const LoadNotifications());
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _TypeConfig _getTypeConfig(String type) {
    switch (type.toLowerCase()) {
      case 'payment':
        return _TypeConfig(
          icon: Icons.receipt_long_rounded,
          iconColor: const Color(0xFF10B981),
          backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.12),
          actionLabel: 'View Payment',
          route: AppRoutes.paymentHistory,
        );
      case 'repair':
      case 'maintenance':
        return _TypeConfig(
          icon: Icons.build_rounded,
          iconColor: const Color(0xFFF59E0B),
          backgroundColor: const Color(0xFFF59E0B).withValues(alpha: 0.12),
          actionLabel: 'View Repairs',
          route: AppRoutes.repairRequests,
        );
      case 'lease':
        return _TypeConfig(
          icon: Icons.description_rounded,
          iconColor: const Color(0xFF2563EB),
          backgroundColor: const Color(0xFF2563EB).withValues(alpha: 0.12),
          actionLabel: 'View Leases',
          route: AppRoutes.myLeases,
        );
      case 'enquiry':
        return _TypeConfig(
          icon: Icons.forum_rounded,
          iconColor: const Color(0xFF8B5CF6),
          backgroundColor: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
          actionLabel: 'View Enquiries',
          route: AppRoutes.enquiries,
        );
      case 'overpayment':
        return _TypeConfig(
          icon: Icons.warning_amber_rounded,
          iconColor: const Color(0xFFEF4444),
          backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.12),
          actionLabel: 'View Payment',
          route: AppRoutes.paymentHistory,
        );
      case 'general':
      default:
        return _TypeConfig(
          icon: Icons.notifications_active_rounded,
          iconColor: const Color(0xFF3B82F6),
          backgroundColor: const Color(0xFF3B82F6).withValues(alpha: 0.12),
          actionLabel: null,
          route: null,
        );
    }
  }
}

class _TypeConfig {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String? actionLabel;
  final String? route;

  _TypeConfig({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    this.actionLabel,
    this.route,
  });
}
