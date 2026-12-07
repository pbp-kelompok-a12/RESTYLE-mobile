import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';

class PostPhotoCarousel extends StatefulWidget {
  const PostPhotoCarousel({required this.images, super.key});

  final List<CommunityPostImage> images;

  @override
  State<PostPhotoCarousel> createState() => _PostPhotoCarouselState();
}

class _PostPhotoCarouselState extends State<PostPhotoCarousel> {
  final PageController _pageController = PageController();

  int _currentIndex = 0;

  @override
  void didUpdateWidget(covariant PostPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_currentIndex >= widget.images.length) {
      _currentIndex = 0;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= widget.images.length) return;
    if (!_pageController.hasClients) return;

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return const SizedBox.shrink();
    }

    final hasMultiplePhotos = widget.images.length > 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              children: [
                Positioned.fill(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: widget.images.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (context, index) {
                      return Image.network(
                        widget.images[index].url,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;

                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.azureSanMarino,
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) {
                          return Container(
                            color: AppColors.orangeLinen,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              color: AppColors.azureDolphin,
                              size: 36,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Photo counter.
                if (hasMultiplePhotos)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_currentIndex + 1}/${widget.images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                // Previous photo.
                if (hasMultiplePhotos && _currentIndex > 0)
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        tooltip: 'Previous photo',
                        onPressed: () => _goToPage(_currentIndex - 1),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.whiteSolid,
                          foregroundColor: AppColors.azureMartinique,
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                    ),
                  ),

                // Next photo.
                if (hasMultiplePhotos &&
                    _currentIndex < widget.images.length - 1)
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        tooltip: 'Next photo',
                        onPressed: () => _goToPage(_currentIndex + 1),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.whiteSolid,
                          foregroundColor: AppColors.azureMartinique,
                        ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Pagination dots.
        if (hasMultiplePhotos) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.images.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _currentIndex == index ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: _currentIndex == index
                      ? AppColors.azureSanMarino
                      : AppColors.azurePoloBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
