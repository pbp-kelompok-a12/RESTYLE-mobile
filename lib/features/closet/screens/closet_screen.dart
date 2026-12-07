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

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  final ClosetService _closetService = ClosetService();
  final TextEditingController _searchController = TextEditingController();

  List<ClothingItem> _items = [];
  ClosetFilters _filters = const ClosetFilters();
  bool _isLoading = true;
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

  Future<void> _loadItems({bool showLoading = true, bool showToast = false}) async {
    final toast = showToast
        ? AppToast.show(context, 'Loading closet...', type: AppToastType.loading)
        : null;
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final items = await _closetService.getItems();
      if (!mounted) return;
      setState(() {
        _items = items;
        _errorMessage = null;
      });
      toast?.update('Closet refreshed.', type: AppToastType.success);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      setState(
        () => _errorMessage = message,
      );
      toast?.update('Could not load closet: $message', type: AppToastType.error);
    } finally {
      if (mounted && showLoading) setState(() => _isLoading = false);
    }
  }

  Future<void> _openItem(ClothingItem item) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ClosetItemDetailScreen(item: item)),
    );
    if (!mounted) return;
    await _loadItems(showLoading: false);
  }

  Future<void> _openAddItem() async {
    final added = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AddClothingScreen()));
    if (!mounted || added != true) return;
    await _loadItems(showLoading: false);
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
      appBar: AppBar(
        title: const Text('Digital Closet'),
        backgroundColor: AppColors.orangeLinen,
        actions: [
          IconButton(
            onPressed: _openAddItem,
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add clothing',
          ),
          IconButton(
            onPressed: () => _loadItems(showLoading: false, showToast: true),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh closet',
          ),
        ],
      ),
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
            child: hasItems
                ? ClosetListHeader(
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
                  )
                : const Padding(
                    padding: EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Text(
                      'Welcome to your closet!',
                      style: TextStyle(
                        color: AppColors.azureSanMarino,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
          if (hasItems) ...[
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
          ],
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
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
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
