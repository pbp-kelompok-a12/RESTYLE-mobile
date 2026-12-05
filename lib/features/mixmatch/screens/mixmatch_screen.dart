import 'dart:math';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../closet/models/clothing_item.dart';
import '../../closet/utils/closet_image_url.dart';
import '../../closet/widgets/closet_photo.dart';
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
  'Casual', 'Formal', 'Street', 'Minimal',
  'Sporty', 'Party', 'Cozy', 'Vintage',
];

class MixMatchScreen extends StatefulWidget {
  const MixMatchScreen({super.key});

  @override
  State<MixMatchScreen> createState() => _MixMatchScreenState();
}

class _MixMatchScreenState extends State<MixMatchScreen> {
  final _service = MixmatchService();
  final _rng = Random();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();

  List<ClothingItem> _closet = [];
  final Map<String, ClothingItem> _selected = {};
  final List<ClothingItem> _accessories = [];
  final Set<String> _tags = {};

  String _filter = 'all';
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
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final closet = await _service.getCloset();
      if (!mounted) return;
      setState(() => _closet = closet);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _choose(ClothingItem item) {
    if (item.status != 'ready') {
      _notify('This piece is in the wash.');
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

  void _reset() {
    setState(() {
      _selected.clear();
      _accessories.clear();
      _tags.clear();
      _name.clear();
      _notes.clear();
      _filter = 'all';
    });
  }

  void _shuffle() {
    final ready = _closet
        .where((item) => item.status == 'ready')
        .toList();

    if (ready.isEmpty) {
      _notify('No ready-to-wear items in your closet.');
      return;
    }

    setState(() {
      _selected.clear();
      _accessories.clear();

      for (final slot in _slots.keys) {
        final options = ready
            .where((item) => item.category == slot)
            .toList();

        if (options.isEmpty) continue;

        if (slot == 'accessories') {
          options.shuffle(_rng);
          _accessories.addAll(
            options.take(min(2, options.length)),
          );
        } else {
          _selected[slot] =
              options[_rng.nextInt(options.length)];
        }
      }
    });
  }

  Map<String, dynamic> _payload() => {
    'name': _name.text.trim(),
    'notes': _notes.text.trim(),
    'tags': _tags.toList(),
    for (final slot in _slots.keys)
      if (slot != 'accessories')
        slot: _selected[slot]?.id,
    'accessories': _accessories.map((e) => e.id).toList(),
  };

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_selected.isEmpty && _accessories.isEmpty) {
      _notify('Pick at least one piece first.');
      return;
    }

    setState(() => _busy = true);

    try {
      await _service.create(_payload());
      if (!mounted) return;
      _notify('Outfit saved successfully!');
      _reset();
      await _reload();
    } catch (e) {
      if (mounted) _notify('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _photo(ClothingItem item) => ClosetPhoto(
    imageUrl: ClosetImageUrl.resolve(item),
    fit: BoxFit.contain,
    iconSize: 26,
  );

  Widget _panel(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(
          color: AppColors.azureStBlue,
          width: 1.6,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.azureSanMarino,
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
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: AppColors.azureSanMarino,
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
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.azureMartinique,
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
                    fontSize: 31,
                    fontWeight: FontWeight.w800,
                    color: AppColors.azureMartinique,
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
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.azureSanMarino,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Create, save, and share outfits from your own closet!',
          style: TextStyle(
            color: AppColors.azureDolphin,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _closetPanel() {
    final filtered = _closet.where(
      (item) => _filter == 'all' || item.category == _filter,
    ).toList();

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
                      label: Text(
                        filter == 'all' ? 'ALL' : _slots[filter]!,
                      ),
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
              child: Text('Your closet is empty.'),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        constraints.maxWidth > 550 ? 4 : 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.77,
                  ),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final picked =
                        item.category == 'accessories'
                            ? _accessories.any(
                                (e) => e.id == item.id,
                              )
                            : _selected[item.category]?.id ==
                                item.id;

                    return InkWell(
                      onTap: () => _choose(item),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(12),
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
                                  Positioned.fill(
                                    child: _photo(item),
                                  ),
                                  if (item.status != 'ready')
                                    const Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 0,
                                      child: Text(
                                        'In the wash',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 10),
                                      ),
                                    ),
                                  Positioned(
                                    right: 2,
                                    top: 2,
                                    child: Icon(
                                      picked
                                          ? Icons.check_circle
                                          : Icons.add_circle_outline,
                                      size: 19,
                                      color:
                                          AppColors.azureSanMarino,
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
    final options = _closet.where(
      (item) =>
          item.category == slot && item.status == 'ready',
    ).toList();

    if (options.isEmpty) {
      _notify('No ready-to-wear ${_slots[slot]} available.');
      return;
    }

    final choice =
        await showModalBottomSheet<ClothingItem>(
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
                leading: SizedBox(
                  width: 54,
                  child: _photo(item),
                ),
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
    final filled = accessoryMode
        ? _accessories.isNotEmpty
        : selected != null;

    return InkWell(
      onTap: () => _pickSlot(key),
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
                fontWeight: FontWeight.bold,
                color: AppColors.azureSanMarino,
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
                                      style: const TextStyle(
                                        fontSize: 9,
                                      ),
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
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Give your outfit a name.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Tags',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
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
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save outfit'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.azureSanMarino,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                ),
              ),
            ),
          ],
        ),
      ),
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
            onPressed: _loading ? null : _reload,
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
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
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
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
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
                      const Text(
                        'Saved outfits ★',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.azureSanMarino,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _panel(
                        'Outfit saved',
                        const Text(
                          'Saved outfit cards will be added '
                          'in the next step.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
    );
  }
}