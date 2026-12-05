import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/clothing_item.dart';
import '../services/closet_service.dart';
import '../utils/closet_image_url.dart';
import '../widgets/closet_item_detail_content.dart';

class ClosetItemDetailScreen extends StatefulWidget {
  const ClosetItemDetailScreen({required this.item, super.key});

  final ClothingItem item;

  @override
  State<ClosetItemDetailScreen> createState() => _ClosetItemDetailScreenState();
}

class _ClosetItemDetailScreenState extends State<ClosetItemDetailScreen> {
  final ClosetService _closetService = ClosetService();
  bool _isDeleting = false;

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.orangeLinen,
        title: const Text('Delete this item?'),
        content: Text(
          '"${widget.item.name}" will be removed from your closet. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.redCherry,
              foregroundColor: AppColors.whiteSolid,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) await _deleteItem();
  }

  Future<void> _deleteItem() async {
    setState(() => _isDeleting = true);
    try {
      await _closetService.deleteItem(widget.item.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete item: $message')),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      appBar: AppBar(
        title: const Text('Clothing details'),
        backgroundColor: AppColors.orangeLinen,
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            ClosetItemDetailContent(
              item: widget.item,
              imageUrl: ClosetImageUrl.resolve(widget.item),
            ),
            if (_isDeleting)
              const Positioned.fill(
                child: ColoredBox(
                  color: AppColors.white84,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: OutlinedButton.icon(
            onPressed: _isDeleting ? null : _confirmDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete item'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.redCherry,
              side: const BorderSide(color: AppColors.redCherry),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ),
    );
  }
}
