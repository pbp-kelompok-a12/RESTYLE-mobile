import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/screens/profile_screen.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import 'create_post_sheet.dart';
import 'post_detail_sheet.dart';
import 'public_profile_screen.dart';
import '../../auth/services/auth_service.dart';
import '../widgets/community_post_card.dart';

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

  Future<void> _openAuthorProfile(String authorUsername) async {
    var currentUsername = _currentUsername;

    // Ambil username jika belum tersedia.
    if (currentUsername == null || currentUsername.isEmpty) {
      try {
        final profile = await _authService.getProfile();
        currentUsername = profile.username;

        if (!mounted) return;

        setState(() {
          _currentUsername = currentUsername;
        });
      } catch (error) {
        if (mounted) _showError(error);
        return;
      }
    }

    if (!mounted) return;

    // Jika username adalah milik sendiri.
    if (authorUsername == currentUsername) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const ProfileScreen(showAppBar: true),
        ),
      );
    } else {
      // Jika username milik pengguna lain.
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PublicProfileScreen(username: authorUsername),
        ),
      );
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

    final toast = AppToast.show(
      context,
      'Deleting post…',
      type: AppToastType.loading,
    );
    try {
      await _communityService.deletePost(post.id);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      await _refreshPosts();
      toast.update('Post deleted successfully.', type: AppToastType.success);
    } catch (error) {
      if (mounted) {
        _showError(error, toast: toast);
      } else {
        toast.dismiss();
      }
    }
  }

  Future<void> _toggleLike(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating like…',
      type: AppToastType.loading,
    );
    try {
      await _communityService.togglePostLike(post.id);
      await _refreshPosts();
      toast.update(
        post.isLiked ? 'Like removed.' : 'Post liked.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) {
        _showError(error, toast: toast);
      } else {
        toast.dismiss();
      }
    }
  }

  Future<void> _toggleSave(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating saved posts…',
      type: AppToastType.loading,
    );
    try {
      await _communityService.togglePostSave(post.id);
      await _refreshPosts();
      toast.update(
        post.isSaved ? 'Post removed from saved.' : 'Post saved.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) {
        _showError(error, toast: toast);
      } else {
        toast.dismiss();
      }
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
                        itemBuilder: (context, index) => CommunityPostCard(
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
                          onAuthorTap: () => _openAuthorProfile(
                            filteredPosts[index].authorUsername,
                          ),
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
