
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import '../widgets/post_photo_carousel.dart';
import '../utils/community_time.dart';
import 'tagged_item_detail.dart';

class CommunityPostCard extends StatefulWidget {
  const CommunityPostCard({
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
  State<CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<CommunityPostCard> {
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
        : formatCommunityTime(post.createdAt);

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
