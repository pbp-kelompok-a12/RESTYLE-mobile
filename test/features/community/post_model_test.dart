import 'package:flutter_test/flutter_test.dart';
import 'package:restyle_mobile/features/community/models/post.dart';

void main() {
  group('CommunityPost.fromJson', () {
    test('reads the token API post shape including photos and closet tags', () {
      final post = CommunityPost.fromJson({
        'id': 12,
        'author_id': 4,
        'author_username': 'restyle.member',
        'author_avatar_url': 'https://example.test/avatar.png',
        'content': 'Weekend outfit',
        'created_at': '2026-11-30T10:30:00Z',
        'likes_count': 3,
        'comments_count': 2,
        'is_liked': true,
        'is_saved': false,
        'images': [
          {'id': 1, 'url': 'https://example.test/post.png'},
        ],
        'tagged_items': [
          {
            'id': 8,
            'name': 'Blue Skirt',
            'category': 'Bottom',
            'color': 'Blue',
            'photo_url': 'https://example.test/skirt.png',
          },
        ],
      });

      expect(post.id, 12);
      expect(post.authorId, 4);
      expect(post.imageUrl, 'https://example.test/post.png');
      expect(post.likesCount, 3);
      expect(post.isLiked, isTrue);
      expect(post.isSaved, isFalse);
      expect(post.taggedItems.single.name, 'Blue Skirt');
      expect(post.outfitTags, ['Blue Skirt']);
    });

    test('keeps absent optional fields empty instead of inventing values', () {
      final post = CommunityPost.fromJson({
        'id': '3',
        'author_username': 'member',
        'content': 'Hello',
        'likes_count': '1',
        'comments_count': 0,
      });

      expect(post.id, 3);
      expect(post.createdAt, isNull);
      expect(post.imageUrl, isNull);
      expect(post.taggedItems, isEmpty);
    });
  });

  test('CommunityComment parses one level of replies', () {
    final comment = CommunityComment.fromJson({
      'id': 9,
      'post_id': 12,
      'author_username': 'jawa',
      'content': 'Nice look',
      'likes_count': 1,
      'replies': [
        {
          'id': 10,
          'post_id': 12,
          'parent_id': 9,
          'author_username': 'restyle.member',
          'content': 'Thank you!',
          'likes_count': 0,
          'replies': [],
        },
      ],
    });

    expect(comment.replies.single.parentId, 9);
    expect(comment.replies.single.content, 'Thank you!');
  });
}
