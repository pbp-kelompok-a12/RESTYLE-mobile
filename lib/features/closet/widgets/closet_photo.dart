import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ClosetPhoto extends StatelessWidget {
  const ClosetPhoto({
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.iconSize = 42,
    super.key,
  });

  final String? imageUrl;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null) return _fallback();
    return Image.network(
      imageUrl!,
      fit: fit,
      errorBuilder: (_, _, _) => _fallback(),
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : const _PhotoPlaceholder(isLoading: true),
    );
  }

  Widget _fallback() => _PhotoPlaceholder(iconSize: iconSize);
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({this.isLoading = false, this.iconSize = 42});

  final bool isLoading;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.orangePearlBrush.withValues(alpha: 0.45),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                Icons.checkroom_rounded,
                size: iconSize,
                color: AppColors.azure57,
              ),
      ),
    );
  }
}
