import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/wishlist_item.dart';
import '../services/wishlist_service.dart';
import '../widgets/wishlist_item_card.dart';
import '../widgets/wishlist_modals.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({this.isActive = true, super.key});

  final bool isActive;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final _service = WishlistService();
  final _searchCtrl = TextEditingController();

  List<WishlistItem> _allItems = [];
  bool _isLoading = true;
  String? _error;

  String _selectedCategory = '';
  String _selectedColor = '';
  String _selectedStyle = '';
  String _selectedStatus = '';
  bool _onlyShowMatches = false;

  static const _categories = [
    {'label': 'All', 'value': ''},
    {'label': 'Tops', 'value': 'Top'},
    {'label': 'Bottoms', 'value': 'Bottom'},
    {'label': 'Shoes', 'value': 'Shoes'},
    {'label': 'Outerwear', 'value': 'Outerwear'},
    {'label': 'Dresses', 'value': 'Dresses'},
    {'label': 'Accessories', 'value': 'Accessories'},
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

  static const _styles = [
    'Casual',
    'Formal',
    'Street',
    'Minimal',
    'Sporty',
    'Party',
    'Cozy',
    'Vintage',
  ];

  @override
  void initState() {
    super.initState();
    _loadWishlist();
  }

  @override
  void didUpdateWidget(covariant WishlistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isActive && !oldWidget.isActive) {
      _loadWishlist();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadWishlist() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await _service.getItems();
      if (!mounted) return;
      setState(() {
        _allItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<WishlistItem> get _filteredItems {
    final query = _searchCtrl.text.trim().toLowerCase();
    return _allItems.where((item) {
      final matchCat =
          _selectedCategory.isEmpty ||
          item.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchColor =
          _selectedColor.isEmpty ||
          item.color.toLowerCase() == _selectedColor.toLowerCase();
      final matchStyle =
          _selectedStyle.isEmpty ||
          item.styleTag.toLowerCase() == _selectedStyle.toLowerCase();
      final matchStatCard = !_onlyShowMatches || item.hasMatch;

      bool matchStatus = true;
      if (_selectedStatus == 'Similar Item Found') {
        matchStatus = item.hasMatch;
      } else if (_selectedStatus == 'No Similar Item Found') {
        matchStatus = !item.hasMatch;
      }

      final statusText = item.hasMatch
          ? 'similar item found'
          : 'no similar item found';
      final matchSearch =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.color.toLowerCase().contains(query) ||
          item.styleTag.toLowerCase().contains(query) ||
          statusText.contains(query);

      return matchCat &&
          matchColor &&
          matchStyle &&
          matchStatCard &&
          matchStatus &&
          matchSearch;
    }).toList();
  }

  int get _closestMatchesCount =>
      _allItems.where((item) => item.hasMatch).length;

  void _clearFilters() {
    setState(() {
      _onlyShowMatches = false;
      _searchCtrl.clear();
      _selectedCategory = '';
      _selectedColor = '';
      _selectedStyle = '';
      _selectedStatus = '';
    });
  }

  void _openFormModal([WishlistItem? item]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          WishlistFormModal(existingItem: item, onSaved: _loadWishlist),
    );
  }

  void _openDetailModal(WishlistItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WishlistDetailModal(
        item: item,
        onEdit: () => _openFormModal(item),
        onDelete: () => _confirmDelete(item),
      ),
    );
  }

  Future<void> _confirmDelete(WishlistItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete this item?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          '"${item.name}" will be removed from your wishlist. This can\'t be undone.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.azureSanMarino,
              foregroundColor: AppColors.whiteSolid,
              shape: const StadiumBorder(),
            ),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.redCherry),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      final toast = AppToast.show(
        context,
        'Removing "${item.name}"...',
        type: AppToastType.loading,
      );
      try {
        await _service.deleteItem(item.id);
        toast.update(
          '"${item.name}" removed from wishlist.',
          type: AppToastType.success,
        );
        await _loadWishlist();
      } catch (e) {
        toast.update(
          'Failed to delete item: ${e.toString().replaceFirst('Exception: ', '')}',
          type: AppToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchesCount = _closestMatchesCount;
    final isConscious = matchesCount > 0;
    final visibleItems = _filteredItems;

    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFormModal(),
        backgroundColor: AppColors.azureSanMarino,
        foregroundColor: AppColors.whiteSolid,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add to wishlist',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadWishlist,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'Your ',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    color: AppColors.azureSanMarino,
                    child: const Text(
                      'Wishlist',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.yellowPeachYellow,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Pause before you purchase. Check what you already own.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.azureDolphin,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.yellowPeachYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.network(
                          'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
                          width: 54,
                          height: 54,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.eco_rounded,
                            size: 40,
                            color: AppColors.azureSanMarino,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isConscious
                                    ? 'Conscious Shopping'
                                    : 'Think twice before checkout!',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.azureMartinique,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isConscious
                                    ? 'We found $matchesCount similar items in your Digital Closet.'
                                    : "We'll compare your wishlist items with your Digital Closet by category and color.",
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.azureMartinique,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: isConscious
                            ? () => setState(() => _onlyShowMatches = true)
                            : () => _openFormModal(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.azureSanMarino,
                          foregroundColor: AppColors.whiteSolid,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          isConscious
                              ? 'View matching items'
                              : '+ Add to wishlist',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Wishlist items',
                      count: _allItems.length,
                      onTap: _clearFilters,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      icon: Icons.checkroom_rounded,
                      title: 'Closest matches',
                      count: matchesCount,
                      subtitle: 'Worth checking before buying',
                      onTap: () => setState(() => _onlyShowMatches = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat['value'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat['label']!),
                        selected: isSelected,
                        selectedColor: AppColors.yellowPeachYellow,
                        backgroundColor: AppColors.whiteSolid,
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.azureMartinique
                              : AppColors.orangePearlBrush,
                        ),
                        labelStyle: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: AppColors.azureMartinique,
                        ),
                        shape: const StadiumBorder(),
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat['value']!),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search your wishlist',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: AppColors.whiteSolid,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppColors.orangePearlBrush,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppColors.orangePearlBrush,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'FILTER BY  ',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.azureDolphin,
                      ),
                    ),
                    _filterDropdown(
                      hint: 'Color',
                      value: _selectedColor,
                      items: _colors,
                      onChanged: (v) =>
                          setState(() => _selectedColor = v ?? ''),
                    ),
                    const SizedBox(width: 8),
                    _filterDropdown(
                      hint: 'Style',
                      value: _selectedStyle,
                      items: _styles,
                      onChanged: (v) =>
                          setState(() => _selectedStyle = v ?? ''),
                    ),
                    const SizedBox(width: 8),
                    _filterDropdown(
                      hint: 'Status',
                      value: _selectedStatus,
                      items: const [
                        'Similar Item Found',
                        'No Similar Item Found',
                      ],
                      onChanged: (v) =>
                          setState(() => _selectedStatus = v ?? ''),
                    ),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text(
                        'Clear filters',
                        style: TextStyle(
                          decoration: TextDecoration.underline,
                          color: AppColors.azureSanMarino,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Center(
                  child: Column(
                    children: [
                      Text('Error: $_error'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _loadWishlist,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (_allItems.isEmpty)
                _stateCard(
                  title: 'Your wishlist is empty',
                  subtitle: 'Your wishlist is empty. Select "Add to wishlist" to save your first item.',
                  buttonText: '+ Add to wishlist',
                  onAction: () => _openFormModal(),
                )
              else if (visibleItems.isEmpty)
                _stateCard(
                  title: 'No items match',
                  subtitle: 'Try changing or clearing your filters.',
                  buttonText: 'Clear filters',
                  onAction: _clearFilters,
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visibleItems.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final item = visibleItems[index];
                    return WishlistItemCard(
                      item: item,
                      onView: () => _openDetailModal(item),
                      onEdit: () => _openFormModal(item),
                      onDelete: () => _confirmDelete(item),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String title,
    required int count,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.whiteSolid,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.azureMartinique, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.azurePoloBlue),
              ),
              child: Icon(icon, size: 22, color: AppColors.azureSanMarino),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.azureDolphin,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown({
    required String hint,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.orangePearlBrush),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.isEmpty ? null : value,
          hint: Text(
            hint,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.azureMartinique,
            ),
          ),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          items: [
            DropdownMenuItem(value: '', child: Text('All $hint')),
            ...items.map(
              (item) => DropdownMenuItem(value: item, child: Text(item)),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _stateCard({
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.orangePearlBrush),
      ),
      child: Column(
        children: [
          Image.network(
            'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
            width: 110,
            height: 110,
            errorBuilder: (_, _, _) => const Icon(
              Icons.favorite_border_rounded,
              size: 64,
              color: AppColors.azureSanMarino,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.azureMartinique,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.azureDolphin),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.azureSanMarino,
              foregroundColor: AppColors.whiteSolid,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            ),
            child: Text(
              buttonText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}