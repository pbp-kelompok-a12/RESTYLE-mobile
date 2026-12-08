import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/community_user.dart';
import '../services/community_service.dart';
import 'public_profile_screen.dart';

class FollowListScreen extends StatefulWidget {
  const FollowListScreen({
    required this.username,
    this.initialIndex = 0,
    super.key,
  });

  final String username;
  final int initialIndex;

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen>
    with SingleTickerProviderStateMixin {
  final CommunityService _service = CommunityService();

  late final TabController _tabController;

  late Future<List<CommunityUser>> _followersFuture;
  late Future<List<CommunityUser>> _followingFuture;

  final Set<String> _busyUsers = {};

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialIndex,
    );

    _load();
  }

  void _load() {
    _followersFuture = _service.getFollowers(widget.username);

    _followingFuture = _service.getFollowing(widget.username);
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    setState(_load);

    try {
      await Future.wait([_followersFuture, _followingFuture]);
    } catch (_) {
      // FutureBuilder displays the error.
    }
  }

  Future<void> _toggleFollow(CommunityUser user) async {
    if (user.isSelf || _busyUsers.contains(user.username)) {
      return;
    }

    setState(() {
      _busyUsers.add(user.username);
    });

    final toast = AppToast.show(
      context,
      'Updating follow…',
      type: AppToastType.loading,
    );
    try {
      final following = await _service.toggleFollow(user.username);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      await _refresh();
      toast.update(
        following
            ? 'Following @${user.username}.'
            : 'Unfollowed @${user.username}.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
        return;
      }
      toast.update(
        error.toString().replaceFirst('Exception: ', ''),
        type: AppToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyUsers.remove(user.username);
        });
      }
    }
  }

  Future<void> _openProfile(CommunityUser user) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfileScreen(username: user.username),
      ),
    );

    if (mounted) {
      await _refresh();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _buildUserTile(CommunityUser user) {
    final hasAvatar = user.avatarUrl?.isNotEmpty ?? false;

    final isBusy = _busyUsers.contains(user.username);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(color: AppColors.azurePoloBlue),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openProfile(user),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: AppColors.yellowPeachYellow,
                    foregroundImage: hasAvatar
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                    onForegroundImageError: hasAvatar ? (_, _) {} : null,
                    child: Text(
                      user.username.isNotEmpty
                          ? user.username.characters.first.toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '@${user.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (!user.isSelf) ...[
            const SizedBox(width: 8),

            SizedBox(
              width: 106,
              child: FilledButton(
                onPressed: isBusy ? null : () => _toggleFollow(user),

                style: FilledButton.styleFrom(
                  backgroundColor: user.isFollowing
                      ? AppColors.yellowPeachYellow
                      : AppColors.azureSanMarino,

                  foregroundColor: user.isFollowing
                      ? AppColors.azureMartinique
                      : AppColors.whiteSolid,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),

                  shape: const StadiumBorder(),
                ),

                child: isBusy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        user.isFollowing ? 'Following' : 'Follow',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],

          if (user.isSelf)
            const Text('You', style: TextStyle(color: AppColors.azureDolphin)),
        ],
      ),
    );
  }

  Widget _buildList(Future<List<CommunityUser>> future, String emptyMessage) {
    return FutureBuilder<List<CommunityUser>>(
      future: future,

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.azureSanMarino),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 36,
                    color: AppColors.azureDolphin,
                  ),

                  const SizedBox(height: 12),

                  SelectableText(
                    'Error: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),

                const Icon(
                  Icons.people_outline_rounded,
                  size: 48,
                  color: AppColors.azurePoloBlue,
                ),

                const SizedBox(height: 12),

                Center(
                  child: Text(
                    emptyMessage,
                    style: const TextStyle(color: AppColors.azureDolphin),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.all(16),

            itemCount: users.length,

            itemBuilder: (context, index) {
              return _buildUserTile(users[index]);
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,

      appBar: AppBar(
        backgroundColor: AppColors.orangeLinen,
        foregroundColor: AppColors.azureMartinique,

        title: Text(
          '@${widget.username}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),

        bottom: TabBar(
          controller: _tabController,

          labelColor: AppColors.azureSanMarino,
          unselectedLabelColor: AppColors.azureDolphin,

          indicatorColor: AppColors.azureSanMarino,
          indicatorWeight: 3,

          tabs: const [
            Tab(text: 'Followers'),
            Tab(text: 'Following'),
          ],
        ),
      ),

      body: TabBarView(
        controller: _tabController,
        children: [
          _buildList(_followersFuture, 'No followers yet.'),

          _buildList(_followingFuture, 'Not following anyone yet.'),
        ],
      ),
    );
  }
}
