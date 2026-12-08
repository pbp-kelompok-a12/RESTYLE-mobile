import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import '../widgets/community_post_card.dart';
import 'create_post_sheet.dart';
import 'follow_list_screen.dart';
import 'post_detail_sheet.dart';

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({required this.username, super.key});

  final String username;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final CommunityService _service = CommunityService();
  late Future<Map<String, dynamic>> _profileFuture;
  late Future<List<CommunityPost>> _postsFuture;
  bool _following = false;
  bool _followBusy = false;
  bool _profileLoaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _profileLoaded = false;
    _profileFuture = _service.getUserProfile(widget.username);
    _postsFuture = _service
        .getPosts(query: widget.username)
        .then(
          (posts) => posts
              .where((post) => post.authorUsername == widget.username)
              .toList(),
        );
  }

  Future<void> _openFollowList(int initialIndex) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowListScreen(
          username: widget.username,
          initialIndex: initialIndex,
        ),
      ),
    );

    if (!mounted) return;

    setState(_load);
  }

  Future<void> _toggleFollow() async {
    final toast = AppToast.show(
      context,
      'Updating follow…',
      type: AppToastType.loading,
    );
    setState(() => _followBusy = true);
    try {
      final result = await _service.toggleFollow(widget.username);

      if (!mounted) return;

      setState(() {
        _following = result;
        _profileLoaded = false;
        _profileFuture = _service.getUserProfile(widget.username);
      });
      toast.update(
        result
            ? 'Following @${widget.username}.'
            : 'Unfollowed @${widget.username}.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) {
        _showError(error, toast: toast);
      } else {
        toast.dismiss();
      }
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _refreshPosts() async {
    if (!mounted) return;

    setState(_load);

    try {
      await _postsFuture;
    } catch (_) {}
  }

  Future<void> _editPost(CommunityPost post) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.whiteSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          CreatePostSheet(initialPost: post, onCreated: _refreshPosts),
    );
  }

  Future<void> _openPost(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      showDragHandle: true,
      builder: (_) => PostDetailSheet(postId: post.id),
    );

    if (!mounted) return;

    await _refreshPosts();
  }

  Future<void> _deletePost(CommunityPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.whiteSolid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.redCherry,
          size: 36,
        ),
        title: const Text(
          'Delete post?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.azureMartinique,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'This post will be permanently deleted. '
          'This action cannot be undone.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.azureDolphin),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.redCherry,
              foregroundColor: AppColors.whiteSolid,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final toast = AppToast.show(
      context,
      'Deleting post…',
      type: AppToastType.loading,
    );
    try {
      await _service.deletePost(post.id);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      await _refreshPosts();
      toast.update('Post deleted successfully.', type: AppToastType.success);
    } catch (error) {
      _showError(error, toast: toast);
    }
  }

  Future<void> _toggleLike(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating like…',
      type: AppToastType.loading,
    );
    try {
      await _service.togglePostLike(post.id);
      await _refreshPosts();
      toast.update(
        post.isLiked ? 'Post liked.' : 'Like removed.',
        type: AppToastType.success,
      );
    } catch (error) {
      _showError(error, toast: toast);
    }
  }

  Future<void> _toggleSave(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating saved posts…',
      type: AppToastType.loading,
    );
    try {
      await _service.togglePostSave(post.id);
      await _refreshPosts();
      toast.update(
        post.isSaved ? 'Post saved.' : 'Post removed from saved.',
        type: AppToastType.success,
      );
    } catch (error) {
      _showError(error, toast: toast);
    }
  }

  void _showError(Object error, {AppToastHandle? toast}) {
    if (!mounted) {
      toast?.dismiss();
      return;
    }
    final message = error.toString().replaceFirst('Exception: ', '');
    if (toast != null) {
      toast.update(message, type: AppToastType.error);
    } else {
      AppToast.show(context, message, type: AppToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      appBar: AppBar(
        backgroundColor: AppColors.orangeLinen,
        foregroundColor: AppColors.azureMartinique,
        title: Text('@${widget.username}'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          final profile = snapshot.data!;
          final isSelf = profile['is_self'] == true;
          if (!_profileLoaded) {
            _following = profile['is_following'] == true;
            _profileLoaded = true;
          }
          final avatar = profile['avatar_url']?.toString();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.whiteSolid,
                  border: Border.all(color: AppColors.azurePoloBlue),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: AppColors.yellowPeachYellow,
                      backgroundImage: avatar == null || avatar.isEmpty
                          ? null
                          : NetworkImage(avatar),
                      child: avatar == null || avatar.isEmpty
                          ? Text(
                              widget.username.characters.first.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.azureMartinique,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '@${widget.username}',
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ProfileCount(
                          value: profile['posts_count'],
                          label: 'Posts',
                        ),
                        const SizedBox(width: 26),
                        InkWell(
                          onTap: () => _openFollowList(0),
                          borderRadius: BorderRadius.circular(10),
                          child: _ProfileCount(
                            value: profile['followers_count'],
                            label: 'Followers',
                          ),
                        ),
                        const SizedBox(width: 26),
                        InkWell(
                          onTap: () => _openFollowList(1),
                          borderRadius: BorderRadius.circular(10),
                          child: _ProfileCount(
                            value: profile['following_count'],
                            label: 'Following',
                          ),
                        ),
                      ],
                    ),
                    if (!isSelf) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _followBusy ? null : _toggleFollow,
                        icon: _followBusy
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _following
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                              ),
                        label: Text(_following ? 'Following' : 'Follow'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _following
                              ? AppColors.yellowPeachYellow
                              : AppColors.azureSanMarino,
                          foregroundColor: _following
                              ? AppColors.azureMartinique
                              : AppColors.whiteSolid,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Posts',
                style: TextStyle(
                  color: AppColors.azureMartinique,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<CommunityPost>>(
                future: _postsFuture,
                builder: (context, postsSnapshot) {
                  if (postsSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final posts = postsSnapshot.data ?? const [];
                  if (postsSnapshot.hasError || posts.isEmpty) {
                    return const Text(
                      'No posts yet.',
                      style: TextStyle(color: AppColors.azureDolphin),
                    );
                  }

                  return Column(
                    children: posts.map((post) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: CommunityPostCard(
                          key: ValueKey(post.id),
                          post: post,

                          // Comment
                          onCommentsTap: _service.mobileApiAvailable
                              ? () => _openPost(post)
                              : null,

                          // Like
                          onLike: _service.mobileApiAvailable
                              ? () => _toggleLike(post)
                              : null,

                          // Save
                          onSave: _service.mobileApiAvailable
                              ? () => _toggleSave(post)
                              : null,

                          // Author
                          onAuthorTap: null,

                          // Edit: hanya pemilik postingan
                          onEdit: isSelf && _service.mobileApiAvailable
                              ? () => _editPost(post)
                              : null,

                          // Delete: hanya pemilik postingan
                          onDelete: isSelf && _service.mobileApiAvailable
                              ? () => _deletePost(post)
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileCount extends StatelessWidget {
  const _ProfileCount({required this.value, required this.label});

  final dynamic value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value?.toString() ?? '0',
          style: const TextStyle(
            color: AppColors.azureMartinique,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        Text(label, style: const TextStyle(color: AppColors.azureDolphin)),
      ],
    );
  }
}
