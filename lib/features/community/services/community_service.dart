import 'dart:convert';
import 'dart:typed_data';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../models/post.dart';
import '../models/community_user.dart';

class CommunityPostDetail {
  const CommunityPostDetail({required this.post, required this.comments});

  final CommunityPost post;
  final List<CommunityComment> comments;
}

class CommunityService {
  final ApiClient _apiClient = ApiClient();
  bool _mobileApiAvailable = false;

  bool get mobileApiAvailable => _mobileApiAvailable;

  static Uri _uri(String suffix, [Map<String, String>? query]) {
    final base = Uri.parse(ApiConstants.baseUrl);
    return base
        .resolve('/community/api/mobile/v1/$suffix')
        .replace(queryParameters: query);
  }

  Future<List<CommunityPost>> getPosts({
    String tab = 'for-you',
    String query = '',
  }) async {
    final params = <String, String>{'tab': tab};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    try {
      final response = await _apiClient.get(
        _uri('posts/', params).toString(),
        authenticated: true,
      );
      _mobileApiAvailable = true;
      final posts = response['posts'] as List<dynamic>? ?? const [];
      return posts
          .map(
            (post) =>
                CommunityPost.fromJson(Map<String, dynamic>.from(post as Map)),
          )
          .toList();
    } catch (error) {
      final errorMessage = error.toString();

      final isEndpointUnavailable =
          errorMessage.contains('HTTP 404') ||
          errorMessage.contains('Unexpected token') ||
          errorMessage.contains('not valid JSON');

      if (tab != 'for-you' || !isEndpointUnavailable) {
        rethrow;
      }
      _mobileApiAvailable = false;
      final response = await _apiClient.get(_legacyFeedUri().toString());
      final posts = response['posts'] as List<dynamic>? ?? const [];
      return posts
          .map(
            (post) =>
                CommunityPost.fromJson(Map<String, dynamic>.from(post as Map)),
          )
          .toList();
    }
  }

  static Uri _legacyFeedUri() =>
      Uri.parse(ApiConstants.baseUrl).resolve('/community/api/v1/posts/');

  Future<CommunityPostDetail> getPost(int id) async {
    final response = await _apiClient.get(
      _uri('posts/$id/').toString(),
      authenticated: true,
    );
    final comments = response['comments'] as List<dynamic>? ?? const [];
    return CommunityPostDetail(
      post: CommunityPost.fromJson(response),
      comments: comments
          .map(
            (comment) => CommunityComment.fromJson(
              Map<String, dynamic>.from(comment as Map),
            ),
          )
          .toList(),
    );
  }

  Future<List<CommunityTaggedItem>> getClosetItems() async {
    final response = await _apiClient.get(
      _uri('closet/').toString(),
      authenticated: true,
    );
    final items = response['items'] as List<dynamic>? ?? const [];
    return items
        .map(
          (item) => CommunityTaggedItem.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getStats() {
    return _apiClient.get(_uri('stats/').toString(), authenticated: true);
  }

  Future<CommunityPost> createPost({
    required String content,
    required List<int> taggedItemIds,
    Uint8List? photoBytes,
    String? photoName,
    List<ApiUpload> photos = const [],
  }) async {
    final uploads = <ApiUpload>[
      ...photos,
      if (photoBytes != null)
        ApiUpload(
          fieldName: 'photos',
          fileName: photoName ?? 'community-photo.jpg',
          bytes: photoBytes,
        ),
    ];
    final fields = <String, dynamic>{
      'content': content,
      'tagged_items': jsonEncode(taggedItemIds),
    };
    final response = uploads.isEmpty
        ? await _apiClient.post(
            _uri('posts/').toString(),
            body: fields,
            authenticated: true,
          )
        : await _apiClient.postMultipartData(
            _uri('posts/').toString(),
            fields: fields,
            files: uploads,
            authenticated: true,
          );
    return CommunityPost.fromJson(response);
  }

  Future<CommunityComment> createComment({
    required int postId,
    required String content,
    int? parentId,
    List<int> taggedItemIds = const [],
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final fields = <String, dynamic>{
      'content': content,
      'tagged_items': jsonEncode(taggedItemIds),
    };
    if (parentId != null) fields['parent'] = parentId;
    final response = photoBytes == null
        ? await _apiClient.post(
            _uri('posts/$postId/comments/').toString(),
            body: fields,
            authenticated: true,
          )
        : await _apiClient.postMultipartData(
            _uri('posts/$postId/comments/').toString(),
            fields: fields,
            files: [
              ApiUpload(
                fieldName: 'photo',
                fileName: photoName ?? 'community-reply.jpg',
                bytes: photoBytes,
              ),
            ],
            authenticated: true,
          );
    return CommunityComment.fromJson(response);
  }

  Future<bool> togglePostLike(int postId) async {
    final response = await _apiClient.post(
      _uri('posts/$postId/like/').toString(),
      authenticated: true,
    );
    return response['active'] == true;
  }

  Future<bool> togglePostSave(int postId) async {
    final response = await _apiClient.post(
      _uri('posts/$postId/save/').toString(),
      authenticated: true,
    );
    return response['active'] == true;
  }

  Future<void> updateComment({
    required int commentId,
    required String content,
    List<int>? taggedItemIds,
    Uint8List? photoBytes,
    String? photoName,
    bool removePhoto = false,
  }) async {
    final fields = <String, dynamic>{
      'content': content,
      'remove_photo': removePhoto,
    };

    if (taggedItemIds != null) {
      fields['tagged_items'] = jsonEncode(taggedItemIds);
    }

    final url = _uri('comments/$commentId/').toString();

    if (photoBytes != null) {
      await _apiClient.patchMultipartData(
        url,
        fields: fields,
        files: [
          ApiUpload(
            fieldName: 'photo',
            fileName: photoName ?? 'community-reply.jpg',
            bytes: photoBytes,
          ),
        ],
        authenticated: true,
      );
    } else {
      await _apiClient.patch(url, body: fields, authenticated: true);
    }
  }

  Future<void> deleteComment(int commentId) async {
    await _apiClient.delete(
      _uri('comments/$commentId/').toString(),
      authenticated: true,
    );
  }

  Future<bool> toggleCommentLike(int commentId) async {
    final response = await _apiClient.post(
      _uri('comments/$commentId/like/').toString(),
      authenticated: true,
    );
    return response['active'] == true;
  }

  Future<bool> toggleFollow(String username) async {
    final response = await _apiClient.post(
      _uri('users/${Uri.encodeComponent(username)}/follow/').toString(),
      authenticated: true,
    );
    return response['active'] == true;
  }

  Future<Map<String, dynamic>> getUserProfile(String username) {
    return _apiClient.get(
      _uri('users/${Uri.encodeComponent(username)}/').toString(),
      authenticated: true,
    );
  }

  Future<void> updatePost({
    required int postId,
    required String content,
    List<int>? taggedItemIds,
    List<int> removePhotoIds = const [],
    List<ApiUpload> photos = const [],
  }) async {
    final fields = <String, dynamic>{
      'content': content,
      if (taggedItemIds != null) 'tagged_items': jsonEncode(taggedItemIds),
      if (removePhotoIds.isNotEmpty)
        'remove_photos': jsonEncode(removePhotoIds),
    };
    final url = _uri('posts/$postId/').toString();
    if (photos.isEmpty) {
      await _apiClient.patch(url, body: fields, authenticated: true);
    } else {
      await _apiClient.patchMultipartData(
        url,
        fields: fields,
        files: photos,
        authenticated: true,
      );
    }
  }

  Future<List<CommunityUser>> getFollowers(String username) async {
    final response = await _apiClient.get(
      _uri('users/${Uri.encodeComponent(username)}/followers/').toString(),
      authenticated: true,
    );

    final users = response['users'] as List<dynamic>? ?? [];

    return users
        .map(
          (user) =>
              CommunityUser.fromJson(Map<String, dynamic>.from(user as Map)),
        )
        .toList();
  }

  Future<List<CommunityUser>> getFollowing(String username) async {
    final response = await _apiClient.get(
      _uri('users/${Uri.encodeComponent(username)}/following/').toString(),
      authenticated: true,
    );

    final users = response['users'] as List<dynamic>? ?? [];

    return users
        .map(
          (user) =>
              CommunityUser.fromJson(Map<String, dynamic>.from(user as Map)),
        )
        .toList();
  }

  Future<void> deletePost(int postId) async {
    await _apiClient.delete(
      _uri('posts/$postId/').toString(),
      authenticated: true,
    );
  }
}
