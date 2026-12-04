import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../models/closet_filters.dart';
import '../models/clothing_item.dart';
import '../services/closet_service.dart';
import '../widgets/closet_category_chips.dart';
import '../widgets/closet_filter_button.dart';
import '../widgets/closet_filter_sheet.dart';
import '../widgets/closet_item_card.dart';
import '../widgets/closet_list_states.dart';
import '../widgets/closet_search_field.dart';
import 'add_clothing_screen.dart';
import 'edit_clothing_screen.dart';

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

  Future<void> _loadItems({bool showLoading = true}) async {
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
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted && showLoading) setState(() => _isLoading = false);
    }
  }

  Future<void> _openEditItem(ClothingItem item) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditClothingScreen(item: item)),
    );
    if (!mounted || updated != true) return;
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

  String? _resolveImageUrl(ClothingItem item) {
    final value = item.photoUrl?.trim().isNotEmpty == true
        ? item.photoUrl!.trim()
        : item.photo?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme) return value;
    return Uri.parse(ApiConstants.baseUrl).resolve(value).toString();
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
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddClothingScreen()),
            ),
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add clothing',
          ),
          IconButton(
            onPressed: () => _loadItems(showLoading: false),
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
      onRefresh: () => _loadItems(showLoading: false),
      child: Center(
        child: ClosetMessageState(
          icon: Icons.cloud_off_outlined,
          title: 'Closet gagal dimuat',
          message: _errorMessage!,
          action: FilledButton.icon(
            onPressed: () => _loadItems(),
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
      onRefresh: () => _loadItems(showLoading: false),
      color: AppColors.azureSanMarino,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildHeader(visibleItems.length),
            ),
          ),
          if (hasItems) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildSearchAndFilter()),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(
                child: ClosetCategoryChips(
                  selectedCategory: _filters.category,
                  onSelected: (category) => setState(() {
                    _filters = _filters.copyWith(
                      category: category,
                      clearCategory: category == null,
                    );
                  }),
                ),
              ),
            ),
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
                    imageUrl: _resolveImageUrl(item),
                    onTap: () => _openEditItem(item),
                  );
                }, childCount: visibleItems.length),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(int shownCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            style: TextStyle(
              color: AppColors.azureSanMarino,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: 'Welcome to your\n'),
              TextSpan(
                text: 'closet!',
                style: TextStyle(
                  color: AppColors.azureSanMarino,
                  backgroundColor: AppColors.yellowPeachYellow,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.yellowPeachYellow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            child: Text(
              _filters.hasActiveFilters
                  ? '$shownCount of ${_items.length} items'
                  : '${_items.length} ${_items.length == 1 ? 'item' : 'items'}',
              style: const TextStyle(
                color: AppColors.azureSanMarino,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Row(
      children: [
        Expanded(
          child: ClosetSearchField(
            controller: _searchController,
            onChanged: _setSearch,
          ),
        ),
        const SizedBox(width: 8),
        ClosetFilterButton(
          selectedCount: _filters.selectedFilterCount,
          onPressed: _openFilterSheet,
        ),
      ],
    );
  }

  int _gridColumns(double width) {
    if (width < 600) return 2;
    if (width < 900) return 3;
    return (width / 230).floor().clamp(4, 8);
  }
}
