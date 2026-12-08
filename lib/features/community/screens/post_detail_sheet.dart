import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../auth/services/auth_service.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import '../widgets/comment_composer.dart';
import '../widgets/tagged_item_detail.dart';
import '../widgets/post_photo_carousel.dart';
import '../utils/community_time.dart';

class PostDetailSheet extends StatefulWidget {
  const PostDetailSheet({required this.postId, super.key});

  final int postId;

  @override
  State<PostDetailSheet> createState() => _PostDetailSheetState();
}

class _PostDetailSheetState extends State<PostDetailSheet> {
  final CommunityService _service = CommunityService();
  final AuthService _authService = AuthService();
  String? _currentUsername;
  String? _currentAvatarUrl;
  bool _postActionBusy = false;
  final GlobalKey _repliesKey = GlobalKey();
  bool _isDeletingComment = false;

  bool _isOwnComment(CommunityComment comment) {
    return _currentUsername != null &&
        _currentUsername!.isNotEmpty &&
        comment.authorUsername == _currentUsername;
  }

  Future<void> _loadCurrentUser() async {
    try {
      final profile = await _authService.getProfile();
      if (!mounted) return;
      setState(() => _currentUsername = profile.username);
      final communityProfile = await _service.getUserProfile(profile.username);
      if (!mounted) return;
      setState(
        () => _currentAvatarUrl = communityProfile['avatar_url']?.toString(),
      );
    } catch (error) {
      debugPrint('Unable to load current user: $error');
    }
  }

  late Future<CommunityPostDetail> _detailFuture;
  @override
  void initState() {
    super.initState();
    _load();
    _loadCurrentUser();
  }

  void _load() => _detailFuture = _service.getPost(widget.postId);

  Future<void> _reload() async {
    if (!mounted) return;
    setState(_load);
    try {
      await _detailFuture;
    } catch (_) {}
  }

  Future<void> _openCommentComposer({
    CommunityComment? replyTo,
    CommunityComment? initialComment,
  }) async {
    if (initialComment != null && !_isOwnComment(initialComment)) return;
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.whiteSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CommentComposer(
        postId: widget.postId,
        replyTo: replyTo,
        initialComment: initialComment,
      ),
    );

    if (created == true && mounted) {
      await _reload();
    }
  }

  void _replyTo(CommunityComment comment) {
    _openCommentComposer(replyTo: comment);
  }

  Future<void> _editComment(CommunityComment comment) async {
    if (!_isOwnComment(comment) || _isDeletingComment) return;
    await _openCommentComposer(initialComment: comment);
  }

  Future<void> _deleteComment(CommunityComment comment) async {
    if (!_isOwnComment(comment) || _isDeletingComment) return;
    final isReply = comment.parentId != null;
    AppToastHandle? toast;
    _isDeletingComment = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(isReply ? 'Delete reply?' : 'Delete comment?'),
          content: Text(
            isReply
                ? 'This action cannot be undone.'
                : 'This comment and any replies will be deleted permanently.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.redCherry,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || !_isOwnComment(comment)) return;

      toast = AppToast.show(
        context,
        isReply ? 'Deleting reply…' : 'Deleting comment…',
        type: AppToastType.loading,
      );
      await _service.deleteComment(comment.id);
      if (!mounted) {
        toast.dismiss();
        return;
      }
      await _reload();
      toast.update(
        isReply ? 'Reply deleted.' : 'Comment deleted.',
        type: AppToastType.success,
      );
    } catch (error) {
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
    } finally {
      _isDeletingComment = false;
    }
  }

  Future<void> _likeComment(CommunityComment comment) async {
    final toast = AppToast.show(
      context,
      'Updating comment like…',
      type: AppToastType.loading,
    );
    try {
      await _service.toggleCommentLike(comment.id);
      await _reload();
      toast.update(
        comment.isLiked ? 'Comment liked.' : 'Like removed.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) {
        toast.update(
          error.toString().replaceFirst('Exception: ', ''),
          type: AppToastType.error,
        );
      } else {
        toast.dismiss();
      }
    }
  }

  Future<void> _postAction(bool save) async {
    if (_postActionBusy) return;
    setState(() => _postActionBusy = true);
    final toast = AppToast.show(
      context,
      save ? 'Updating saved posts…' : 'Updating like…',
      type: AppToastType.loading,
    );
    try {
      if (save) {
        await _service.togglePostSave(widget.postId);
      } else {
        await _service.togglePostLike(widget.postId);
      }
      await _reload();
      toast.update(
        save ? 'Saved posts updated.' : 'Like updated.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (mounted) {
        toast.update(
          error.toString().replaceFirst('Exception: ', ''),
          type: AppToastType.error,
        );
      } else {
        toast.dismiss();
      }
    } finally {
      if (mounted) setState(() => _postActionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Post & replies',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.azureMartinique,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh comments',
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<CommunityPostDetail>(
                future: _detailFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              snapshot.error?.toString() ?? 'Post unavailable.',
                            ),
                          ),
                          TextButton(
                            onPressed: _reload,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  final detail = snapshot.data!;
                  final post = detail.post;
                  final comments = _oldestFirst(detail.comments);
                  final countLabel =
                      '${post.commentsCount} ${post.commentsCount == 1 ? 'reply' : 'replies'}';
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.whiteSolid,
                          border: Border.all(color: AppColors.azurePoloBlue),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ThreadAvatar(
                                  username: post.authorUsername,
                                  url: post.authorAvatarUrl,
                                  radius: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _ThreadAuthor(
                                        username: post.authorUsername,
                                        date: formatCommunityTime(
                                          post.createdAt,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        post.content,
                                        style: const TextStyle(
                                          color: AppColors.azureMartinique,
                                          fontSize: 16,
                                          height: 1.4,
                                        ),
                                      ),
                                      if (post.images.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 420,
                                            ),
                                            child: PostPhotoCarousel(
                                              key: ValueKey(post.id),
                                              images: post.images,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (post.taggedItems.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        _ThreadTags(items: post.taggedItems),
                                      ],
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 2,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          TextButton.icon(
                                            onPressed: _postActionBusy
                                                ? null
                                                : () => _postAction(false),
                                            icon: Icon(
                                              post.isLiked
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                        .favorite_border_rounded,
                                              size: 19,
                                              color: post.isLiked
                                                  ? AppColors.redCherry
                                                  : AppColors.azureMartinique,
                                            ),
                                            label: Text('${post.likesCount}'),
                                            style: _actionStyle(),
                                          ),
                                          TextButton.icon(
                                            onPressed: () {
                                              final target =
                                                  _repliesKey.currentContext;
                                              if (target != null) {
                                                Scrollable.ensureVisible(
                                                  target,
                                                  duration: const Duration(
                                                    milliseconds: 250,
                                                  ),
                                                );
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 18,
                                            ),
                                            label: Text(countLabel),
                                            style: _actionStyle(
                                              color: AppColors.azureSanMarino,
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: _postActionBusy
                                                ? null
                                                : () => _postAction(true),
                                            icon: Icon(
                                              post.isSaved
                                                  ? Icons.bookmark_rounded
                                                  : Icons
                                                        .bookmark_border_rounded,
                                              size: 19,
                                            ),
                                            label: Text(
                                              post.isSaved ? 'Saved' : 'Save',
                                            ),
                                            style: _actionStyle(
                                              background: post.isSaved
                                                  ? AppColors.yellowPeachYellow
                                                  : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(color: AppColors.orangePearlBrush),
                            Padding(
                              key: _repliesKey,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      countLabel,
                                      style: const TextStyle(
                                        color: AppColors.azureDolphin,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    'Oldest first',
                                    style: TextStyle(
                                      color: AppColors.azureDolphin,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (comments.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Center(
                                  child: Text(
                                    'No replies yet. Start the conversation.',
                                    style: TextStyle(
                                      color: AppColors.azureDolphin,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ...comments.map(
                                (comment) => _CommentTile(
                                  comment: comment,
                                  onReply: _replyTo,
                                  onLike: _likeComment,
                                  onEdit: _editComment,
                                  onDelete: _deleteComment,
                                  isOwner: _isOwnComment,
                                ),
                              ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _ThreadAvatar(
                                  username: _currentUsername ?? '',
                                  url: _currentAvatarUrl,
                                  radius: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _openCommentComposer(),
                                    borderRadius: BorderRadius.circular(32),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.orangeLinen,
                                        border: Border.all(
                                          color: AppColors.orangePearlBrush,
                                        ),
                                        borderRadius: BorderRadius.circular(32),
                                      ),
                                      child: const Text(
                                        'Write a reply...',
                                        style: TextStyle(
                                          color: AppColors.azureDolphin,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

ButtonStyle _actionStyle({
  Color color = AppColors.azureMartinique,
  Color? background,
}) => TextButton.styleFrom(
  foregroundColor: color,
  backgroundColor: background,
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  shape: const StadiumBorder(),
);

List<CommunityComment> _oldestFirst(List<CommunityComment> source) =>
    [...source]..sort((a, b) {
      final result = (a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      return result == 0 ? a.id.compareTo(b.id) : result;
    });

class _ThreadAvatar extends StatelessWidget {
  const _ThreadAvatar({required this.username, this.url, required this.radius});
  final String username;
  final String? url;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.yellowPeachYellow,
      child: username.isEmpty
          ? const Icon(Icons.person_outline)
          : Text(
              username.characters.first.toUpperCase(),
              style: const TextStyle(color: AppColors.azureMartinique),
            ),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url!,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _ThreadAuthor extends StatelessWidget {
  const _ThreadAuthor({required this.username, required this.date});
  final String username;
  final String date;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        '@$username',
        style: const TextStyle(
          color: AppColors.azureMartinique,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (date.isNotEmpty)
        Text(
          date,
          style: const TextStyle(color: AppColors.azureDolphin, fontSize: 12),
        ),
    ],
  );
}

class _ThreadTags extends StatelessWidget {
  const _ThreadTags({required this.items});
  final List<CommunityTaggedItem> items;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: items
        .map(
          (item) => ActionChip(
            onPressed: () => showTaggedItemDetail(context, item),
            backgroundColor: AppColors.orangeLinen,
            side: const BorderSide(color: AppColors.orangePearlBrush),
            avatar: _ThreadAvatar(
              username: item.name,
              url: item.photoUrl,
              radius: 10,
            ),
            label: Text(
              item.name,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.azureMartinique,
              ),
            ),
          ),
        )
        .toList(),
  );
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onReply,
    required this.onLike,
    required this.onEdit,
    required this.onDelete,
    required this.isOwner,
    this.isNested = false,
  });
  final CommunityComment comment;
  final ValueChanged<CommunityComment> onReply, onLike, onEdit, onDelete;
  final bool Function(CommunityComment) isOwner;
  final bool isNested;

  @override
  Widget build(BuildContext context) {
    final own = isOwner(comment);
    final label = comment.parentId == null ? 'comment' : 'reply';
    return Padding(
      padding: EdgeInsets.only(left: isNested ? 18 : 0, top: 10, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ThreadAvatar(
            username: comment.authorUsername,
            url: comment.authorAvatarUrl,
            radius: 17,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ThreadAuthor(
                  username: comment.authorUsername,
                  date: formatCommunityTime(comment.createdAt),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: own
                        ? AppColors.yellowPeachYellow
                        : AppColors.orangeLinen,
                    border: Border.all(color: AppColors.orangePearlBrush),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    comment.content,
                    style: const TextStyle(
                      color: AppColors.azureMartinique,
                      height: 1.4,
                    ),
                  ),
                ),
                if (comment.photoUrl?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      comment.photoUrl!,
                      width: 240,
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 80,
                        child: Center(
                          child: Icon(Icons.image_not_supported_outlined),
                        ),
                      ),
                    ),
                  ),
                ],
                if (comment.taggedItems.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _ThreadTags(items: comment.taggedItems),
                ],
                Wrap(
                  spacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => onLike(comment),
                      icon: Icon(
                        comment.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: comment.isLiked
                            ? AppColors.redCherry
                            : AppColors.azureMartinique,
                      ),
                      label: Text('${comment.likesCount}'),
                      style: _actionStyle(),
                    ),
                    TextButton(
                      onPressed: () => onReply(comment),
                      style: _actionStyle(),
                      child: const Text('Reply'),
                    ),
                    if (own)
                      PopupMenuButton<String>(
                        tooltip: 'Comment options',
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          color: AppColors.azureMartinique,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEdit(comment);
                          } else if (value == 'delete') {
                            onDelete(comment);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit $label'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete $label',
                              style: const TextStyle(
                                color: AppColors.redCherry,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                ..._oldestFirst(comment.replies).map(
                  (reply) => _CommentTile(
                    comment: reply,
                    onReply: onReply,
                    onLike: onLike,
                    onEdit: onEdit,
                    onDelete: onDelete,
                    isOwner: isOwner,
                    isNested: true,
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
