import '../widgets/tagged_item_detail.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/screens/profile_screen.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import 'create_post_sheet.dart';
import 'post_detail_sheet.dart';
import 'public_profile_screen.dart';
import '../../auth/services/auth_service.dart';
import '../widgets/post_photo_carousel.dart';

class FeedScreen extends StatefulWidget {
  static const routeName = '/community';

  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final CommunityService _communityService = CommunityService();
  final AuthService _authService = AuthService();
  String? _currentUsername;
  final TextEditingController _searchController = TextEditingController();
  late Future<List<CommunityPost>> _postsFuture;
  late Future<Map<String, dynamic>> _statsFuture;
  Timer? _searchDebounce;
  String _searchQuery = '';
  String _section = 'all';
  String _feedTab = 'for-you';

  @override
  void initState() {
    super.initState();
    _statsFuture = _communityService.getStats();
    _loadPosts();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final profile = await _authService.getProfile();

      debugPrint('[Community] Current user: ${profile.username}');

      if (!mounted) return;

      setState(() {
        _currentUsername = profile.username;
      });
    } catch (error) {
      debugPrint('[Community] Failed to load user: $error');
    }
  }

  bool _isOwnPost(CommunityPost post) {
    final isOwner =
        _currentUsername != null &&
        _currentUsername!.isNotEmpty &&
        post.authorUsername == _currentUsername;

    debugPrint(
      '[Community Ownership] '
      'Post ID: ${post.id} | '
      'Author: ${post.authorUsername} | '
      'Current user: $_currentUsername | '
      'Owner: $isOwner | '
      'Mobile API: ${_communityService.mobileApiAvailable}',
    );

    return isOwner;
  }

  void _loadPosts() {
    _postsFuture = _communityService.getPosts(
      tab: _section == 'all' ? _feedTab : _section,
      query: _searchQuery,
    );
  }

  void _updateSearch(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(_loadPosts);
    });
  }

  Future<void> _refreshPosts() async {
    setState(() {
      _loadPosts();
      _statsFuture = _communityService.getStats();
    });
    try {
      await _postsFuture;
    } catch (_) {
      // FutureBuilder presents the request error and retry action.
    }
  }

  Future<void> _editPost(CommunityPost post) async {
    if (!_isOwnPost(post)) return;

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

  Future<void> _openComposer() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.whiteSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CreatePostSheet(onCreated: _refreshPosts),
    );
  }

  Future<void> _openPost(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      showDragHandle: true,
      builder: (context) => PostDetailSheet(postId: post.id),
    );
    _refreshPosts();
  }

  Future<void> _deletePost(CommunityPost post) async {
    if (!_isOwnPost(post)) return;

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
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.azureSanMarino,
              shape: const StadiumBorder(),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.redCherry,
              foregroundColor: AppColors.whiteSolid,
              shape: const StadiumBorder(),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (!_isOwnPost(post)) return;

    try {
      await _communityService.deletePost(post.id);

      if (!mounted) return;

      await _refreshPosts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post deleted successfully.')),
      );
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _toggleLike(CommunityPost post) async {
    try {
      await _communityService.togglePostLike(post.id);
      await _refreshPosts();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _toggleSave(CommunityPost post) async {
    try {
      await _communityService.togglePostSave(post.id);
      await _refreshPosts();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  List<CommunityPost> _filterPosts(List<CommunityPost> posts) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return posts;
    return posts.where((post) {
      return post.authorUsername.toLowerCase().contains(query) ||
          post.content.toLowerCase().contains(query) ||
          post.outfitTags.any((tag) => tag.toLowerCase().contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      body: SafeArea(
        child: FutureBuilder<List<CommunityPost>>(
          future: _postsFuture,
          builder: (context, snapshot) {
            final posts = snapshot.data ?? const <CommunityPost>[];
            final filteredPosts = _filterPosts(posts);

            return RefreshIndicator(
              color: AppColors.azureSanMarino,
              onRefresh: _refreshPosts,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _CommunityHeader(
                      controller: _searchController,
                      onSearchChanged: _updateSearch,
                      onRefreshTap: _refreshPosts,
                      onProfileTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: FutureBuilder<Map<String, dynamic>>(
                      future: _statsFuture,
                      builder: (context, stats) => _CommunityHero(
                        stats: stats.data,
                        mobileApiAvailable:
                            _communityService.mobileApiAvailable,
                        onNewPost: _communityService.mobileApiAvailable
                            ? _openComposer
                            : null,
                        onSavedTap: _communityService.mobileApiAvailable
                            ? () => setState(() {
                                _section = 'saved';
                                _loadPosts();
                              })
                            : null,
                      ),
                    ),
                  ),
                  if (snapshot.hasData && !_communityService.mobileApiAvailable)
                    const SliverToBoxAdapter(child: _LegacyApiNotice()),
                  SliverToBoxAdapter(
                    child: _CommunityTabs(
                      section: _section,
                      mobileApiAvailable: _communityService.mobileApiAvailable,
                      onSelect: (section) => setState(() {
                        _section = section;
                        _loadPosts();
                      }),
                      onNewPost: _communityService.mobileApiAvailable
                          ? _openComposer
                          : null,
                    ),
                  ),
                  if (_section == 'all')
                    SliverToBoxAdapter(
                      child: _RecommendationTabs(
                        selected: _feedTab,
                        mobileApiAvailable:
                            _communityService.mobileApiAvailable,
                        onSelect: (tab) => setState(() {
                          _feedTab = tab;
                          _loadPosts();
                        }),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                    child: _FeedHeading(
                      resultCount: filteredPosts.length,
                      isSearching: _searchQuery.trim().isNotEmpty,
                      section: _section,
                    ),
                  ),
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.azureSanMarino,
                        ),
                      ),
                    )
                  else if (snapshot.hasError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _FeedMessage(
                        icon: Icons.cloud_off_outlined,
                        title: 'Feed belum bisa dimuat',
                        message: snapshot.error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                        actionLabel: 'Coba lagi',
                        onAction: _refreshPosts,
                      ),
                    )
                  else if (filteredPosts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _FeedMessage(
                        icon: _searchQuery.isEmpty
                            ? Icons.style_outlined
                            : Icons.search_off_rounded,
                        title: _searchQuery.isEmpty
                            ? 'Belum ada post'
                            : 'Post tidak ditemukan',
                        message: _searchQuery.isEmpty
                            ? 'Jadilah yang pertama berbagi inspirasi outfit di komunitas.'
                            : 'Coba kata kunci lain untuk mencari post, tag, atau pengguna.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      sliver: SliverList.separated(
                        itemCount: filteredPosts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) => _PostCard(
                          key: ValueKey(filteredPosts[index].id),
                          post: filteredPosts[index],

                          onEdit:
                              _communityService.mobileApiAvailable &&
                                  _isOwnPost(filteredPosts[index])
                              ? () => _editPost(filteredPosts[index])
                              : null,

                          onDelete:
                              _communityService.mobileApiAvailable &&
                                  _isOwnPost(filteredPosts[index])
                              ? () => _deletePost(filteredPosts[index])
                              : null,
                          onCommentsTap: _communityService.mobileApiAvailable
                              ? () => _openPost(filteredPosts[index])
                              : null,
                          onLike: _communityService.mobileApiAvailable
                              ? () => _toggleLike(filteredPosts[index])
                              : null,
                          onSave: _communityService.mobileApiAvailable
                              ? () => _toggleSave(filteredPosts[index])
                              : null,
                          onAuthorTap: _communityService.mobileApiAvailable
                              ? () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PublicProfileScreen(
                                      username:
                                          filteredPosts[index].authorUsername,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({
    required this.controller,
    required this.onSearchChanged,
    required this.onRefreshTap,
    required this.onProfileTap,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefreshTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: const BoxDecoration(
          color: AppColors.azureSanMarino,
          borderRadius: BorderRadius.all(Radius.circular(30)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(child: _RestyleWordmark()),
                IconButton(
                  tooltip: 'Profil saya',
                  onPressed: onProfileTap,
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.yellowPeachYellow,
                    side: const BorderSide(
                      color: AppColors.yellowPeachYellow,
                      width: 1.5,
                    ),
                    minimumSize: const Size(46, 46),
                  ),
                  icon: const Icon(Icons.person_outline_rounded),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Muat ulang feed',
                  onPressed: onRefreshTap,
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.yellowPeachYellow,
                    side: const BorderSide(
                      color: AppColors.yellowPeachYellow,
                      width: 1.5,
                    ),
                    minimumSize: const Size(46, 46),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari post, tag, atau orang',
                hintStyle: const TextStyle(color: AppColors.azure57),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.azureSanMarino,
                ),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          controller.clear();
                          onSearchChanged('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: AppColors.whiteSolid,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestyleWordmark extends StatelessWidget {
  const _RestyleWordmark();

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: const TextSpan(
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
        ),
        children: [
          TextSpan(
            text: 'RE:',
            style: TextStyle(color: AppColors.greenEcoLeaf),
          ),
          TextSpan(
            text: 'STYLE',
            style: TextStyle(color: AppColors.whiteSolid),
          ),
        ],
      ),
    );
  }
}

class _CommunityHero extends StatelessWidget {
  const _CommunityHero({
    required this.stats,
    required this.mobileApiAvailable,
    required this.onNewPost,
    required this.onSavedTap,
  });

  final Map<String, dynamic>? stats;
  final bool mobileApiAvailable;
  final VoidCallback? onNewPost;
  final VoidCallback? onSavedTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: const BoxDecoration(
        color: AppColors.yellowPeachYellow,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.whiteSolid,
              border: Border.all(color: AppColors.azureSanMarino, width: 1.5),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'FASHION COMMUNITY',
              style: TextStyle(
                color: AppColors.azureSanMarino,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 17),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 29,
                height: 1.08,
                fontWeight: FontWeight.w900,
                letterSpacing: -.8,
              ),
              children: const [
                TextSpan(text: 'Share outfit ideas,\n'),
                TextSpan(
                  text: 'not shopping pressure.',
                  style: TextStyle(color: AppColors.azureSanMarino),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Temukan inspirasi styling dan ide mix & match dari komunitas RE:STYLE.',
            style: TextStyle(
              color: AppColors.azureDolphin,
              height: 1.45,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 18),
          if (mobileApiAvailable) ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: onNewPost,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New post'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.azureSanMarino,
                    foregroundColor: AppColors.whiteSolid,
                  ),
                ),
                OutlinedButton(
                  onPressed: onSavedTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.azureMartinique,
                    side: const BorderSide(color: AppColors.azureMartinique),
                  ),
                  child: const Text('My saved ideas'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _CommunityStat(
                  value: stats?['posts_this_week']?.toString() ?? '—',
                  label: 'Posts this week',
                ),
                _CommunityStat(
                  value: stats?['members']?.toString() ?? '—',
                  label: 'Members',
                ),
                _CommunityStat(
                  value: stats?['outfits_tagged']?.toString() ?? '—',
                  label: 'Outfits tagged',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CommunityTabs extends StatelessWidget {
  const _CommunityTabs({
    required this.section,
    required this.mobileApiAvailable,
    required this.onSelect,
    required this.onNewPost,
  });

  final String section;
  final bool mobileApiAvailable;
  final ValueChanged<String> onSelect;
  final VoidCallback? onNewPost;

  @override
  Widget build(BuildContext context) {
    final tabs = mobileApiAvailable
        ? const [
            ('all', 'All posts', Icons.home_rounded),
            ('mine', 'My posts', Icons.chat_bubble_outline_rounded),
            ('saved', 'Saved', Icons.bookmark_border_rounded),
          ]
        : const [('all', 'All posts', Icons.home_rounded)];
    return SizedBox(
      height: 66,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        children: [
          for (final tab in tabs) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(tab.$3, size: 18),
                label: Text(tab.$2),
                selected: section == tab.$1,
                onSelected: (_) => onSelect(tab.$1),
                selectedColor: AppColors.yellowPeachYellow,
                backgroundColor: AppColors.orangeLinen,
                side: const BorderSide(color: AppColors.orangePearlBrush),
                labelStyle: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (onNewPost != null)
            FilledButton(
              onPressed: onNewPost,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.azureSanMarino,
                foregroundColor: AppColors.whiteSolid,
              ),
              child: const Text('Post'),
            ),
        ],
      ),
    );
  }
}

class _RecommendationTabs extends StatelessWidget {
  const _RecommendationTabs({
    required this.selected,
    required this.mobileApiAvailable,
    required this.onSelect,
  });

  final String selected;
  final bool mobileApiAvailable;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final tab
            in mobileApiAvailable
                ? const [('for-you', 'For you'), ('following', 'Following')]
                : const [('for-you', 'For you')])
          Expanded(
            child: InkWell(
              onTap: () => onSelect(tab.$1),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected == tab.$1
                          ? AppColors.azureMartinique
                          : AppColors.orangePearlBrush,
                      width: selected == tab.$1 ? 3 : 1,
                    ),
                  ),
                ),
                child: Text(
                  tab.$2,
                  style: TextStyle(
                    color: AppColors.azureMartinique,
                    fontWeight: selected == tab.$1
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CommunityStat extends StatelessWidget {
  const _CommunityStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.azureSanMarino,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: AppColors.azureDolphin)),
      ],
    );
  }
}

class _FeedHeading extends StatelessWidget {
  const _FeedHeading({
    required this.resultCount,
    required this.isSearching,
    required this.section,
  });

  final int resultCount;
  final bool isSearching;
  final String section;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              isSearching
                  ? 'Hasil pencarian'
                  : switch (section) {
                      'mine' => 'My posts',
                      'saved' => 'Saved posts',
                      _ => 'Untuk kamu',
                    },
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '$resultCount post',
            style: const TextStyle(color: AppColors.azureDolphin, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LegacyApiNotice extends StatelessWidget {
  const _LegacyApiNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(color: AppColors.orangePearlBrush),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.azureSanMarino),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Feed dimuat dari API Django yang tersedia. Aksi post dan interaksi akan muncul setelah API Community mobile diperbarui di server.',
              style: TextStyle(color: AppColors.azureDolphin, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostCard extends StatefulWidget {
  const _PostCard({
    required this.post,
    required this.onCommentsTap,
    required this.onLike,
    required this.onSave,
    required this.onAuthorTap,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final CommunityPost post;
  final VoidCallback? onCommentsTap;
  final Future<void> Function()? onLike;
  final Future<void> Function()? onSave;
  final VoidCallback? onAuthorTap;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool _likeBusy = false;
  bool _saveBusy = false;

  Future<void> _run(
    Future<void> Function() action, {
    required bool like,
  }) async {
    setState(() {
      if (like) {
        _likeBusy = true;
      } else {
        _saveBusy = true;
      }
    });
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() {
          if (like) {
            _likeBusy = false;
          } else {
            _saveBusy = false;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final date = post.createdAt == null
        ? null
        : MaterialLocalizations.of(context)
              .formatShortDate(post.createdAt!.toLocal());

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(color: AppColors.azurePoloBlue, width: 1.2),
        borderRadius: BorderRadius.circular(23),
        boxShadow: const [
          BoxShadow(
            color: AppColors.azureMartinique6,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(
                imageUrl: post.authorAvatarUrl,
                username: post.authorUsername,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: widget.onAuthorTap,
                      child: Text(
                        '@${post.authorUsername}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.azureMartinique,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (date != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        date,
                        style: const TextStyle(
                          color: AppColors.azureDolphin,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (widget.onEdit != null || widget.onDelete != null)
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.azureMartinique,
                  ),
                  color: AppColors.whiteSolid,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      widget.onEdit?.call();
                    } else if (value == 'delete') {
                      widget.onDelete?.call();
                    }
                  },
                  itemBuilder: (_) => [
                    if (widget.onEdit != null)
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              color: AppColors.azureSanMarino,
                              size: 19,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Edit post',
                              style: TextStyle(
                                color: AppColors.azureMartinique,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (widget.onDelete != null)
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.redCherry,
                              size: 19,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Delete post',
                              style: TextStyle(color: AppColors.redCherry),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              post.content,
              style: const TextStyle(
                color: AppColors.azureMartinique,
                height: 1.45,
                fontSize: 16,
              ),
            ),
          ],
          if (post.images.isNotEmpty) ...[
            const SizedBox(height: 14),
            PostPhotoCarousel(key: ValueKey(post.id), images: post.images),
          ],
          if (post.taggedItems.isNotEmpty || post.outfitTags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: post.taggedItems.isNotEmpty
                  ? post.taggedItems
                        .map(
                          (item) => _OutfitTag(
                            label: item.name,
                            imageUrl: item.photoUrl,
                            onTap: () => showTaggedItemDetail(context, item),
                          ),
                        )
                        .toList()
                  : post.outfitTags
                        .map((tag) => _OutfitTag(label: tag))
                        .toList(),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.orangePearlBrush),
          const SizedBox(height: 10),
          Row(
            children: [
              if (widget.onLike != null)
                IconButton(
                  tooltip: post.isLiked ? 'Unlike post' : 'Like post',
                  visualDensity: VisualDensity.compact,
                  onPressed: _likeBusy
                      ? null
                      : () => _run(widget.onLike!, like: true),
                  icon: _likeBusy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          post.isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: post.isLiked
                              ? AppColors.redCherry
                              : AppColors.azureMartinique,
                        ),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.favorite_border_rounded,
                    color: AppColors.azureMartinique,
                    size: 20,
                  ),
                ),
              Text(
                '${post.likesCount}',
                style: const TextStyle(color: AppColors.azureDolphin),
              ),
              const SizedBox(width: 20),
              if (widget.onCommentsTap != null)
                InkWell(
                  onTap: widget.onCommentsTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: _CommentCount(post: post),
                  ),
                )
              else
                _CommentCount(post: post),
              const Spacer(),
              if (widget.onSave != null)
                TextButton.icon(
                  onPressed: _saveBusy
                      ? null
                      : () => _run(widget.onSave!, like: false),
                  icon: _saveBusy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          post.isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                  label: Text(post.isSaved ? 'Saved' : 'Save'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.azureMartinique,
                    backgroundColor: post.isSaved
                        ? AppColors.yellowPeachYellow
                        : Colors.transparent,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentCount extends StatelessWidget {
  const _CommentCount({required this.post});

  final CommunityPost post;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.mode_comment_outlined,
          color: AppColors.azureMartinique,
          size: 20,
        ),
        const SizedBox(width: 6),
        Text(
          '${post.commentsCount} komentar',
          style: const TextStyle(color: AppColors.azureDolphin),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.imageUrl, required this.username});

  final String? imageUrl;
  final String username;

  @override
  Widget build(BuildContext context) {
    final initial = username.isEmpty
        ? '?'
        : username.characters.first.toUpperCase();
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.yellowPeachYellow,
      foregroundColor: AppColors.azureMartinique,
      backgroundImage: imageUrl == null || imageUrl!.isEmpty
          ? null
          : NetworkImage(imageUrl!),
      onBackgroundImageError: imageUrl == null || imageUrl!.isEmpty
          ? null
          : (_, _) {},
      child: imageUrl == null || imageUrl!.isEmpty
          ? Text(initial, style: const TextStyle(fontWeight: FontWeight.w800))
          : null,
    );
  }
}

class _OutfitTag extends StatelessWidget {
  const _OutfitTag({required this.label, this.imageUrl, this.onTap});

  final String label;
  final String? imageUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
        decoration: BoxDecoration(
          color: AppColors.orangeLinen,
          border: Border.all(color: AppColors.orangePearlBrush),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageUrl != null && imageUrl!.isNotEmpty)
              ClipOval(
                child: Image.network(
                  imageUrl!,
                  width: 28,
                  height: 28,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 28,
                    height: 28,
                    child: Icon(Icons.checkroom_rounded, size: 16),
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Icon(
                  Icons.checkroom_rounded,
                  size: 18,
                  color: AppColors.azureSanMarino,
                ),
              ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedMessage extends StatelessWidget {
  const _FeedMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.azureSanMarino),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.azureDolphin,
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.azureSanMarino,
                  foregroundColor: AppColors.whiteSolid,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
