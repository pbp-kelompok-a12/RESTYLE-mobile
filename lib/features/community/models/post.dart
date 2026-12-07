class CommunityPostImage {
  final int? id;
  final String url;

  const CommunityPostImage({required this.id, required this.url});
}

class CommunityPost {
  final int id;
  final String authorUsername;
  final String content;
  final int likesCount;
  final int commentsCount;
  final DateTime? createdAt;
  final String? imageUrl;
  final List<CommunityPostImage> images;
  final String? authorAvatarUrl;
  final List<String> outfitTags;
  final List<CommunityTaggedItem> taggedItems;
  final bool isLiked;
  final bool isSaved;
  final int? authorId;

  const CommunityPost({
    required this.id,
    required this.authorUsername,
    required this.content,
    required this.likesCount,
    required this.commentsCount,
    required this.createdAt,
    this.imageUrl,
    this.images = const [],
    this.authorAvatarUrl,
    this.outfitTags = const [],
    this.taggedItems = const [],
    this.isLiked = false,
    this.isSaved = false,
    this.authorId,
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final tagValue =
        json['outfit_tags'] ??
        json['tags'] ??
        json['tagged_items'] ??
        json['clothing_items'];
    final rawItems = json['tagged_items'];
    final rawImages = json['images'];
    final images = <CommunityPostImage>[];
    if (rawImages is List) {
      for (final raw in rawImages) {
        final url = _toOptionalString(raw);
        if (url != null && url.isNotEmpty) {
          images.add(
            CommunityPostImage(
              id: raw is Map ? _toNullableInt(raw['id']) : null,
              url: url,
            ),
          );
        }
      }
    }
    final fallback = _toOptionalString(
      json['image_url'] ?? json['photo_url'] ?? json['image'] ?? json['photo'],
    );
    if (images.isEmpty && fallback != null && fallback.isNotEmpty) {
      images.add(CommunityPostImage(id: null, url: fallback));
    }
    final imageUrl = images.isEmpty ? null : images.first.url;

    return CommunityPost(
      id: _toInt(json['id']),
      authorUsername:
          (json['author_username'] ??
                  (json['author'] is Map ? json['author']['username'] : null) ??
                  '')
              .toString(),
      content: (json['content'] ?? json['caption'] ?? '').toString(),
      likesCount: _toInt(json['likes_count'] ?? json['like_count']),
      commentsCount: _toInt(json['comments_count'] ?? json['comment_count']),
      createdAt: DateTime.tryParse(
        (json['created_at'] ?? json['date_posted'] ?? '').toString(),
      ),
      imageUrl: imageUrl,
      images: images,
      authorAvatarUrl: _toOptionalString(
        json['author_avatar'] ??
            json['author_avatar_url'] ??
            (json['author'] is Map
                ? json['author']['profile_picture'] ?? json['author']['avatar']
                : null),
      ),
      outfitTags: _toTags(tagValue),
      taggedItems: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => CommunityTaggedItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      isLiked: json['is_liked'] == true,
      isSaved: json['is_saved'] == true,
      authorId: _toNullableInt(json['author_id']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _toNullableInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _toOptionalString(dynamic value) {
    if (value == null) return null;
    if (value is Map) {
      final nested = value['url'] ?? value['image_url'];
      return nested?.toString();
    }
    final result = value.toString();
    return result.isEmpty ? null : result;
  }

  static List<String> _toTags(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((tag) {
          if (tag is Map) {
            return (tag['name'] ?? tag['item_name'] ?? tag['title'] ?? '')
                .toString();
          }
          return tag.toString();
        })
        .where((tag) => tag.isNotEmpty)
        .toList();
  }
}

class CommunityTaggedItem {
  final int id;
  final String name;
  final String category;
  final String color;
  final String material;
  final List<String> styles;
  final String store;
  final String purchaseLink;
  final String? photoUrl;

  const CommunityTaggedItem({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    this.material = '',
    this.styles = const [],
    this.store = '',
    this.purchaseLink = '',
    this.photoUrl,
  });

  factory CommunityTaggedItem.fromJson(Map<String, dynamic> json) {
    final rawStyles = json['styles'];

    return CommunityTaggedItem(
      id: CommunityPost._toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? json['category_key'] ?? '').toString(),
      color: (json['color'] ?? json['color_key'] ?? '').toString(),
      material: (json['material'] ?? '').toString(),
      styles: rawStyles is List
          ? rawStyles.map((value) => value.toString()).toList()
          : const [],
      store: (json['store'] ?? '').toString(),
      purchaseLink: (json['purchase_link'] ?? '').toString(),
      photoUrl: CommunityPost._toOptionalString(
        json['photo_url'] ?? json['image_url'],
      ),
    );
  }
}

class CommunityComment {
  final int id;
  final int postId;
  final int? parentId;
  final String authorUsername;
  final String? authorAvatarUrl;
  final String content;
  final String? photoUrl;
  final DateTime? createdAt;
  final int likesCount;
  final bool isLiked;
  final List<CommunityTaggedItem> taggedItems;
  final List<CommunityComment> replies;

  const CommunityComment({
    required this.id,
    required this.postId,
    required this.authorUsername,
    required this.content,
    required this.likesCount,
    this.parentId,
    this.authorAvatarUrl,
    this.photoUrl,
    this.createdAt,
    this.isLiked = false,
    this.taggedItems = const [],
    this.replies = const [],
  });

  factory CommunityComment.fromJson(Map<String, dynamic> json) {
    return CommunityComment(
      id: CommunityPost._toInt(json['id']),
      postId: CommunityPost._toInt(json['post_id']),
      parentId: CommunityPost._toNullableInt(json['parent_id']),
      authorUsername: (json['author_username'] ?? '').toString(),
      authorAvatarUrl: CommunityPost._toOptionalString(
        json['author_avatar_url'],
      ),
      content: (json['content'] ?? '').toString(),
      photoUrl: CommunityPost._toOptionalString(json['photo_url']),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      likesCount: CommunityPost._toInt(json['likes_count']),
      isLiked: json['is_liked'] == true,
      taggedItems: (json['tagged_items'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                CommunityTaggedItem.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      replies: (json['replies'] as List<dynamic>? ?? const [])
          .map(
            (reply) => CommunityComment.fromJson(
              Map<String, dynamic>.from(reply as Map),
            ),
          )
          .toList(),
    );
  }
}
