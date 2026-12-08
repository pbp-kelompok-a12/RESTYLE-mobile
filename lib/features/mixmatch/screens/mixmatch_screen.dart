import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/widgets/app_toast.dart';
import '../../../core/constants/app_colors.dart';
import '../../closet/models/clothing_item.dart';
import '../../closet/utils/closet_image_url.dart';
import '../../closet/widgets/closet_photo.dart';
import '../models/outfit.dart';
import '../services/mixmatch_service.dart';

const _slots = <String, String>{
  'top': 'Top',
  'bottom': 'Bottom',
  'shoes': 'Shoes',
  'accessories': 'Accessories',
  'outerwear': 'Outerwear',
  'dresses': 'Dresses',
};

const _styles = <String>[
  'Casual',
  'Formal',
  'Street',
  'Minimal',
  'Sporty',
  'Party',
  'Cozy',
  'Vintage',
];

class MixMatchScreen extends StatefulWidget {
  const MixMatchScreen({super.key});

  @override
  State<MixMatchScreen> createState() => _MixMatchScreenState();
}

class _MixMatchScreenState extends State<MixMatchScreen> {
  final _service = MixmatchService();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _rng = Random();
  final _scrollController = ScrollController();

  List<ClothingItem> _closet = [];
  List<Outfit> _saved = [];

  final Map<String, ClothingItem> _selected = {};
  final List<ClothingItem> _accessories = [];
  final Set<String> _tags = {};

  String _filter = 'all';
  int? _editingId;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _reload({bool showToast = false}) async {
    if (!mounted) return;

    final toast = showToast
        ? AppToast.show(
            context,
            'Refreshing outfits...',
            type: AppToastType.loading,
          )
        : null;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final closet = await _service.getCloset();
      final saved = await _service.getOutfits();

      if (!mounted) {
        toast?.dismiss();
        return;
      }

      setState(() {
        _closet = closet;
        _saved = saved;
      });

      toast?.update(
        'Outfits refreshed successfully!',
        type: AppToastType.success,
      );
    } catch (e) {
      if (!mounted) {
        toast?.dismiss();
        return;
      }

      setState(() {
        _error = e.toString();
      });

      if (toast != null) {
        toast.update('Failed to refresh outfits: $e', type: AppToastType.error);
      } else {
        _notify('Failed to load outfits: $e', type: AppToastType.error);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _notify(String message, {AppToastType type = AppToastType.success}) {
    if (!mounted) return;

    AppToast.show(context, message, type: type);
  }

  ClothingItem? _find(int? id) {
    if (id == null) return null;

    for (final item in _closet) {
      if (item.id == id) return item;
    }

    return null;
  }

  bool get _hasPieces => _selected.isNotEmpty || _accessories.isNotEmpty;

  void _reset() {
    setState(() {
      _selected.clear();
      _accessories.clear();
      _tags.clear();
      _editingId = null;
      _filter = 'all';
      _name.clear();
      _notes.clear();
    });
  }

  void _choose(ClothingItem item) {
    if (item.status != 'ready') {
      _notify('This piece is in the wash.', type: AppToastType.error);
      return;
    }

    setState(() {
      if (item.category == 'accessories') {
        if (_accessories.any((e) => e.id == item.id)) {
          _accessories.removeWhere((e) => e.id == item.id);
        } else {
          _accessories.add(item);
        }
      } else {
        if (_selected[item.category]?.id == item.id) {
          _selected.remove(item.category);
        } else {
          _selected[item.category] = item;
        }
      }
    });
  }

  void _shuffle() {
    final ready = _closet.where((item) => item.status == 'ready').toList();

    if (ready.isEmpty) {
      _notify(
        'No ready-to-wear items in your closet.',
        type: AppToastType.error,
      );
      return;
    }

    setState(() {
      _selected.clear();
      _accessories.clear();

      for (final slot in _slots.keys) {
        final options = ready.where((item) => item.category == slot).toList();

        if (options.isEmpty) continue;

        if (slot == 'accessories') {
          options.shuffle(_rng);
          _accessories.addAll(options.take(min(2, options.length)));
        } else {
          _selected[slot] = options[_rng.nextInt(options.length)];
        }
      }
    });
  }

  Map<String, dynamic> _payload() => {
    'name': _name.text.trim(),
    'notes': _notes.text.trim(),
    'tags': _tags.toList(),
    for (final slot in _slots.keys)
      if (slot != 'accessories') slot: _selected[slot]?.id,
    'accessories': _accessories.map((item) => item.id).toList(),
  };

  Future<void> _save({bool shareAfterSave = false}) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!_hasPieces) {
      _notify('Pick at least one piece first.', type: AppToastType.error);
      return;
    }

    if (_busy) return;

    final wasEditing = _editingId != null;

    final toast = AppToast.show(
      context,
      wasEditing ? 'Updating outfit...' : 'Saving outfit...',
      type: AppToastType.loading,
    );

    setState(() => _busy = true);

    try {
      final outfit = wasEditing
          ? await _service.update(_editingId!, _payload())
          : await _service.create(_payload());

      if (!mounted) {
        toast.dismiss();
        return;
      }

      if (shareAfterSave) {
        toast.update(
          'Sharing outfit to community...',
          type: AppToastType.loading,
        );

        try {
          await _service.share(outfit.id);
        } catch (e) {
          if (!mounted) {
            toast.dismiss();
            return;
          }

          toast.update(
            'Outfit saved, but sharing failed: $e',
            type: AppToastType.error,
          );

          _reset();
          await _reload();
          return;
        }
      }

      if (!mounted) {
        toast.dismiss();
        return;
      }

      toast.update(
        shareAfterSave
            ? 'Outfit saved and shared to community!'
            : wasEditing
            ? 'Outfit updated successfully!'
            : 'Outfit saved successfully!',
        type: AppToastType.success,
      );

      _reset();
      await _reload();
    } catch (e) {
      if (!mounted) {
        toast.dismiss();
        return;
      }

      toast.update('Failed to save outfit: $e', type: AppToastType.error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _edit(Outfit outfit) {
    setState(() {
      _editingId = outfit.id;
      _name.text = outfit.name;
      _notes.text = outfit.notes;

      _tags
        ..clear()
        ..addAll(outfit.tags);

      _selected.clear();

      _accessories
        ..clear()
        ..addAll(outfit.accessories.map(_find).whereType<ClothingItem>());

      for (final slot in _slots.keys) {
        if (slot == 'accessories') continue;

        final item = _find(outfit.itemFor(slot));

        if (item != null) {
          _selected[slot] = item;
        }
      }
    });

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }

    _notify('Editing ${outfit.name}.');
  }

  Future<void> _delete(Outfit outfit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Container(
            width: 460,
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F5EE),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.azureStBlue, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Spacer(),
                    const Expanded(
                      flex: 6,
                      child: Text(
                        'Delete this outfit?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.azureSanMarino,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: InkWell(
                          onTap: () => Navigator.pop(dialogContext, false),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.close,
                              color: AppColors.azureSanMarino,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.azureMartinique,
                      height: 1.5,
                    ),
                    children: [
                      const TextSpan(text: '"'),
                      TextSpan(
                        text: outfit.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                        text: '" will be removed from your saved outfits. This can\'t be undone.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 126,
                      height: 44,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.azureSanMarino,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    SizedBox(
                      width: 126,
                      height: 44,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE53020),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;
    if (_busy) return;

    final toast = AppToast.show(
      context,
      'Deleting outfit...',
      type: AppToastType.loading,
    );

    setState(() => _busy = true);

    try {
      await _service.delete(outfit.id);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      if (_editingId == outfit.id) {
        _reset();
      }

      toast.update('Outfit deleted successfully!', type: AppToastType.success);

      await _reload();
    } catch (e) {
      if (!mounted) {
        toast.dismiss();
        return;
      }

      toast.update('Failed to delete outfit: $e', type: AppToastType.error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _share(Outfit outfit) async {
    if (_busy) return;

    final toast = AppToast.show(
      context,
      'Sharing outfit to community...',
      type: AppToastType.loading,
    );

    setState(() => _busy = true);

    try {
      await _service.share(outfit.id);

      if (!mounted) {
        toast.dismiss();
        return;
      }

      toast.update('Outfit shared to community!', type: AppToastType.success);
    } catch (e) {
      if (!mounted) {
        toast.dismiss();
        return;
      }

      toast.update('Failed to share outfit: $e', type: AppToastType.error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _photo(ClothingItem item) => ClosetPhoto(
    imageUrl: ClosetImageUrl.resolve(item),
    fit: BoxFit.contain,
    iconSize: 26,
  );

  Widget _panel(String title, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(color: AppColors.azureStBlue, width: 1.6),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.azureSanMarino,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 8,
          children: [
            const Text(
              'Mix',
              style: TextStyle(
                color: AppColors.azureSanMarino,
                fontWeight: FontWeight.w800,
                fontSize: 36,
              ),
            ),
            Container(
              width: 39,
              height: 39,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFA3C96A),
                shape: BoxShape.circle,
              ),
              child: const Text(
                '&',
                style: TextStyle(
                  color: AppColors.azureMartinique,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
            ),
            Transform.rotate(
              angle: -0.045,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAE0C6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Match',
                  style: TextStyle(
                    color: AppColors.azureMartinique,
                    fontWeight: FontWeight.w800,
                    fontSize: 31,
                  ),
                ),
              ),
            ),
            Transform.rotate(
              angle: 0.06,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE6AF),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'your way',
                  style: TextStyle(
                    color: AppColors.azureSanMarino,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _closetPanel() {
    final filtered = _closet
        .where((item) => _filter == 'all' || item.category == _filter)
        .toList();

    return _panel(
      'Your closet',
      Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in ['all', ..._slots.keys])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(filter == 'all' ? 'ALL' : _slots[filter]!),
                      selected: _filter == filter,
                      onSelected: (_) {
                        setState(() => _filter = filter);
                      },
                      selectedColor: AppColors.azureSanMarino,
                      labelStyle: TextStyle(
                        color: _filter == filter
                            ? Colors.white
                            : AppColors.azureSanMarino,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Your closet is empty for this category.',
                textAlign: TextAlign.center,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth > 550 ? 4 : 3;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: count,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.77,
                  ),
                  itemBuilder: (context, index) {
                    final item = filtered[index];

                    final picked = item.category == 'accessories'
                        ? _accessories.any((e) => e.id == item.id)
                        : _selected[item.category]?.id == item.id;

                    return InkWell(
                      onTap: () => _choose(item),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: picked
                                ? AppColors.azureSanMarino
                                : AppColors.azureStBlue,
                            width: picked ? 2 : 1,
                          ),
                          color: item.status == 'ready'
                              ? Colors.white
                              : AppColors.orangePearlBrush,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Positioned.fill(child: _photo(item)),
                                  if (item.status != 'ready')
                                    const Positioned(
                                      bottom: 0,
                                      left: 0,
                                      right: 0,
                                      child: Text(
                                        'In the wash',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 10),
                                      ),
                                    ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: Icon(
                                      picked
                                          ? Icons.check_circle
                                          : Icons.add_circle_outline,
                                      size: 19,
                                      color: AppColors.azureSanMarino,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _pickSlot(String slot) async {
    final options = _closet
        .where((item) => item.category == slot && item.status == 'ready')
        .toList();

    if (options.isEmpty) {
      _notify(
        'No ready-to-wear ${_slots[slot]} in your closet.',
        type: AppToastType.error,
      );
      return;
    }

    final choice = await showModalBottomSheet<ClothingItem>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.orangeLinen,
      builder: (context) => SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Choose ${_slots[slot]}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final item in options)
              ListTile(
                leading: SizedBox(width: 54, child: _photo(item)),
                title: Text(item.name),
                onTap: () => Navigator.pop(context, item),
              ),
          ],
        ),
      ),
    );

    if (choice != null && mounted) _choose(choice);
  }

  Widget _slotsPanel() {
    return _panel(
      'Outfit builder',
      Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : _shuffle,
                icon: const Icon(Icons.shuffle),
                label: const Text('Shuffle'),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _reset,
                icon: const Icon(Icons.refresh),
                label: const Text('Reset'),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.18,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final entry in _slots.entries)
                _slotTile(entry.key, entry.value),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Style tip: Layer your favorite pieces '
            'to complete your look!',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _slotTile(String key, String label) {
    final accessoryMode = key == 'accessories';
    final selected = accessoryMode ? null : _selected[key];
    final filled = accessoryMode ? _accessories.isNotEmpty : selected != null;

    return InkWell(
      onTap: () => _pickSlot(key),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.whiteSolid,
          border: Border.all(color: AppColors.azureStBlue),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.azureSanMarino,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: filled
                  ? accessoryMode
                        ? ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final item in _accessories)
                                SizedBox(
                                  width: 64,
                                  child: Column(
                                    children: [
                                      Expanded(child: _photo(item)),
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 9),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          )
                        : _photo(selected!)
                  : const Center(
                      child: Icon(
                        Icons.add_circle_outline,
                        color: AppColors.azure57,
                        size: 34,
                      ),
                    ),
            ),
            if (filled)
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (accessoryMode) {
                        _accessories.clear();
                      } else {
                        _selected.remove(key);
                      }
                    });
                  },
                  child: const Icon(Icons.close, size: 17),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailsPanel() {
    return _panel(
      'Outfit details',
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Outfit name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Give your outfit a name.'
                  : null,
            ),
            const SizedBox(height: 8),
            const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final tag in _styles)
                  FilterChip(
                    label: Text(tag),
                    selected: _tags.contains(tag),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _tags.add(tag);
                        } else {
                          _tags.remove(tag);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : () => _save(),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(_editingId == null ? 'Save outfit' : 'Update outfit'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.azureSanMarino,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _save(shareAfterSave: true),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share to community'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.azureMartinique,
                backgroundColor: const Color(0xFFFFE6AF),
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            if (_editingId != null)
              TextButton(
                onPressed: _busy ? null : _reset,
                child: const Text('Start a new outfit'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailPieceCard({
    required String category,
    required ClothingItem item,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F6EF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7DECF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F1EC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: _photo(item),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            category.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              color: Color(0xFF9E896D),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.azureMartinique,
            ),
          ),
        ],
      ),
    );
  }

  void _details(Outfit outfit) {
    final pieces = <Map<String, dynamic>>[];

    final topItem = _find(outfit.top);
    if (topItem != null) {
      pieces.add({'category': 'Top', 'item': topItem});
    }

    final bottomItem = _find(outfit.bottom);
    if (bottomItem != null) {
      pieces.add({'category': 'Bottom', 'item': bottomItem});
    }

    final shoesItem = _find(outfit.shoes);
    if (shoesItem != null) {
      pieces.add({'category': 'Shoes', 'item': shoesItem});
    }

    final outerwearItem = _find(outfit.outerwear);
    if (outerwearItem != null) {
      pieces.add({'category': 'Outerwear', 'item': outerwearItem});
    }

    final dressesItem = _find(outfit.dresses);
    if (dressesItem != null) {
      pieces.add({'category': 'Dresses', 'item': dressesItem});
    }

    for (final accessoryId in outfit.accessories) {
      final accessoryItem = _find(accessoryId);
      if (accessoryItem != null) {
        pieces.add({'category': 'Accessories', 'item': accessoryItem});
      }
    }

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final dialogWidth = screenWidth > 900 ? 760.0 : screenWidth * 0.92;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Container(
            width: dialogWidth,
            constraints: const BoxConstraints(maxHeight: 770),
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F5EE),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.azureStBlue, width: 2),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Spacer(),
                    Expanded(
                      flex: 6,
                      child: Text(
                        outfit.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.azureSanMarino,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: InkWell(
                          onTap: () => Navigator.pop(dialogContext),
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.close,
                              color: AppColors.azureSanMarino,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: GridView.builder(
                      padding: const EdgeInsets.only(right: 8),
                      itemCount: pieces.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.72,
                          ),
                      itemBuilder: (context, index) {
                        final piece = pieces[index];
                        return _detailPieceCard(
                          category: piece['category'] as String,
                          item: piece['item'] as ClothingItem,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _edit(outfit);
                          },
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text(
                            'Edit Outfit',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF4B345D),
                            foregroundColor: const Color(0xFFFFE58E),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _delete(outfit);
                          },
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text(
                            'Delete Outfit',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFF3E08D),
                            foregroundColor: const Color(0xFF4B345D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                            _share(outfit);
                          },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text(
                      'Share to Community',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.azureSanMarino,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _savedPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Saved outfits ★',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.azureSanMarino,
          ),
        ),
        const SizedBox(height: 14),
        if (_saved.isEmpty)
          _panel(
            'No saved outfits yet',
            const Text(
              'Build a look above and hit Save outfit. '
              'It will show up here.',
              textAlign: TextAlign.center,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _saved.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: constraints.maxWidth > 700 ? 4 : 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.83,
                ),
                itemBuilder: (context, index) {
                  final outfit = _saved[index];

                  final pieces = <ClothingItem>[
                    for (final slot in _slots.keys)
                      if (slot != 'accessories' &&
                          _find(outfit.itemFor(slot)) != null)
                        _find(outfit.itemFor(slot))!,
                    for (final id in outfit.accessories)
                      if (_find(id) != null) _find(id)!,
                  ];

                  return InkWell(
                    onTap: () => _details(outfit),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.azureStBlue),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: GridView.count(
                              crossAxisCount: 2,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                for (final item in pieces.take(4)) _photo(item),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            outfit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            outfit.tags.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      appBar: AppBar(
        title: const Text('Mix & Match'),
        backgroundColor: AppColors.orangeLinen,
        foregroundColor: AppColors.azureMartinique,
        actions: [
          IconButton(
            onPressed: _loading ? null : () => _reload(showToast: true),
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: const Text(
                      'Unable to display outfits.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _reload(showToast: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => _reload(showToast: true),
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  _header(),
                  const SizedBox(height: 20),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final closet = _closetPanel();
                      final builder = _slotsPanel();
                      final details = _detailsPanel();

                      if (constraints.maxWidth <= 1000) {
                        return Column(
                          children: [
                            closet,
                            const SizedBox(height: 16),
                            builder,
                            const SizedBox(height: 16),
                            details,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: closet),
                          const SizedBox(width: 14),
                          Expanded(flex: 4, child: builder),
                          const SizedBox(width: 14),
                          Expanded(flex: 3, child: details),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  _savedPanel(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }
}
