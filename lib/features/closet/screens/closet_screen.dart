import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/closet_filters.dart';
import '../models/clothing_item.dart';
import '../services/closet_service.dart';
import '../utils/closet_image_url.dart';
import '../widgets/closet_filter_sheet.dart';
import '../widgets/closet_item_card.dart';
import '../widgets/closet_list_header.dart';
import '../widgets/closet_list_states.dart';
import 'add_clothing_screen.dart';
import 'closet_item_detail_screen.dart';
import 'edit_clothing_screen.dart';

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({this.isActive = true, super.key});

  final bool isActive;

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  final ClosetService _closetService = ClosetService();
  final TextEditingController _searchController = TextEditingController();

  List<ClothingItem> _items = [];
  ClosetFilters _filters = const ClosetFilters();
  final Set<int> _changingStatusIds = {};
  final Set<int> _deletingItemIds = {};
  bool _isLoading = true;
  bool _isFetchingItems = false;
  bool _refreshAfterCurrentLoad = false;
  String? _errorMessage;

  List<ClothingItem> get _visibleItems => _filters.apply(_items);

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ClosetScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      if (_isFetchingItems) {
        _refreshAfterCurrentLoad = true;
      } else {
        _refreshAfterCurrentLoad = false;
        unawaited(_loadItems(showLoading: false));
      }
    }
  }

  Future<void> _loadItems({
    bool showLoading = true,
    bool showToast = false,
  }) async {
    if (_isFetchingItems) {
      if (!showLoading) _refreshAfterCurrentLoad = true;
      return;
    }
    _isFetchingItems = true;

    final toast = showToast
        ? AppToast.show(
            context,
            'Loading closet...',
            type: AppToastType.loading,
          )
        : null;
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final items = await _closetService.getItems();
      if (!mounted) {
        toast?.dismiss();
      } else {
        setState(() {
          _items = items;
          _errorMessage = null;
        });
        toast?.update('Closet refreshed.', type: AppToastType.success);
      }
    } catch (error) {
      if (!mounted) {
        toast?.dismiss();
      } else {
        final message = error.toString().replaceFirst('Exception: ', '');
        setState(() => _errorMessage = message);
        toast?.update(
          'Could not load closet: $message',
          type: AppToastType.error,
        );
      }
    } finally {
      _isFetchingItems = false;
      if (mounted) {
        if (showLoading) setState(() => _isLoading = false);
        if (_refreshAfterCurrentLoad && widget.isActive) {
          _refreshAfterCurrentLoad = false;
          unawaited(_loadItems(showLoading: false));
        }
      }
    }
  }

  Future<void> _openItem(ClothingItem item) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ClosetItemDetailScreen(item: item)),
    );
    if (!mounted) return;
    await _loadItems(showLoading: false);
  }

  Future<void> _editItem(ClothingItem item) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditClothingScreen(item: item)),
    );
    if (!mounted || updated != true) return;
    await _loadItems(showLoading: false);
  }

  Future<void> _openAddItem() async {
    final added = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AddClothingScreen()));
    if (!mounted || added != true) return;
    await _loadItems(showLoading: false);
  }

  Future<void> _changeManualStatus(ClothingItem item) async {
    if (!_changingStatusIds.add(item.id)) return;

    final nextStatus = item.status == 'ready' ? 'washing' : 'ready';
    final toast = AppToast.show(
      context,
      'Updating clothing status...',
      type: AppToastType.loading,
    );
    setState(() {});

    try {
      final updatedItem = await _closetService.updateManualStatus(
        id: item.id,
        status: nextStatus,
      );
      if (!mounted) {
        toast.dismiss();
        return;
      }
      setState(() {
        _items = _items
            .map(
              (current) => current.id == updatedItem.id ? updatedItem : current,
            )
            .toList(growable: false);
      });
      toast.update(
        nextStatus == 'washing'
            ? 'Item changed to In The Wash.'
            : 'Item changed to Ready.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
      } else {
        toast.update(
          error.toString().replaceFirst('Exception: ', ''),
          type: AppToastType.error,
        );
      }
    } finally {
      _changingStatusIds.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _confirmDeleteItem(ClothingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.orangeLinen,
        title: const Text('Delete this item?'),
        content: Text(
          '"${item.name}" will be removed from your closet. This action cannot be undone.',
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
    if (!mounted || confirmed != true || !_deletingItemIds.add(item.id)) return;

    final toast = AppToast.show(
      context,
      'Removing clothing item...',
      type: AppToastType.loading,
    );
    setState(() {});
    try {
      await _closetService.deleteItem(item.id);
      if (!mounted) {
        toast.dismiss();
        return;
      }
      setState(() {
        _items = _items
            .where((current) => current.id != item.id)
            .toList(growable: false);
      });
      toast.update(
        '"${item.name}" removed from your closet.',
        type: AppToastType.success,
      );
    } catch (error) {
      if (!mounted) {
        toast.dismiss();
      } else {
        toast.update(
          'Could not delete item: ${error.toString().replaceFirst('Exception: ', '')}',
          type: AppToastType.error,
        );
      }
    } finally {
      _deletingItemIds.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openFilterSheet() async {
    final selected = await showModalBottomSheet<ClosetFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ClosetFilterSheet(filters: _filters),
    );
    if (selected != null && mounted) setState(() => _filters = selected);
  }

  void _setSearch(String query) {
    setState(() => _filters = _filters.copyWith(query: query));
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() => _filters = const ClosetFilters());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _openAddItem,
        backgroundColor: AppColors.azureSanMarino,
        foregroundColor: AppColors.whiteSolid,
        elevation: 6,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add item',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: SafeArea(
        top: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? _buildErrorState()
            : _buildClosetContent(),
      ),
    );
  }

  Widget _buildErrorState() {
    return ClosetRefreshContent(
      onRefresh: () => _loadItems(showLoading: false, showToast: true),
      child: Center(
        child: ClosetMessageState(
          icon: Icons.cloud_off_outlined,
          title: 'Closet gagal dimuat',
          message: _errorMessage!,
          action: FilledButton.icon(
            onPressed: () => _loadItems(showToast: true),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.azureSanMarino,
              foregroundColor: AppColors.whiteSolid,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClosetContent() {
    final visibleItems = _visibleItems;
    final hasItems = _items.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () => _loadItems(showLoading: false, showToast: true),
      color: AppColors.azureSanMarino,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: ClosetListHeader(
              itemCount: _items.length,
              shownCount: visibleItems.length,
              filters: _filters,
              searchController: _searchController,
              onSearchChanged: _setSearch,
              onCategorySelected: (category) => setState(() {
                _filters = _filters.copyWith(
                  category: category,
                  clearCategory: category == null,
                );
              }),
              onFilterPressed: _openFilterSheet,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 10)),
          if (!hasItems)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ClosetMessageState(
                  icon: Icons.checkroom_outlined,
                  title: 'Closet masih kosong',
                  message: 'Pakaian yang kamu simpan akan muncul di sini.',
                ),
              ),
            )
          else if (visibleItems.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ClosetMessageState(
                  icon: Icons.search_off_rounded,
                  title: 'No items match',
                  message: 'Try changing or clearing your search and filters.',
                  action: TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded),
                    label: const Text('Clear filters'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.azureSanMarino,
                    ),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              // Keep the last row clear of the fixed floating add button.
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 112),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _gridColumns(
                    MediaQuery.sizeOf(context).width,
                  ),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = visibleItems[index];
                  return ClosetItemCard(
                    item: item,
                    imageUrl: ClosetImageUrl.resolve(item),
                    onTap: () => _openItem(item),
                    onEdit: () => _editItem(item),
                    onDelete: () => _confirmDeleteItem(item),
                    onChangeStatus: () => _changeManualStatus(item),
                    isActionPending:
                        _changingStatusIds.contains(item.id) ||
                        _deletingItemIds.contains(item.id),
                  );
                }, childCount: visibleItems.length),
              ),
            ),
        ],
      ),
    );
  }

  int _gridColumns(double width) {
    if (width < 600) return 2;
    if (width < 900) return 3;
    return (width / 230).floor().clamp(4, 8);
  }
}
