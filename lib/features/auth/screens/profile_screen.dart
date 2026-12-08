import '../../community/services/community_service.dart';
import '../../community/screens/follow_list_screen.dart';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'style_quiz_screen.dart';

import '../../community/models/post.dart';
import '../../community/screens/create_post_sheet.dart';
import '../../community/screens/post_detail_sheet.dart';
import '../../community/widgets/community_post_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.showAppBar = false});

  final bool showAppBar;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final CommunityService _communityService = CommunityService();

  Map<String, dynamic>? _communityProfile;

  Future<List<CommunityPost>> _myPostsFuture = Future.value(
    const <CommunityPost>[],
  );

  UserProfile? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _authService.getProfile();
      Map<String, dynamic>? communityProfile;

      try {
        communityProfile = await _communityService.getUserProfile(
          profile.username,
        );
      } catch (e) {
        debugPrint('Failed to load community profile: $e');
      }
      final myPostsFuture = _communityService.getPosts(tab: 'mine');
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _communityProfile = communityProfile;
        _myPostsFuture = myPostsFuture;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshMyPosts() async {
    if (!mounted) return;

    final future = _communityService.getPosts(tab: 'mine');

    setState(() {
      _myPostsFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  Future<void> _editMyPost(CommunityPost post) async {
    if (_profile?.username != post.authorUsername) return;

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
          CreatePostSheet(initialPost: post, onCreated: _refreshMyPosts),
    );
  }

  Future<void> _openMyPost(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      showDragHandle: true,
      builder: (_) => PostDetailSheet(postId: post.id),
    );

    if (!mounted) return;

    await _refreshMyPosts();
  }

  Future<void> _toggleMyPostLike(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating like…',
      type: AppToastType.loading,
    );
    try {
      await _communityService.togglePostLike(post.id);
      await _refreshMyPosts();
      toast.update(
        post.isLiked ? 'Like removed.' : 'Post liked.',
        type: AppToastType.success,
      );
    } catch (error) {
      _showMyPostError(error, toast: toast);
    }
  }

  Future<void> _toggleMyPostSave(CommunityPost post) async {
    final toast = AppToast.show(
      context,
      'Updating saved posts…',
      type: AppToastType.loading,
    );
    try {
      await _communityService.togglePostSave(post.id);
      await _refreshMyPosts();
      toast.update(
        post.isSaved ? 'Post removed from saved.' : 'Post saved.',
        type: AppToastType.success,
      );
    } catch (error) {
      _showMyPostError(error, toast: toast);
    }
  }

  Future<void> _deleteMyPost(CommunityPost post) async {
    if (_profile?.username != post.authorUsername) return;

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
      await _communityService.deletePost(post.id);
      await _refreshMyPosts();

      if (!mounted) {
        toast.dismiss();
        return;
      }
      toast.update('Post deleted successfully.', type: AppToastType.success);
    } catch (error) {
      _showMyPostError(error, toast: toast);
    }
  }

  void _showMyPostError(Object error, {AppToastHandle? toast}) {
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

  Future<void> _openRetakeQuiz() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StyleQuizScreen(
          isRetake: true,
          initialGoal: _profile?.wardrobeGoal,
          initialStyle: _profile?.preferredStyle,
          initialPriority: _profile?.consciousShoppingPriority,
        ),
      ),
    );

    if (updated == true) {
      await _loadProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Style persona berhasil diperbarui!')),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await _authService.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  IconData _personaIcon(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('bold') || lower.contains('trend')) {
      return Icons.bolt_rounded;
    }
    if (lower.contains('vintage')) {
      return Icons.diamond_rounded;
    }
    if (lower.contains('casual') || lower.contains('everyday')) {
      return Icons.local_cafe_rounded;
    }
    return Icons.eco_rounded;
  }

  String _personaDescription(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('bold') || lower.contains('trend')) {
      return 'You love statement looks and fresh ideas. Restyling what you already own keeps your outfits exciting without the waste.';
    }
    if (lower.contains('vintage')) {
      return 'You see beauty in pre-loved pieces with history and character. Giving garments a second life keeps unique style alive and clothes out of landfills.';
    }
    if (lower.contains('casual') || lower.contains('everyday')) {
      return 'Comfort and ease lead your daily outfits. You gravitate toward reliable staples you reach for again and again without chasing short-lived trends.';
    }
    return 'You prioritize versatility and functionality in your wardrobe. By maximizing mix-and-match combinations, you actively reduce textile waste and make mindful fashion choices.';
  }

  Future<void> _openFollowList(int initialIndex) async {
    if (_profile == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowListScreen(
          username: _profile!.username,
          initialIndex: initialIndex,
        ),
      ),
    );

    if (!mounted) return;

    await _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: AppColors.orangeLinen,
              foregroundColor: AppColors.azureMartinique,
              title: const Text('My Profile'),
            )
          : null,
      backgroundColor: AppColors.orangeLinen,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _profile == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage ?? 'Profile gagal dimuat'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadProfile,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadProfile,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildProfileCard(_profile!),
                            const SizedBox(height: 18),

                            _buildCommunityStatsCard(),
                            const SizedBox(height: 24),

                            _buildMyPostsSection(),
                            const SizedBox(height: 24),

                            _buildPersonaCard(_profile!),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildProfileCard(UserProfile profile) {
    final initial = profile.username.isNotEmpty
        ? profile.username[0].toUpperCase()
        : 'U';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.azureMartinique, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.azureMartinique,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar bulat dengan inisial
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.azurePoloBlue.withValues(alpha: 0.45),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.azureSanMarino, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.azureSanMarino,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Detail User (Badge, Username, Email)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.orangeLinen,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.azureSanMarino),
                  ),
                  child: const Text(
                    'CONSCIOUS MEMBER',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppColors.azureSanMarino,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '@${profile.username}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.azureMartinique,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email.isEmpty ? 'No email registered' : profile.email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.azureDolphin,
                  ),
                ),
              ],
            ),
          ),

          // Tombol merah Log Out
          ElevatedButton(
            onPressed: _logout,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.redCherry,
              foregroundColor: AppColors.whiteSolid,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              elevation: 0,
            ),
            child: const Text(
              'Log Out',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyPostsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'MY POSTS',
              style: TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Your posts',
              style: TextStyle(color: AppColors.azureDolphin, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 14),

        FutureBuilder<List<CommunityPost>>(
          future: _myPostsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  children: [
                    const Text(
                      'Unable to load your posts.',
                      style: TextStyle(color: AppColors.azureDolphin),
                    ),
                    TextButton(
                      onPressed: _refreshMyPosts,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              );
            }

            final posts = snapshot.data ?? const <CommunityPost>[];

            if (posts.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.whiteSolid,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.azurePoloBlue),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 38,
                      color: AppColors.azureSanMarino,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No posts yet.',
                      style: TextStyle(
                        color: AppColors.azureMartinique,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Share your outfits and inspire others!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.azureDolphin,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: posts.map((post) {
                final isOwnPost = post.authorUsername == _profile?.username;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: CommunityPostCard(
                    key: ValueKey(post.id),
                    post: post,

                    onCommentsTap: _communityService.mobileApiAvailable
                        ? () => _openMyPost(post)
                        : null,

                    onLike: _communityService.mobileApiAvailable
                        ? () => _toggleMyPostLike(post)
                        : null,

                    onSave: _communityService.mobileApiAvailable
                        ? () => _toggleMyPostSave(post)
                        : null,

                    onAuthorTap: null,

                    onEdit: isOwnPost && _communityService.mobileApiAvailable
                        ? () => _editMyPost(post)
                        : null,

                    onDelete: isOwnPost && _communityService.mobileApiAvailable
                        ? () => _deleteMyPost(post)
                        : null,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCommunityStatsCard() {
    final stats = _communityProfile;

    if (stats == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.whiteSolid,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.azurePoloBlue),
        ),
        child: const Text(
          'Community statistics unavailable. Please refresh.',
          textAlign: TextAlign.center,
        ),
      );
    }

    int count(String key) => int.tryParse(stats[key]?.toString() ?? '') ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.azureMartinique, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.azureMartinique,
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR COMMUNITY',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.azureSanMarino,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _communityStat(count('posts_count'), 'Posts', null),
              _communityStat(
                count('followers_count'),
                'Followers',
                () => _openFollowList(0),
              ),
              _communityStat(
                count('following_count'),
                'Following',
                () => _openFollowList(1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _communityStat(int value, String label, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.azureMartinique,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.azureDolphin,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonaCard(UserProfile profile) {
    final personaTitle = profile.stylePersona.isEmpty
        ? 'The Conscious Minimalist'
        : profile.stylePersona;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.azureMartinique, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.azureMartinique,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ikon Persona Kuning
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.yellowPeachYellow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.azureMartinique,
                    width: 1.3,
                  ),
                ),
                child: Icon(
                  _personaIcon(personaTitle),
                  size: 24,
                  color: AppColors.azureMartinique,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YOUR STYLE PERSONA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.azureDolphin,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      personaTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.azureMartinique,
                      ),
                    ),
                  ],
                ),
              ),
              // Tombol Retake
              OutlinedButton.icon(
                onPressed: _openRetakeQuiz,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text(
                  'Retake',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.azureMartinique,
                  side: const BorderSide(
                    color: AppColors.azureMartinique,
                    width: 1.3,
                  ),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _personaDescription(personaTitle),
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.azureDolphin,
            ),
          ),
          const SizedBox(height: 16),

          // Chips: STYLE, PRIORITY, GOAL
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (profile.preferredStyle.isNotEmpty)
                _attributeChip('STYLE', profile.preferredStyle),
              if (profile.consciousShoppingPriority.isNotEmpty)
                _attributeChip('PRIORITY', profile.consciousShoppingPriority),
              if (profile.wardrobeGoal.isNotEmpty)
                _attributeChip('GOAL', profile.wardrobeGoal),
            ],
          ),
        ],
      ),
    );
  }

  Widget _attributeChip(String tag, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.orangeLinen,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.orangePearlBrush),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$tag  ',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.azureSanMarino,
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.azureMartinique,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
