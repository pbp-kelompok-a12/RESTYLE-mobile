import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/wishlist_item.dart';
import '../services/wishlist_service.dart';

class WishlistFormModal extends StatefulWidget {
  const WishlistFormModal({
    this.existingItem,
    required this.onSaved,
    super.key,
  });

  final WishlistItem? existingItem;
  final VoidCallback onSaved;

  @override
  State<WishlistFormModal> createState() => _WishlistFormModalState();
}

class _WishlistFormModalState extends State<WishlistFormModal> {
  final _service = WishlistService();
  final _picker = ImagePicker();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _linkCtrl;
  late final TextEditingController _priceCtrl;

  String? _selectedCategory;
  String? _selectedColor;
  String _selectedMaterial = '';
  String _selectedStyle = '';
  DateTime? _targetDate;

  Uint8List? _photoBytes;
  String? _photoFilename;
  bool _isSaving = false;

  static const _categories = [
    'Top',
    'Bottom',
    'Shoes',
    'Accessories',
    'Outerwear',
    'Dresses',
  ];

  static const _colors = <String, Color>{
    'White': Color(0xFFFFFFFF),
    'Black': Color(0xFF000000),
    'Gray': Color(0xFF808080),
    'Beige': Color(0xFFF5F5DC),
    'Brown': Color(0xFFA52A2A),
    'Red': Color(0xFFFF0000),
    'Orange': Color(0xFFFFA500),
    'Yellow': Color(0xFFFFFF00),
    'Pink': Color(0xFFFFC0CB),
    'Green': Color(0xFF008000),
    'Blue': Color(0xFF0000FF),
    'Purple': Color(0xFFA855F7),
  };

  static const _materials = [
    'Cotton',
    'Denim',
    'Linen',
    'Polyester',
    'Wool',
    'Rayon',
    'Viscose',
    'Silk',
    'Satin',
    'Knit',
    'Chiffon',
    'Leather',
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
    final item = widget.existingItem;
    _nameCtrl = TextEditingController(text: item?.name ?? '');
    _brandCtrl = TextEditingController(text: item?.brand ?? '');
    _linkCtrl = TextEditingController(text: item?.link ?? '');
    _priceCtrl = TextEditingController(
      text: item != null && item.price > 0 ? item.price.toString() : '',
    );
    _selectedCategory = item?.category;
    _selectedColor = item?.color;
    _selectedMaterial = item?.material ?? '';
    _selectedStyle = item?.styleTag ?? '';
    _targetDate = item?.targetDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _linkCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _photoBytes = bytes;
      _photoFilename = picked.name;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = await showDatePicker(
      context: context,
      initialDate: _targetDate != null && !_targetDate!.isBefore(today)
          ? _targetDate!
          : today,
      firstDate: today,
      lastDate: DateTime(now.year + 5),
    );
    if (chosen != null) {
      setState(() => _targetDate = chosen);
    }
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty ||
        _selectedCategory == null ||
        _selectedColor == null) {
      AppToast.show(
        context,
        'Item name, category, and color are required.',
        type: AppToastType.error,
      );
      return;
    }

    final isEdit = widget.existingItem != null;
    final toast = AppToast.show(
      context,
      isEdit ? 'Updating wishlist item...' : 'Adding to wishlist...',
      type: AppToastType.loading,
    );

    setState(() => _isSaving = true);
    try {
      final cleanPrice =
          int.tryParse(_priceCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;

      if (!isEdit) {
        await _service.createItem(
          name: _nameCtrl.text.trim(),
          category: _selectedCategory!,
          color: _selectedColor!,
          material: _selectedMaterial,
          brand: _brandCtrl.text.trim(),
          link: _linkCtrl.text.trim(),
          price: cleanPrice,
          styleTag: _selectedStyle,
          targetDate: _targetDate,
          photoBytes: _photoBytes,
          photoFilename: _photoFilename,
        );
      } else {
        await _service.updateItem(
          id: widget.existingItem!.id,
          name: _nameCtrl.text.trim(),
          category: _selectedCategory!,
          color: _selectedColor!,
          material: _selectedMaterial,
          brand: _brandCtrl.text.trim(),
          link: _linkCtrl.text.trim(),
          price: cleanPrice,
          styleTag: _selectedStyle,
          targetDate: _targetDate,
          photoBytes: _photoBytes,
          photoFilename: _photoFilename,
        );
      }

      toast.update(
        isEdit ? 'Wishlist item updated.' : 'Added to wishlist.',
        type: AppToastType.success,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
    } catch (e) {
      toast.update(
        'Failed to save item: ${e.toString().replaceFirst('Exception: ', '')}',
        type: AppToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingItem != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(top: 48, bottom: bottomInset),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEdit ? 'Edit item' : 'Add new item',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.azureMartinique,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),

            const Text(
              'Photo',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.azureMartinique,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.orangeLinen,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.azurePoloBlue,
                    width: 1.5,
                  ),
                ),
                child: _photoBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(_photoBytes!, fit: BoxFit.cover),
                      )
                    : (isEdit && widget.existingItem!.photoUrl.isNotEmpty)
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              widget.existingItem!.photoUrl,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 30,
                                color: AppColors.azureSanMarino,
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Upload a photo',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.azureMartinique,
                                ),
                              ),
                              Text(
                                'Tap to choose from your gallery',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.azureDolphin,
                                ),
                              ),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 16),

            _label('Item name *'),
            TextField(
              controller: _nameCtrl,
              decoration: _inputDecoration('e.g. Cream Knit Sweater'),
            ),
            const SizedBox(height: 14),

            _label('Category *'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final selected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  selectedColor: AppColors.yellowPeachYellow,
                  backgroundColor: AppColors.orangeLinen,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            _label('Color *'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colors.entries.map((entry) {
                final selected = _selectedColor == entry.key;
                return ChoiceChip(
                  avatar: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: entry.value,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black26),
                    ),
                  ),
                  label: Text(entry.key),
                  selected: selected,
                  selectedColor: AppColors.yellowPeachYellow,
                  backgroundColor: AppColors.orangeLinen,
                  onSelected: (_) => setState(() => _selectedColor = entry.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            _label('Material'),
            DropdownButtonFormField<String>(
              initialValue: _materials.contains(_selectedMaterial)
                  ? _selectedMaterial
                  : '',
              decoration: _inputDecoration('Select material'),
              items: [
                const DropdownMenuItem(value: '', child: Text('------')),
                ..._materials.map(
                  (m) => DropdownMenuItem(value: m, child: Text(m)),
                ),
              ],
              onChanged: (val) => setState(() => _selectedMaterial = val ?? ''),
            ),
            const SizedBox(height: 14),

            _label('Style tags'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _styles.map((style) {
                final selected = _selectedStyle == style;
                return ChoiceChip(
                  label: Text(style),
                  selected: selected,
                  selectedColor: AppColors.yellowPeachYellow,
                  backgroundColor: AppColors.orangeLinen,
                  onSelected: (val) =>
                      setState(() => _selectedStyle = val ? style : ''),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            _label('Store / brand'),
            TextField(
              controller: _brandCtrl,
              decoration: _inputDecoration('e.g. Uniqlo'),
            ),
            const SizedBox(height: 12),

            _label('Purchase link'),
            TextField(
              controller: _linkCtrl,
              decoration: _inputDecoration('https://...'),
            ),
            const SizedBox(height: 12),

            _label('Price (Rp)'),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('0'),
            ),
            const SizedBox(height: 12),

            _label('Target purchase date'),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: _inputDecoration('Select date'),
                child: Text(
                  _targetDate == null
                      ? 'Select date'
                      : _targetDate!.toIso8601String().split('T').first,
                  style: TextStyle(
                    color: _targetDate == null
                        ? AppColors.azureDolphin
                        : AppColors.azureMartinique,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.azureSanMarino,
                      foregroundColor: AppColors.whiteSolid,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(_isSaving ? 'Saving...' : 'Save item'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.azureMartinique,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.orangeLinen,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.orangePearlBrush),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.orangePearlBrush),
      ),
    );
  }
}

class WishlistDetailModal extends StatelessWidget {
  const WishlistDetailModal({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final WishlistItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 64),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 210,
                width: double.infinity,
                color: AppColors.orangeLinen,
                child: item.photoUrl.isNotEmpty
                    ? Image.network(item.photoUrl, fit: BoxFit.cover)
                    : Image.network(
                        'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
                        fit: BoxFit.contain,
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.azureMartinique,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                Chip(label: Text(item.category)),
                Chip(label: Text(item.color)),
                if (item.styleTag.isNotEmpty) Chip(label: Text(item.styleTag)),
              ],
            ),
            const SizedBox(height: 14),
            _detailRow('MATERIAL', item.material.isEmpty ? '-' : item.material),
            _detailRow('STORE / BRAND', item.brand.isEmpty ? '-' : item.brand),
            _detailRow('PRICE', item.formattedPrice),
            _detailRow('PURCHASE LINK', item.link.isEmpty ? '-' : item.link),

            if (item.hasMatch && item.matchedItems.isNotEmpty) ...[
              const Divider(height: 28),
              const Text(
                'SIMILAR IN YOUR DIGITAL CLOSET',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.redCherry,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: item.matchedItems.map((match) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteSolid,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.azurePoloBlue),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundImage: match.photoUrl.isNotEmpty
                              ? NetworkImage(match.photoUrl)
                              : null,
                          child: match.photoUrl.isEmpty
                              ? const Icon(Icons.checkroom, size: 14)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          match.name,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.azureMartinique,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.azureSanMarino,
                      foregroundColor: AppColors.whiteSolid,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onDelete();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.redCherry,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.azureDolphin,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.azureMartinique,
              ),
            ),
          ),
        ],
      ),
    );
  }
}