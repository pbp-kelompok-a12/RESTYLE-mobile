import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/post.dart';
import '../services/community_service.dart';

// Closet item selection modal.

class ClosetTagPicker extends StatefulWidget {
  const ClosetTagPicker({required this.initialSelection, super.key});
  final Map<int, CommunityTaggedItem> initialSelection;

  @override
  State<ClosetTagPicker> createState() => ClosetTagPickerState();
}

class ClosetTagPickerState extends State<ClosetTagPicker> {
  final CommunityService _service = CommunityService();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<CommunityTaggedItem>> _itemsFuture;
  late Map<int, CommunityTaggedItem> _selected;

  String _query = '';

  @override
  void initState() {
    super.initState();

    _selected = Map.of(widget.initialSelection);
    _itemsFuture = _service.getClosetItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleItem(CommunityTaggedItem item) {
    if (_selected.containsKey(item.id)) {
      setState(() => _selected.remove(item.id));
      return;
    }

    if (_selected.length >= 5) {
      AppToast.show(
        context,
        'You can tag up to 5 closet items.',
        type: AppToastType.error,
      );
      return;
    }

    setState(() => _selected[item.id] = item);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tag closet items',
                      style: TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${_selected.length}/5 selected',
                    style: const TextStyle(
                      color: AppColors.azureSanMarino,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Choose items from your digital closet.',
                  style: TextStyle(color: AppColors.azureDolphin),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search your closet...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.whiteSolid,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              Expanded(
                child: FutureBuilder<List<CommunityTaggedItem>>(
                  future: _itemsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Unable to load your closet.'),
                            TextButton(
                              onPressed: () => setState(
                                () => _itemsFuture = _service.getClosetItems(),
                              ),
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                      );
                    }

                    final items = (snapshot.data ?? [])
                        .where(
                          (item) =>
                              item.name.toLowerCase().contains(_query) ||
                              item.category.toLowerCase().contains(_query),
                        )
                        .toList();

                    if (items.isEmpty) {
                      return const Center(
                        child: Text(
                          'No closet items found.',
                          style: TextStyle(color: AppColors.azureDolphin),
                        ),
                      );
                    }

                    return GridView.builder(
                      itemCount: items.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 160,
                            mainAxisExtent: 175,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemBuilder: (context, index) {
                        final item = items[index];

                        final selected = _selected.containsKey(item.id);

                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _toggleItem(item),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.yellowPeachYellow
                                  : AppColors.whiteSolid,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? AppColors.azureSanMarino
                                    : AppColors.orangePearlBrush,
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child:
                                            item.photoUrl != null &&
                                                item.photoUrl!.isNotEmpty
                                            ? Image.network(
                                                item.photoUrl!,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, _, _) =>
                                                    const Icon(
                                                      Icons.checkroom,
                                                      size: 42,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.checkroom,
                                                size: 42,
                                              ),
                                      ),
                                      if (selected)
                                        const Positioned(
                                          top: 2,
                                          right: 2,
                                          child: Icon(
                                            Icons.check_circle,
                                            color: AppColors.azureSanMarino,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.azureMartinique,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  item.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.azureDolphin,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.azureSanMarino,
                    foregroundColor: AppColors.whiteSolid,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Done (${_selected.length} selected)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
