import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import '../widgets/post_photo_carousel.dart';
import 'follow_list_screen.dart';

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
    setState(() => _followBusy = true);
    try {
      final result = await _service.toggleFollow(widget.username);

      if (!mounted) return;

      setState(() {
        _following = result;
        _profileLoaded = false;
        _profileFuture = _service.getUserProfile(widget.username);
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _followBusy = false);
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
                    children: posts
                        .map(
                          (post) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.whiteSolid,
                              border: Border.all(
                                color: AppColors.azurePoloBlue,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(post.content),
                                if (post.images.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  PostPhotoCarousel(
                                    key: ValueKey(post.id),
                                    images: post.images,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                        .toList(),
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
