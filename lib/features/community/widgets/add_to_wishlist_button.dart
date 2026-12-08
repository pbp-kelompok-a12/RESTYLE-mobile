import '../../wishlist/screens/wishlist_screen.dart';
import '../../closet/screens/closet_item_detail_screen.dart';
import '../../closet/services/closet_service.dart';
import '../services/community_service.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../wishlist/models/wishlist_item.dart';
import '../../wishlist/services/wishlist_service.dart';
import '../models/post.dart';

class AddToWishlistButton extends StatefulWidget {
  const AddToWishlistButton({required this.item, super.key});

  final CommunityTaggedItem item;

  @override
  State<AddToWishlistButton> createState() => _AddToWishlistButtonState();
}

class _AddToWishlistButtonState extends State<AddToWishlistButton> {
  final WishlistService _wishlistService = WishlistService();
  final CommunityService _communityService = CommunityService();
  final ClosetService _closetService = ClosetService();

  bool _isSaving = false;
  bool _isAdded = false;
  bool _isOwnItem = false;
  bool _isChecking = true;

  String? _checkError;
  static const _categories = [
    'Top',
    'Bottom',
    'Shoes',
    'Accessories',
    'Outerwear',
    'Dresses',
  ];

  static const _colors = [
    'White',
    'Black',
    'Gray',
    'Beige',
    'Brown',
    'Red',
    'Orange',
    'Yellow',
    'Pink',
    'Green',
    'Blue',
    'Purple',
  ];

  String _normalize(String value, List<String> options) {
    final normalized = value.trim().toLowerCase();

    for (final option in options) {
      if (option.toLowerCase() == normalized) {
        return option;
      }
    }

    return value.trim();
  }

  String _normalizeCategory(String value) {
    switch (value.trim().toLowerCase()) {
      case 'tops':
        return 'Top';
      case 'bottoms':
        return 'Bottom';
      case 'dress':
        return 'Dresses';
      case 'accessory':
        return 'Accessories';
      default:
        return _normalize(value, _categories);
    }
  }

  @override
  void initState() {
    super.initState();
    _checkItemStatus();
  }

  String _clean(String value) {
    return value.trim().toLowerCase();
  }

  Future<void> _checkItemStatus() async {
    if (!mounted) return;

    setState(() {
      _isChecking = true;
      _checkError = null;
    });

    try {
      final item = widget.item;

      // Check ownership using the current user's closet.
      final closetItems = await _communityService.getClosetItems();

      final isOwnItem = closetItems.any(
        (closetItem) => closetItem.id == item.id,
      );

      bool isInWishlist = false;

      // Only check Wishlist for another user's item.
      if (!isOwnItem) {
        final wishlistItems = await _wishlistService.getItems();

        isInWishlist = wishlistItems.any(
          (wishlistItem) =>
              _clean(wishlistItem.name) == _clean(item.name) &&
              _clean(wishlistItem.category) ==
                  _clean(_normalizeCategory(item.category)) &&
              _clean(wishlistItem.color) == _clean(item.color) &&
              _clean(wishlistItem.material) == _clean(item.material) &&
              _clean(wishlistItem.brand) == _clean(item.store) &&
              wishlistItem.link.trim() == item.purchaseLink.trim(),
        );
      }

      if (!mounted) return;

      setState(() {
        _isOwnItem = isOwnItem;
        _isAdded = isInWishlist;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _checkError = 'Unable to check item status.';
      });
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _addToWishlist() async {
    if (_isSaving ||
        _isAdded ||
        _isOwnItem ||
        _isChecking ||
        _checkError != null) {
      return;
    }
    final item = widget.item;

    if (item.name.trim().isEmpty ||
        item.category.trim().isEmpty ||
        item.color.trim().isEmpty) {
      AppToast.show(
        context,
        'This item is missing required clothing information.',
        type: AppToastType.error,
      );
      return;
    }

    setState(() => _isSaving = true);
    final toast = AppToast.show(
      context,
      'Adding item to Wishlist…',
      type: AppToastType.loading,
    );

    try {
      Uint8List? photoBytes;
      String? photoFilename;

      // Copy the clothing photo when available.
      if (item.photoUrl != null && item.photoUrl!.isNotEmpty) {
        final uri = Uri.parse(ApiConstants.baseUrl).resolve(item.photoUrl!);

        final response = await http
            .get(uri)
            .timeout(const Duration(seconds: 15));

        if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
          throw Exception('Clothing photo could not be downloaded.');
        }

        final contentType = response.headers['content-type'] ?? '';

        if (!contentType.startsWith('image/')) {
          throw Exception('The clothing photo is not a valid image.');
        }

        photoBytes = response.bodyBytes;

        if (contentType.contains('png')) {
          photoFilename = 'community-${item.id}.png';
        } else if (contentType.contains('webp')) {
          photoFilename = 'community-${item.id}.webp';
        } else if (contentType.contains('jpeg')) {
          photoFilename = 'community-${item.id}.jpg';
        } else {
          throw Exception('Unsupported clothing photo format.');
        }
      }

      final category = _normalizeCategory(item.category);
      final color = _normalize(item.color, _colors);

      if (!_categories.contains(category) || !_colors.contains(color)) {
        throw Exception(
          'This item has a category or color '
          'that is not supported by Wishlist.',
        );
      }

      final result = await _wishlistService.createItem(
        name: item.name,
        category: category,
        color: color,
        material: item.material,
        brand: item.store,
        link: item.purchaseLink,
        styleTag: item.styles.isNotEmpty ? item.styles.first : '',
        photoBytes: photoBytes,
        photoFilename: photoFilename,
      );

      if (!mounted) {
        toast.dismiss();
        return;
      }

      setState(() => _isAdded = true);

      await _showWishlistResult(result);
      toast.update('Item added to Wishlist.', type: AppToastType.success);
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
        return;
      }
      toast.update(
        'Failed to add item: ${error.toString().replaceFirst('Exception: ', '')}',
        type: AppToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _showWishlistResult(WishlistItem result) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.orangeLinen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.yellowPeachYellow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  result.hasMatch
                      ? Icons.eco_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 32,
                  color: AppColors.azureSanMarino,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                result.hasMatch ? 'Conscious Alert!' : 'Added to Wishlist!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.azureMartinique,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  result.hasMatch
                      ? 'You already own a similar item. '
                            'Consider restyling what you have '
                            'before buying something new.'
                      : '${result.name} has been added '
                            'to your wishlist.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.azureDolphin,
                    height: 1.5,
                  ),
                ),
                if (result.hasMatch) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'SIMILAR IN YOUR DIGITAL CLOSET',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.azureSanMarino,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...result.matchedItems.map(
                    (match) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.whiteSolid,
                        border: Border.all(color: AppColors.orangePearlBrush),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: match.photoUrl.isNotEmpty
                                ? Image.network(
                                    match.photoUrl,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Icon(Icons.checkroom),
                                    ),
                                  )
                                : const SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(Icons.checkroom),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              match.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.azureMartinique,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your item has still been saved '
                    'to your wishlist.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.azureDolphin,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.azureSanMarino,
                  foregroundColor: AppColors.whiteSolid,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Got it!'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openWishlist() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.orangeLinen,
          appBar: AppBar(
            title: const Text('My Wishlist'),
            backgroundColor: AppColors.orangeLinen,
            foregroundColor: AppColors.azureMartinique,
          ),
          body: const WishlistScreen(),
        ),
      ),
    );

    if (mounted) {
      await _checkItemStatus();
    }
  }

  Future<void> _openMyCloset() async {
    if (!_isOwnItem || _isSaving) return;

    setState(() => _isSaving = true);
    final toast = AppToast.show(
      context,
      'Opening closet item…',
      type: AppToastType.loading,
    );

    try {
      final clothingItem = await _closetService.getItem(widget.item.id);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<bool>(
          builder: (_) => ClosetItemDetailScreen(item: clothingItem),
        ),
      );

      if (mounted) {
        await _checkItemStatus();
        toast.dismiss();
      }
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
        return;
      }
      toast.update(
        'Unable to open your closet item.',
        type: AppToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loading state while checking ownership and Wishlist.
    if (_isChecking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(
              color: AppColors.azureSanMarino,
              strokeWidth: 2,
            ),
          ),
        ),
      );
    }

    // Prevent duplicate additions when status check fails.
    if (_checkError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _checkError!,
            style: const TextStyle(color: AppColors.redCherry),
          ),
          TextButton.icon(
            onPressed: _checkItemStatus,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      );
    }

    const linkStyle = TextStyle(
      color: AppColors.azureSanMarino,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.azureSanMarino,
    );

    // CONDITION 1: Own closet item.
    if (_isOwnItem) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _isSaving ? null : _openMyCloset,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            _isSaving ? 'Opening closet...' : 'Open in my closet',
            style: linkStyle,
          ),
        ),
      );
    }

    // CONDITION 2 & 3: Another user's clothing item.
    return Wrap(
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 10,
      children: [
        FilledButton.icon(
          onPressed: _isAdded
              ? null
              : _isSaving
              ? null
              : _addToWishlist,
          icon: _isSaving
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(
                    color: AppColors.whiteSolid,
                    strokeWidth: 2,
                  ),
                )
              : Icon(
                  _isAdded
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 20,
                ),
          label: Text(
            _isSaving
                ? 'Adding...'
                : _isAdded
                ? 'In your wishlist'
                : 'Add to wishlist',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.azureSanMarino,
            foregroundColor: AppColors.whiteSolid,
            disabledBackgroundColor: AppColors.azureSanMarino,
            disabledForegroundColor: AppColors.whiteSolid,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: const StadiumBorder(),
          ),
        ),

        if (_isAdded)
          TextButton(
            onPressed: _isSaving ? null : _openWishlist,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: const Text('View wishlist', style: linkStyle),
          ),
      ],
    );
  }
}
