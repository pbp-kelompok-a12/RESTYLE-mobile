import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import '../services/community_service.dart';
import '../widgets/comment_composer.dart';
import '../widgets/tagged_item_detail.dart';

class PostDetailSheet extends StatefulWidget {
  const PostDetailSheet({required this.postId, super.key});

  final int postId;

  @override
  State<PostDetailSheet> createState() => _PostDetailSheetState();
}

class _PostDetailSheetState extends State<PostDetailSheet> {
  final CommunityService _service = CommunityService();

  late Future<CommunityPostDetail> _detailFuture;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _detailFuture = _service.getPost(widget.postId);

  Future<void> _reload() async {
    setState(_load);
    try {
      await _detailFuture;
    } catch (_) {}
  }

  Future<void> _openCommentComposer({CommunityComment? replyTo}) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.whiteSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CommentComposer(postId: widget.postId, replyTo: replyTo),
    );

    if (created == true && mounted) {
      await _reload();
    }
  }

  void _replyTo(CommunityComment comment) {
    _openCommentComposer(replyTo: comment);
  }

  Future<void> _likeComment(CommunityComment comment) async {
    try {
      await _service.toggleCommentLike(comment.id);
      await _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Post & replies',
                      style: TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh comments',
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh_rounded),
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
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(snapshot.error.toString()),
                            TextButton(
                              onPressed: _reload,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final detail = snapshot.data!;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    children: [
                      Text(
                        '@${detail.post.authorUsername}',
                        style: const TextStyle(
                          color: AppColors.azureSanMarino,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail.post.content,
                        style: const TextStyle(
                          color: AppColors.azureMartinique,
                          fontSize: 17,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Replies',
                              style: TextStyle(
                                color: AppColors.azureMartinique,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${detail.post.commentsCount}',
                            style: const TextStyle(
                              color: AppColors.azureDolphin,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (detail.comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'No replies yet. Start the conversation.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.azureDolphin),
                          ),
                        )
                      else
                        ...detail.comments.map(
                          (comment) => _CommentTile(
                            comment: comment,
                            onReply: _replyTo,
                            onLike: _likeComment,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: InkWell(
                onTap: () => _openCommentComposer(),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.whiteSolid,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.azurePoloBlue),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Write a comment...',
                          style: TextStyle(
                            color: AppColors.azureDolphin,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.image_outlined,
                        color: AppColors.azureSanMarino,
                        size: 21,
                      ),
                      SizedBox(width: 12),
                      Icon(
                        Icons.checkroom_rounded,
                        color: AppColors.azureSanMarino,
                        size: 21,
                      ),
                      SizedBox(width: 12),
                      Icon(
                        Icons.send_rounded,
                        color: AppColors.azureSanMarino,
                        size: 21,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onReply,
    required this.onLike,
    this.isNested = false,
  });

  final CommunityComment comment;
  final ValueChanged<CommunityComment> onReply;
  final ValueChanged<CommunityComment> onLike;
  final bool isNested;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: isNested ? 24 : 0, top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.yellowPeachYellow,
                backgroundImage: comment.authorAvatarUrl == null
                    ? null
                    : NetworkImage(comment.authorAvatarUrl!),
                child: comment.authorAvatarUrl == null
                    ? Text(
                        comment.authorUsername.characters.first.toUpperCase(),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '@${comment.authorUsername}',
                  style: const TextStyle(
                    color: AppColors.azureMartinique,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: comment.isLiked ? 'Unlike reply' : 'Like reply',
                visualDensity: VisualDensity.compact,
                onPressed: () => onLike(comment),
                icon: Icon(
                  comment.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: comment.isLiked
                      ? AppColors.redCherry
                      : AppColors.azureMartinique,
                  size: 19,
                ),
              ),
              Text('${comment.likesCount}'),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40, top: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.orangeLinen,
                border: Border.all(color: AppColors.orangePearlBrush),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                comment.content,
                style: const TextStyle(color: AppColors.azureMartinique),
              ),
            ),
          ),

          // Display comment photo.
          if (comment.photoUrl != null && comment.photoUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  comment.photoUrl!,
                  width: 240,
                  height: 180,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    width: 240,
                    height: 120,
                    color: AppColors.orangePearlBrush,
                    child: const Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: AppColors.azureDolphin,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Display tagged closet items.
          if (comment.taggedItems.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: comment.taggedItems.map((item) {
                  return ActionChip(
                    onPressed: () => showTaggedItemDetail(context, item),
                    backgroundColor: AppColors.orangeLinen,
                    side: const BorderSide(color: AppColors.orangePearlBrush),
                    avatar: item.photoUrl != null && item.photoUrl!.isNotEmpty
                        ? CircleAvatar(
                            backgroundImage: NetworkImage(item.photoUrl!),
                            onBackgroundImageError: (_, _) {},
                          )
                        : const Icon(
                            Icons.checkroom_rounded,
                            size: 17,
                            color: AppColors.azureSanMarino,
                          ),
                    label: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.azureMartinique,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

          Padding(
            padding: const EdgeInsets.only(left: 38),
            child: TextButton(
              onPressed: () => onReply(comment),
              child: const Text('Reply'),
            ),
          ),
          ...comment.replies.map(
            (reply) => _CommentTile(
              comment: reply,
              onReply: onReply,
              onLike: onLike,
              isNested: true,
            ),
          ),
        ],
      ),
    );
  }
}
