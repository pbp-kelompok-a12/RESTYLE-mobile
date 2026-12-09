part of 'package:restyle_mobile/features/planner/screens/planner_screen.dart';

class _OutfitPickerSheet extends StatefulWidget {
  const _OutfitPickerSheet({
    required this.service,
    required this.date,
    required this.dateLabel,
    required this.currentOutfitId,
    required this.itemsById,
    required this.weatherLocation,
    required this.currentWeather,
    required this.onPickLocation,
    required this.onActionStart,
    required this.onActionError,
  });

  final PlannerService service;
  final DateTime date;
  final String dateLabel;
  final int? currentOutfitId;
  final Map<int, ClothingItem> itemsById;
  final Map<String, dynamic>? weatherLocation;
  final Map<String, dynamic>? currentWeather;
  final Future<Map<String, dynamic>?> Function() onPickLocation;
  final VoidCallback onActionStart;
  final ValueChanged<String> onActionError;

  @override
  State<_OutfitPickerSheet> createState() => _OutfitPickerSheetState();
}

class _OutfitPickerSheetState extends State<_OutfitPickerSheet> {
  List<Map<String, dynamic>> _outfits = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  int? _selectedId;
  late Map<String, dynamic>? _weatherLocation = widget.weatherLocation;
  Map<String, dynamic>? _forecast;
  bool _isLoadingForecast = false;
  String? _forecastError;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.currentOutfitId;
    _loadOutfits();
    _loadForecast();
  }

  Future<void> _loadForecast() async {
    final location = _weatherLocation;
    if (location == null) {
      setState(() {
        _forecast = null;
        _forecastError = null;
        _isLoadingForecast = false;
      });
      return;
    }
    setState(() {
      _isLoadingForecast = true;
      _forecastError = null;
    });
    try {
      final today = DateTime.now();
      final isToday =
          widget.date.year == today.year &&
          widget.date.month == today.month &&
          widget.date.day == today.day;
      final current = widget.currentWeather;
      final sameCurrentLocation =
          current != null &&
          (current['latitude'] as num?)?.toDouble() ==
              (location['latitude'] as num).toDouble() &&
          (current['longitude'] as num?)?.toDouble() ==
              (location['longitude'] as num).toDouble();
      final forecast = isToday && sameCurrentLocation
          ? current
          : await widget.service.getForecast(
              date: widget.date,
              latitude: (location['latitude'] as num).toDouble(),
              longitude: (location['longitude'] as num).toDouble(),
            );
      if (!mounted) return;
      setState(() {
        _forecast = forecast;
        _isLoadingForecast = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _forecastError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingForecast = false;
      });
    }
  }

  Future<void> _changeWeatherLocation() async {
    final location = await widget.onPickLocation();
    if (!mounted || location == null) return;
    setState(() => _weatherLocation = location);
    _loadForecast();
  }

  String? _outfitWeatherCategory(Map<String, dynamic> outfit) {
    final rawItems = outfit['items'];
    if (rawItems is! Map) return null;
    final pieces = Map<String, dynamic>.from(rawItems);
    final ids = <int>[];
    for (final entry in pieces.entries) {
      if (entry.key == 'accessories') {
        if (entry.value is List) {
          ids.addAll(
            (entry.value as List).whereType<num>().map((id) => id.toInt()),
          );
        }
      } else if (entry.value is num) {
        ids.add((entry.value as num).toInt());
      }
    }
    final preferences = ids
        .map((id) => widget.itemsById[id]?.weather)
        .whereType<List<String>>()
        .map((weather) => weather.toSet())
        .toList();
    if (preferences.isEmpty) return null;
    final common = preferences
        .skip(1)
        .fold<Set<String>>(
          preferences.first,
          (shared, weather) => shared.intersection(weather),
        );
    const order = [
      'Hot',
      'Stormy',
      'Cool',
      'Moderate',
      'Rainy',
      'Drizzle',
      'Thunderstorm',
    ];
    for (final weather in order) {
      if (common.contains(weather)) return weather;
    }
    return null;
  }

  List<Map<String, dynamic>> get _recommendedOutfits {
    final category = _forecast?['category']?.toString();
    if (category == null || category.isEmpty || _forecast?['no_data'] == true) {
      return const [];
    }
    final recommended = _outfits
        .where((outfit) => _outfitWeatherCategory(outfit) == category)
        .toList();
    recommended.sort(
      (a, b) => (a['status'] == 'ready' ? 0 : 1).compareTo(
        b['status'] == 'ready' ? 0 : 1,
      ),
    );
    return recommended.take(3).toList();
  }

  Widget _buildOutfitContent(ScrollController scrollController) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.azureSanMarino),
      );
    }
    if (_error != null && _outfits.isEmpty) {
      return Center(
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.azureDolphin),
        ),
      );
    }

    final recommendations = _recommendedOutfits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ForecastWeatherCard(
          weather: _forecast,
          locationName: _weatherLocation?['name']?.toString(),
          isLoading: _isLoadingForecast,
          error: _forecastError,
          onChangeLocation: _changeWeatherLocation,
          onRetry: _loadForecast,
        ),
        const SizedBox(height: 14),
        const Text(
          'Direkomendasikan',
          style: TextStyle(
            color: AppColors.azureMartinique,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (_isLoadingForecast)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.azureSanMarino,
                ),
              ),
            ),
          )
        else if (recommendations.isNotEmpty)
          SizedBox(
            // Washing cards include an extra explanatory line and need more
            // vertical room than the ready cards in this horizontal list.
            height: recommendations.any(
              (outfit) => outfit['status'] == 'washing',
            )
                ? 236
                : 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recommendations.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final outfit = recommendations[index];
                final id = (outfit['id'] as num?)?.toInt();
                return SizedBox(
                  width: 260,
                  child: _OutfitOptionCard(
                    outfit: outfit,
                    itemsById: widget.itemsById,
                    selected: id != null && id == _selectedId,
                    enabled: !_isSaving && outfit['status'] != 'washing',
                    onTap: () => _selectOutfit(outfit),
                  ),
                );
              },
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _forecastError != null
                  ? 'Prakiraan tidak tersedia. Coba muat ulang cuaca.'
                  : _weatherLocation == null
                  ? 'Pilih lokasi untuk melihat rekomendasi cuaca.'
                  : _forecast?['no_data'] == true
                  ? 'Prakiraan belum tersedia untuk tanggal ini.'
                  : 'Belum ada outfit yang cocok dengan cuaca ini.',
              style: const TextStyle(
                color: AppColors.azureDolphin,
                fontSize: 12,
              ),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Semua Mix & Match',
          style: TextStyle(
            color: AppColors.azureMartinique,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _outfits.isEmpty
              ? const _NoOutfits()
              : ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: _outfits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final outfit = _outfits[index];
                    final id = (outfit['id'] as num?)?.toInt();
                    return _OutfitOptionCard(
                      outfit: outfit,
                      itemsById: widget.itemsById,
                      selected: id != null && id == _selectedId,
                      enabled: !_isSaving && outfit['status'] != 'washing',
                      onTap: () => _selectOutfit(outfit),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _loadOutfits() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await widget.service.getOutfits(widget.date);
      final rawOutfits = response['outfits'];
      final outfits = rawOutfits is List
          ? rawOutfits
                .whereType<Map>()
                .map((outfit) => Map<String, dynamic>.from(outfit))
                .toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _outfits = outfits;
        _selectedId =
            (response['selected_id'] as num?)?.toInt() ??
            widget.currentOutfitId;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _selectOutfit(Map<String, dynamic> outfit) async {
    if (_isSaving) return;
    final id = (outfit['id'] as num?)?.toInt();
    if (id == null || outfit['status'] == 'washing') return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    widget.onActionStart();
    try {
      await widget.service.savePlan(widget.date, id);
      if (mounted) {
        Navigator.of(context).pop(
          widget.currentOutfitId == null
              ? _PlannerPlanChange.created
              : _PlannerPlanChange.updated,
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      widget.onActionError(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _removePlan() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    widget.onActionStart();
    try {
      await widget.service.deletePlan(widget.date);
      if (mounted) Navigator.of(context).pop(_PlannerPlanChange.removed);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      widget.onActionError(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      minChildSize: .75,
      maxChildSize: .95,
      snap: true,
      snapSizes: const [.75, .95],
      shouldCloseOnMinExtent: true,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 14 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.orangePearlBrush,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Pilih outfit',
                style: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Untuk ${widget.dateLabel}',
                style: const TextStyle(
                  color: AppColors.azureDolphin,
                  fontSize: 14,
                ),
              ),
              if (_isSaving) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(
                  color: AppColors.azureSanMarino,
                  backgroundColor: AppColors.orangePearlBrush,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                _PickerError(message: _error!, onRetry: _loadOutfits),
              ],
              const SizedBox(height: 12),
              Expanded(child: _buildOutfitContent(scrollController)),
              if (widget.currentOutfitId != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _removePlan,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus jadwal outfit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.azureSanMarino,
                      side: const BorderSide(color: AppColors.azure57),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OutfitOptionCard extends StatelessWidget {
  const _OutfitOptionCard({
    required this.outfit,
    required this.itemsById,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Map<String, dynamic> outfit;
  final Map<int, ClothingItem> itemsById;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  ClothingItem? _piece(Map<String, dynamic> pieces, String slot) {
    final id = pieces[slot];
    if (id is! num) return null;
    return itemsById[id.toInt()];
  }

  @override
  Widget build(BuildContext context) {
    final rawPieces = outfit['items'];
    final pieces = rawPieces is Map
        ? Map<String, dynamic>.from(rawPieces)
        : <String, dynamic>{};
    final rawAccessories = pieces['accessories'];
    final accessories = rawAccessories is List
        ? rawAccessories
              .whereType<num>()
              .map((id) => itemsById[id.toInt()])
              .whereType<ClothingItem>()
              .toList()
        : <ClothingItem>[];
    final tags = outfit['tags'];
    final status = outfit['status']?.toString();
    final isWashing = status == 'washing';

    return Material(
      color: AppColors.whiteSolid,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColors.azureSanMarino
                  : AppColors.orangePearlBrush,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      outfit['name']?.toString() ?? 'Outfit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.azureSanMarino,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                  ],
                  _StatusPill(isWashing: isWashing),
                ],
              ),
              const SizedBox(height: 8),
              IgnorePointer(
                child: Opacity(
                  opacity: isWashing ? .5 : 1,
                  child: _OutfitFlat(
                    height: 100,
                    top: _piece(pieces, 'top'),
                    bottom: _piece(pieces, 'bottom'),
                    shoes: _piece(pieces, 'shoes'),
                    outerwear: _piece(pieces, 'outerwear'),
                    dress: _piece(pieces, 'dresses'),
                    accessories: accessories,
                  ),
                ),
              ),
              if (tags is List && tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  tags.map((tag) => tag.toString()).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.azureDolphin,
                    fontSize: 12,
                  ),
                ),
              ],
              if (isWashing) ...[
                const SizedBox(height: 6),
                const Text(
                  'Outfit ini belum bisa dijadwalkan karena item sedang dicuci.',
                  style: TextStyle(color: AppColors.redCherry, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NoOutfits extends StatelessWidget {
  const _NoOutfits();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.checkroom_outlined, color: AppColors.azure57, size: 44),
          SizedBox(height: 12),
          Text(
            'Belum ada Mix & Match tersimpan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.azureMartinique,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Buat outfit terlebih dahulu dari menu Mix & Match.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.azureDolphin, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _PickerError extends StatelessWidget {
  const _PickerError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.pillWashingBg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.azureMartinique,
              fontSize: 12,
            ),
          ),
        ),
        IconButton(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          color: AppColors.azureSanMarino,
          tooltip: 'Coba lagi',
        ),
      ],
    ),
  );
}
