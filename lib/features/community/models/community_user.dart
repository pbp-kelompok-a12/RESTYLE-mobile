class CommunityUser {
  final int id;
  final String username;
  final String? avatarUrl;
  final bool isFollowing;
  final bool isSelf;

  const CommunityUser({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.isFollowing = false,
    this.isSelf = false,
  });

  factory CommunityUser.fromJson(Map<String, dynamic> json) {
    return CommunityUser(
      id: int.tryParse(json['id'].toString()) ?? 0,
      username: (json['username'] ?? '').toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isFollowing: json['is_following'] == true,
      isSelf: json['is_self'] == true,
    );
  }
}
