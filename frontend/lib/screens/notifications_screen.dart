// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';
import 'package:reviseai_live/services/social_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late SocialService _service;
  late Future<({List<AppNotification> notifications, int unreadCount})> _future;

  @override
  void initState() {
    super.initState();
    _service = SocialService(apiService: ApiService.instance);
    _reload();
  }

  void _reload() {
    setState(() {
      _future = _service.getNotifications();
    });
  }

  Future<void> _markAllRead() async {
    try {
      await _service.markNotificationsRead();
      _reload();
      if (mounted) AppFeedback.success(context, 'Toutes les notifications marquées comme lues');
    } catch (e) {
      if (mounted) AppFeedback.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Hero gradient
          Container(
            height: 200,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF003034), Color(0xFF00677F)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          '🔔 Notifications',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _markAllRead,
                        child: const Text(
                          'Tout marquer lu',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Content
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: FutureBuilder<({List<AppNotification> notifications, int unreadCount})>(
                      future: _future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: AppColors.secondary),
                          );
                        }
                        if (snapshot.hasError) {
                          return _ErrorState(
                            error: snapshot.error.toString(),
                            onRetry: _reload,
                          );
                        }
                        final notifications = snapshot.data?.notifications ?? [];
                        if (notifications.isEmpty) {
                          return const _EmptyState();
                        }
                        return RefreshIndicator(
                          color: AppColors.secondary,
                          onRefresh: () async => _reload(),
                          child: _NotificationList(
                            notifications: notifications,
                            onTap: (notif) => _handleTap(notif),
                          ),
                        );
                      },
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

  void _handleTap(AppNotification notif) {
    switch (notif.notifType) {
      case 'friend_request':
        Navigator.of(context).pushNamed('/friends');
        break;
      case 'challenge_received':
      case 'challenge_completed':
        Navigator.of(context).pushNamed('/challenges');
        break;
      default:
        break;
    }
  }
}

// ─────────────────────────────────────────────
//  Notification list
// ─────────────────────────────────────────────

class _NotificationList extends StatelessWidget {
  final List<AppNotification> notifications;
  final void Function(AppNotification) onTap;

  const _NotificationList({required this.notifications, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = notifications.where((n) => !n.isRead).toList();
    final read = notifications.where((n) => n.isRead).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (unread.isNotEmpty) ...[
          _SectionLabel(label: 'Non lues (${unread.length})'),
          const SizedBox(height: 8),
          for (final n in unread) ...[
            _NotifTile(notif: n, onTap: () => onTap(n)),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
        ],
        if (read.isNotEmpty) ...[
          _SectionLabel(label: 'Lues'),
          const SizedBox(height: 8),
          for (final n in read) ...[
            _NotifTile(notif: n, onTap: () => onTap(n)),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: caption.copyWith(
        color: AppColors.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final AppNotification notif;
  final VoidCallback onTap;

  const _NotifTile({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final iconData = _iconForType(notif.notifType);
    final iconColor = _colorForType(notif.notifType);
    final sender = notif.sender;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notif.isRead ? Colors.white : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notif.isRead
                ? AppColors.outlineVariant
                : AppColors.secondary.withOpacity(0.3),
          ),
          boxShadow: softShadow(blur: 6),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar or icon
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.surfaceContainer,
                  backgroundImage: (sender != null && sender.avatarUrl.isNotEmpty)
                      ? NetworkImage(sender.avatarUrl)
                      : null,
                  child: (sender == null || sender.avatarUrl.isEmpty)
                      ? Icon(iconData, color: iconColor, size: 22)
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: iconColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Icon(iconData, color: Colors.white, size: 10),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notif.title,
                    style: labelMd.copyWith(
                      fontSize: 13,
                      color: notif.isRead
                          ? AppColors.onSurface
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notif.message,
                    style: caption.copyWith(color: AppColors.onSurfaceVariant),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeAgo(notif.createdAt),
                    style: caption.copyWith(
                      color: AppColors.outline,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (!notif.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4, left: 6),
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'friend_request':
        return Icons.person_add;
      case 'friend_accepted':
        return Icons.check_circle;
      case 'challenge_received':
        return Icons.sports_esports;
      case 'challenge_completed':
        return Icons.emoji_events;
      default:
        return Icons.star;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'friend_request':
        return AppColors.secondary;
      case 'friend_accepted':
        return const Color(0xFF0D9488);
      case 'challenge_received':
        return Colors.orange;
      case 'challenge_completed':
        return Colors.amber.shade700;
      default:
        return Colors.purple;
    }
  }
}

// ─────────────────────────────────────────────
//  Empty / Error states
// ─────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔔', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'Aucune notification pour l\'instant.',
              style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              error,
              style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),
            PrimaryButton(text: 'Réessayer', icon: Icons.refresh, onTap: onRetry),
          ],
        ),
      ),
    );
  }
}
