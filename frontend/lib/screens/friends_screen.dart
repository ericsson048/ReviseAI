// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';
import 'package:reviseai_live/services/friends_service.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({Key? key}) : super(key: key);

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late FriendsService _service;

  late Future<List<FriendUser>> _friendsFuture;
  late Future<List<FriendRequest>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _service = FriendsService(apiService: ApiService.instance);
    _reload();
  }

  void _reload() {
    setState(() {
      _friendsFuture = _service.getFriends();
      _requestsFuture = _service.getPendingRequests();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Hero gradient
          Container(
            height: 220,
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
                          '👥 Mes Amis',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // Refresh
                      IconButton(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                // Tab bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabs,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: AppColors.primary,
                      unselectedLabelColor: Colors.white,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      tabs: [
                        const Tab(text: '👥 Amis'),
                        _RequestsTab(future: _requestsFuture),
                        const Tab(text: '🔍 Chercher'),
                      ],
                    ),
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
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _FriendsTab(
                          future: _friendsFuture,
                          service: _service,
                          onChanged: _reload,
                        ),
                        _RequestsTab2(
                          future: _requestsFuture,
                          service: _service,
                          onChanged: _reload,
                        ),
                        _SearchTab(service: _service, onChanged: _reload),
                      ],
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

// ─────────────────────────────────────────────
//  TAB: AMIS
// ─────────────────────────────────────────────
class _FriendsTab extends StatelessWidget {
  final Future<List<FriendUser>> future;
  final FriendsService service;
  final VoidCallback onChanged;

  const _FriendsTab({
    required this.future,
    required this.service,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FriendUser>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.secondary));
        }
        if (snapshot.hasError) {
          return _ErrorState(error: snapshot.error.toString(), onRetry: onChanged);
        }
        final friends = snapshot.data ?? [];
        if (friends.isEmpty) {
          return _EmptyFriends(
            message: 'Tu n\'as pas encore d\'amis.\nUtilise la recherche pour en ajouter!',
            emoji: '👥',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: friends.length,
          itemBuilder: (context, i) => _FriendTile(
            user: friends[i],
            trailing: IconButton(
              icon: const Icon(Icons.person_remove_outlined, color: AppColors.error),
              tooltip: 'Supprimer',
              onPressed: () => _confirmRemove(context, friends[i]),
            ),
          ),
        );
      },
    );
  }

  void _confirmRemove(BuildContext context, FriendUser friend) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer cet ami ?'),
        content: Text('Retirer ${friend.displayName} de ta liste d\'amis ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await service.removeFriend(friend.friendshipId!);
                onChanged();
                if (context.mounted) {
                  AppFeedback.success(context, '${friend.displayName} retiré de tes amis');
                }
              } catch (e) {
                if (context.mounted) AppFeedback.error(context, e.toString());
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TAB: DEMANDES (badge)
// ─────────────────────────────────────────────
class _RequestsTab extends StatelessWidget {
  final Future<List<FriendRequest>> future;
  const _RequestsTab({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FriendRequest>>(
      future: future,
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Tab(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📬 Demandes'),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  TAB: DEMANDES (contenu)
// ─────────────────────────────────────────────
class _RequestsTab2 extends StatelessWidget {
  final Future<List<FriendRequest>> future;
  final FriendsService service;
  final VoidCallback onChanged;

  const _RequestsTab2({
    required this.future,
    required this.service,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FriendRequest>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.secondary));
        }
        if (snapshot.hasError) {
          return _ErrorState(error: snapshot.error.toString(), onRetry: onChanged);
        }
        final requests = snapshot.data ?? [];
        if (requests.isEmpty) {
          return const _EmptyFriends(
            message: 'Aucune demande d\'amitié en attente.',
            emoji: '📬',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: requests.length,
          itemBuilder: (context, i) {
            final req = requests[i];
            return _FriendTile(
              user: req.fromUser,
              subtitle: 'Veut être ton ami',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Accept
                  _ActionIconBtn(
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFF0D9488),
                    tooltip: 'Accepter',
                    onTap: () async {
                      try {
                        await service.acceptRequest(req.id);
                        onChanged();
                        if (context.mounted) {
                          AppFeedback.success(
                            context,
                            '${req.fromUser.displayName} ajouté à tes amis! 🎉',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) AppFeedback.error(context, e.toString());
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  // Decline
                  _ActionIconBtn(
                    icon: Icons.cancel_outlined,
                    color: AppColors.error,
                    tooltip: 'Refuser',
                    onTap: () async {
                      try {
                        await service.declineRequest(req.id);
                        onChanged();
                        if (context.mounted) {
                          AppFeedback.success(context, 'Demande refusée');
                        }
                      } catch (e) {
                        if (context.mounted) AppFeedback.error(context, e.toString());
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  TAB: RECHERCHE
// ─────────────────────────────────────────────
class _SearchTab extends StatefulWidget {
  final FriendsService service;
  final VoidCallback onChanged;

  const _SearchTab({required this.service, required this.onChanged});

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<FriendUser> _results = [];
  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _results = [];
        _error = '';
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() {
        _loading = true;
        _error = '';
      });
      try {
        final results = await widget.service.searchUsers(query.trim());
        if (mounted) setState(() => _results = results);
      } catch (e) {
        if (mounted) setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _controller,
            onChanged: _onSearch,
            autofocus: false,
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou @username...',
              prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _onSearch('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.secondary, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        // Results
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.secondary))
              : _error.isNotEmpty
                  ? _ErrorState(error: _error, onRetry: () => _onSearch(_controller.text))
                  : _results.isEmpty
                      ? _EmptySearch(hasQuery: _controller.text.length >= 2)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                          itemCount: _results.length,
                          itemBuilder: (context, i) {
                            final user = _results[i];
                            return _FriendTile(
                              user: user,
                              trailing: _FriendActionButton(
                                status: user.friendshipStatus ?? 'none',
                                onAdd: () async {
                                  try {
                                    await widget.service.sendFriendRequest(user.id);
                                    widget.onChanged();
                                    // Update local state
                                    setState(() {
                                      _results[i] = FriendUser(
                                        id: user.id,
                                        username: user.username,
                                        firstName: user.firstName,
                                        lastName: user.lastName,
                                        avatarUrl: user.avatarUrl,
                                        xpPoints: user.xpPoints,
                                        streakDays: user.streakDays,
                                        role: user.role,
                                        friendshipStatus: 'pending_sent',
                                      );
                                    });
                                    if (context.mounted) {
                                      AppFeedback.success(
                                        context,
                                        'Demande envoyée à ${user.displayName}!',
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      AppFeedback.error(
                                        context,
                                        e.toString().replaceAll('Exception: ', ''),
                                      );
                                    }
                                  }
                                },
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  SHARED WIDGETS
// ─────────────────────────────────────────────

class _FriendTile extends StatelessWidget {
  final FriendUser user;
  final Widget? trailing;
  final String? subtitle;

  const _FriendTile({required this.user, this.trailing, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: softShadow(blur: 8),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.surfaceContainer,
            backgroundImage: user.avatarUrl.isNotEmpty
                ? NetworkImage(user.avatarUrl)
                : null,
            child: user.avatarUrl.isEmpty
                ? Text(
                    user.displayName.isNotEmpty
                        ? user.displayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: labelMd.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle ?? '@${user.username}',
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.stars, size: 12, color: Colors.amber),
                    const SizedBox(width: 3),
                    Text(
                      '${user.xpPoints} XP',
                      style: caption.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.local_fire_department, size: 12, color: Colors.orange),
                    const SizedBox(width: 3),
                    Text(
                      '${user.streakDays}j',
                      style: caption.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _FriendActionButton extends StatelessWidget {
  final String status;
  final VoidCallback onAdd;

  const _FriendActionButton({required this.status, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'accepted':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF0D9488).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF0D9488).withOpacity(0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check, size: 14, color: Color(0xFF0D9488)),
              SizedBox(width: 4),
              Text('Amis', style: TextStyle(color: Color(0xFF0D9488), fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      case 'pending_sent':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.orange.withOpacity(0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hourglass_top, size: 14, color: Colors.orange),
              SizedBox(width: 4),
              Text('En attente', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      case 'pending_received':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.secondary.withOpacity(0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mail_outline, size: 14, color: AppColors.secondary),
              SizedBox(width: 4),
              Text('Répondre', style: TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      default:
        return GestureDetector(
          onTap: onAdd,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF003034), Color(0xFF00677F)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_add_outlined, size: 14, color: Colors.white),
                SizedBox(width: 5),
                Text('Ajouter', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
    }
  }
}

class _ActionIconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionIconBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}

class _EmptyFriends extends StatelessWidget {
  final String message;
  final String emoji;
  const _EmptyFriends({required this.message, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              message,
              style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  final bool hasQuery;
  const _EmptySearch({required this.hasQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              hasQuery ? '😕' : '🔍',
              style: const TextStyle(fontSize: 56),
            ),
            const SizedBox(height: 16),
            Text(
              hasQuery
                  ? 'Aucun utilisateur trouvé.\nEssaie un autre nom.'
                  : 'Tape au moins 2 caractères\npour rechercher un ami.',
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
