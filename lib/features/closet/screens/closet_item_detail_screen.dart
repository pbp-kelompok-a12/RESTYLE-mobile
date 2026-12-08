import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/clothing_item.dart';
import '../services/closet_service.dart';
import '../utils/closet_image_url.dart';
import '../widgets/closet_item_detail_content.dart';
import 'edit_clothing_screen.dart';

class ClosetItemDetailScreen extends StatefulWidget {
  const ClosetItemDetailScreen({required this.item, super.key});

  final ClothingItem item;

  @override
  State<ClosetItemDetailScreen> createState() => _ClosetItemDetailScreenState();
}

class _ClosetItemDetailScreenState extends State<ClosetItemDetailScreen> {
  final ClosetService _closetService = ClosetService();
  late ClothingItem _item;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditClothingScreen(item: _item)),
    );
    if (updated != true || !mounted) return;

    final toast = AppToast.show(
      context,
      'Refreshing clothing details...',
      type: AppToastType.loading,
    );
    try {
      final refreshed = await _closetService.getItem(_item.id);
      if (mounted) setState(() => _item = refreshed);
      toast.update('Clothing details refreshed.', type: AppToastType.success);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      toast.update(
        'Saved, but could not refresh details: $message',
        type: AppToastType.error,
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.orangeLinen,
        title: const Text('Delete this item?'),
        content: Text(
          '"${_item.name}" will be removed from your closet. This action cannot be undone.',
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
    final toast = AppToast.show(
      context,
      'Removing clothing item...',
      type: AppToastType.loading,
    );
    setState(() => _isDeleting = true);
    try {
      await _closetService.deleteItem(_item.id);
      if (!mounted) return;
      toast.update(
        '"${_item.name}" removed from your closet.',
        type: AppToastType.success,
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      toast.update('Could not delete item: $message', type: AppToastType.error);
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
        actions: [
          IconButton(
            onPressed: _isDeleting ? null : _openEdit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit clothing',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            ClosetItemDetailContent(
              item: _item,
              imageUrl: ClosetImageUrl.resolve(_item),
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
          child: FilledButton.icon(
            onPressed: _isDeleting ? null : _confirmDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete item'),
            style: FilledButton.styleFrom(
              foregroundColor: AppColors.redCherry,
              backgroundColor: AppColors.redCherry,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ),
    );
  }
}
