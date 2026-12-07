String formatCommunityTime(DateTime? dateTime) {
  if (dateTime == null) return '';

  final difference = DateTime.now().difference(dateTime);

  if (difference.inMinutes < 1) {
    return 'Just now';
  }

  if (difference.inHours < 1) {
    return '${difference.inMinutes}m ago';
  }

  if (difference.inDays < 1) {
    return '${difference.inHours}h ago';
  }

  if (difference.inDays < 7) {
    return '${difference.inDays}d ago';
  }

  if (difference.inDays < 30) {
    return '${difference.inDays ~/ 7}w ago';
  }

  if (difference.inDays < 365) {
    return '${difference.inDays ~/ 30}mo ago';
  }

  return '${difference.inDays ~/ 365}y ago';
}
