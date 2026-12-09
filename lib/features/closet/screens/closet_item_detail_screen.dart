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
      barrierColor: AppColors.azureMartinique.withValues(alpha: 0.52),
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.orangeLinen,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delete this item?',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.azureMartinique,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '"${_item.name}" will be removed from your closet permanently. This action cannot be undone.',
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: AppColors.azureDolphin,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.azureSanMarino,
                        side: const BorderSide(color: AppColors.azurePoloBlue),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.redCherry,
                        foregroundColor: AppColors.whiteSolid,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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

  Widget _buildDetailsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Row(
        children: [
          Material(
            color: AppColors.whiteSolid,
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.orangePearlBrush),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.azureSanMarino,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: const Text(
                  'Clothing details',
                  style: TextStyle(
                    color: AppColors.azureSanMarino,
                    fontSize: 32,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _isDeleting ? null : _openEdit,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.azureSanMarino,
              foregroundColor: AppColors.whiteSolid,
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: SafeArea(
          top: true,
          bottom: false,
          child: _buildDetailsHeader(),
        ),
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
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isDeleting ? null : _confirmDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete item'),
                  style: FilledButton.styleFrom(
                    foregroundColor: AppColors.whiteSolid,
                    backgroundColor: AppColors.redCherry,
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
