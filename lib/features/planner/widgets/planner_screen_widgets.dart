part of 'package:restyle_mobile/features/planner/screens/planner_screen.dart';

class _WeatherPreview extends StatelessWidget {
  const _WeatherPreview({
    required this.location,
    required this.weather,
    required this.isLoading,
    required this.error,
    required this.onChooseLocation,
    required this.onRefresh,
    required this.onUseGps,
  });

  final Map<String, dynamic>? location;
  final Map<String, dynamic>? weather;
  final bool isLoading;
  final String? error;
  final Future<Map<String, dynamic>?> Function() onChooseLocation;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onUseGps;

  @override
  Widget build(BuildContext context) {
    final theme = weather?['theme']?.toString() ?? 'sunny';
    final condition = weather?['condition']?.toString();
    final temperature = weather?['temperature'];
    final locationName = weather?['location']?.toString() ?? location?['name']?.toString();
    final icon = switch (theme) {
      'sunny' => Icons.wb_sunny_rounded,
      'cloudy' || 'moderate' => Icons.cloud_rounded,
      'rainy' || 'drizzle' => Icons.grain_rounded,
      'thunderstorm' || 'stormy' => Icons.thunderstorm_rounded,
      'snowy' => Icons.ac_unit_rounded,
      _ => Icons.cloud_queue_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _weatherColors(theme),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.whiteSolid, size: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoading
                      ? 'Memuat cuaca...'
                      : condition ?? 'Cuaca saat ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.whiteSolid,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                if (weather != null)
                  Text(
                    '${temperature ?? '--'}°  ·  ${locationName ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 12,
                    ),
                  )
                else if (error != null)
                  Text(
                    error!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 12,
                    ),
                  )
                else if (isLoading)
                  const Text(
                    'Mengambil lokasi perangkat...',
                    style: TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 12,
                    ),
                  )
                else
                  const Text(
                    'Cari kota untuk melihat cuaca dan rekomendasi outfit.',
                    maxLines: 2,
                    style: TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _WeatherAction(
                      label: location == null ? 'Pilih lokasi' : 'Ganti lokasi',
                      icon: Icons.location_on_outlined,
                      onTap: isLoading ? null : () { onChooseLocation(); },
                    ),
                    if (location == null && error != null)
                      _WeatherAction(
                        label: 'Coba GPS',
                        icon: Icons.my_location_rounded,
                        onTap: isLoading ? null : () { onUseGps(); },
                      ),
                    if (location != null)
                      _WeatherAction(
                        label: 'Perbarui',
                        icon: Icons.refresh_rounded,
                        onTap: isLoading ? null : () { onRefresh(); },
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (isLoading) ...[
            const SizedBox(width: 10),
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.whiteSolid,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

List<Color> _weatherColors(String theme) => switch (theme) {
      'sunny' => [AppColors.weatherSunnyStart, AppColors.weatherSunnyEnd],
      'cloudy' || 'moderate' => [
          AppColors.weatherCloudyStart,
          AppColors.weatherCloudyEnd,
        ],
      'rainy' => [AppColors.weatherRainyStart, AppColors.weatherRainyEnd],
      'drizzle' => [AppColors.weatherDrizzleStart, AppColors.weatherDrizzleEnd],
      'thunderstorm' || 'stormy' => [
          AppColors.weatherThunderstormStart,
          AppColors.weatherThunderstormEnd,
        ],
      'snowy' => [AppColors.weatherSnowyStart, AppColors.weatherSnowyEnd],
      _ => [AppColors.weatherNeutralStart, AppColors.weatherNeutralEnd],
    };

class _WeatherAction extends StatelessWidget {
  const _WeatherAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.white84,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: AppColors.azureMartinique),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.azureMartinique,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _ForecastWeatherCard extends StatelessWidget {
  const _ForecastWeatherCard({
    required this.weather,
    required this.locationName,
    required this.isLoading,
    required this.error,
    required this.onChangeLocation,
    required this.onRetry,
  });

  final Map<String, dynamic>? weather;
  final String? locationName;
  final bool isLoading;
  final String? error;
  final VoidCallback onChangeLocation;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final noData = weather?['no_data'] == true;
    final theme = weather?['theme']?.toString() ?? 'neutral';
    final condition = weather?['condition']?.toString();
    final temperature = weather?['temperature'];
    final icon = switch (theme) {
      'sunny' => Icons.wb_sunny_rounded,
      'cloudy' || 'moderate' => Icons.cloud_rounded,
      'rainy' || 'drizzle' => Icons.grain_rounded,
      'thunderstorm' || 'stormy' => Icons.thunderstorm_rounded,
      'snowy' => Icons.ac_unit_rounded,
      _ => Icons.cloud_queue_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _weatherColors(theme),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.whiteSolid, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoading
                      ? 'Memuat prakiraan...'
                      : noData
                          ? 'Prakiraan tidak tersedia'
                          : condition ??
                              (error == null ? 'Cuaca belum dimuat' : 'Cuaca gagal dimuat'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.whiteSolid,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (temperature != null && !noData)
                  Text(
                    '$temperature°  ·  ${locationName ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 11,
                    ),
                  )
                else if (locationName != null)
                  Text(
                    locationName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 11,
                    ),
                  ),
                if (error != null)
                  Text(
                    error!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteSolid,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: isLoading
                ? null
                : error != null
                    ? onRetry
                    : onChangeLocation,
            icon: Icon(
              error != null ? Icons.refresh_rounded : Icons.location_on_outlined,
              color: AppColors.whiteSolid,
            ),
            tooltip: error != null ? 'Coba lagi' : 'Ganti lokasi',
          ),
        ],
      ),
    );
  }
}

class _WeekArrow extends StatelessWidget {
  const _WeekArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.yellowPeachYellow,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: AppColors.azureSanMarino, size: 26),
          ),
        ),
      );
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.weekday,
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.hasPlan,
    required this.onTap,
  });

  final String weekday;
  final String day;
  final bool isToday;
  final bool isSelected;
  final bool hasPlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 68,
        child: Material(
          color: AppColors.orangeLinen,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.azureSanMarino
                    : AppColors.whiteSolid,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? AppColors.azureSanMarino
                      : AppColors.orangePearlBrush,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.whiteSolid
                          : AppColors.azureDolphin,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: 27,
                    height: 27,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isToday
                          ? AppColors.yellowPeachYellow
                          : AppColors.orangeLinenTransparent,
                      shape: BoxShape.circle,
                      border: isToday
                          ? Border.all(color: AppColors.yellowPeachYellow)
                          : null,
                    ),
                    child: Text(
                      day,
                      style: TextStyle(
                        color: isToday
                            ? AppColors.azureSanMarino
                            : isSelected
                                ? AppColors.whiteSolid
                                : AppColors.azureMartinique,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (hasPlan) ...[
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.greenEcoLeaf,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

class _SelectedDaySlot extends StatelessWidget {
  const _SelectedDaySlot({
    this.slot,
    this.itemsById = const {},
    this.onTap,
  })
      : message = null,
        onRetry = null,
        loading = false;

  const _SelectedDaySlot.loading()
      : slot = null,
        itemsById = const {},
        onTap = null,
        message = null,
        onRetry = null,
        loading = true;

  const _SelectedDaySlot.error({required this.message, required this.onRetry})
      : slot = null,
        itemsById = const {},
        onTap = null,
        loading = false;

  final Map<String, dynamic>? slot;
  final Map<int, ClothingItem> itemsById;
  final VoidCallback? onTap;
  final String? message;
  final VoidCallback? onRetry;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final rawPlan = slot?['plan'];
    final plan = rawPlan is Map ? Map<String, dynamic>.from(rawPlan) : null;
    final rawOutfit = plan?['outfit'];
    final outfit = rawOutfit is Map
        ? Map<String, dynamic>.from(rawOutfit)
        : null;
    final outfitName = outfit?['name']?.toString();
    final tags = outfit?['tags'];
    final status = slot?['status']?.toString();

    return Material(
      color: AppColors.whiteSolid,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 174),
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.azure57, width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.azureSanMarino,
                  ),
                )
              : message != null
                  ? _LoadError(message: message!, onRetry: onRetry!)
                  : outfit == null
                      ? const _EmptyPlan()
                      : _PlannedOutfit(
                          name: outfitName?.isNotEmpty == true
                              ? outfitName!
                              : 'Outfit terencana',
                          status: status,
                          tags: tags is List ? tags : const [],
                          outfitItems: outfit['items'] is Map
                              ? Map<String, dynamic>.from(
                                  outfit['items'] as Map,
                                )
                              : const {},
                          itemsById: itemsById,
                        ),
      ),
      )
    );
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan();

  @override
  Widget build(BuildContext context) => const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_circle_outline_rounded,
              color: AppColors.azurePoloBlue, size: 40),
          SizedBox(height: 10),
          Text(
            'Belum ada outfit',
            style: TextStyle(
              color: AppColors.azureSanMarino,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Outfit untuk hari terpilih akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.azureDolphin, fontSize: 12),
          ),
        ],
      );
}

class _PlannedOutfit extends StatelessWidget {
  const _PlannedOutfit({
    required this.name,
    required this.status,
    required this.tags,
    required this.outfitItems,
    required this.itemsById,
  });

  final String name;
  final String? status;
  final List<dynamic> tags;
  final Map<String, dynamic> outfitItems;
  final Map<int, ClothingItem> itemsById;

  ClothingItem? _piece(String slot) {
    final id = outfitItems[slot];
    if (id is! num) return null;
    return itemsById[id.toInt()];
  }

  List<ClothingItem> get _accessories {
    final ids = outfitItems['accessories'];
    if (ids is! List) return const [];
    return ids
        .whereType<num>()
        .map((id) => itemsById[id.toInt()])
        .whereType<ClothingItem>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isWashing = status == 'washing';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [_StatusPill(isWashing: isWashing)],
        ),
        const SizedBox(height: 10),
        _OutfitFlat(
          top: _piece('top'),
          bottom: _piece('bottom'),
          shoes: _piece('shoes'),
          outerwear: _piece('outerwear'),
          dress: _piece('dresses'),
          accessories: _accessories,
        ),
        const SizedBox(height: 14),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.azureSanMarino,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            tags.map((tag) => tag.toString()).join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.azureDolphin,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

class _OutfitFlat extends StatelessWidget {
  const _OutfitFlat({
    required this.top,
    required this.bottom,
    required this.shoes,
    required this.outerwear,
    required this.dress,
    required this.accessories,
    this.height = 220,
  });

  final ClothingItem? top;
  final ClothingItem? bottom;
  final ClothingItem? shoes;
  final ClothingItem? outerwear;
  final ClothingItem? dress;
  final List<ClothingItem> accessories;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.orangeLinen,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            if (outerwear != null)
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    Expanded(child: _OutfitPiece(item: outerwear)),
                    if (dress == null) const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(
                    flex: 4,
                    child: _OutfitPiece(item: dress ?? top),
                  ),
                  if (dress == null)
                    Expanded(flex: 5, child: _OutfitPiece(item: bottom)),
                  Expanded(flex: 3, child: _OutfitPiece(item: shoes)),
                ],
              ),
            ),
            if (accessories.isNotEmpty)
              Expanded(
                flex: 1,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: accessories.length.clamp(0, 4).toInt(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemBuilder: (context, index) =>
                      _OutfitPiece(item: accessories[index]),
                ),
              ),
          ],
        ),
      );
}

class _OutfitPiece extends StatelessWidget {
  const _OutfitPiece({required this.item});

  final ClothingItem? item;

  String? _imageUrl(ClothingItem item) {
    final value = item.photoUrl?.trim().isNotEmpty == true
        ? item.photoUrl!.trim()
        : item.photo?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    return uri.hasScheme
        ? value
        : Uri.parse(ApiConstants.baseUrl).resolve(value).toString();
  }

  Color _swatchColor() {
    final value = item?.colorHex.replaceFirst('#', '');
    final parsed = value == null ? null : int.tryParse(value, radix: 16);
    return parsed == null
        ? AppColors.orangePearlBrush
        : Color(0xFF000000 | parsed);
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = item;
    if (currentItem == null) return const SizedBox.expand();
    final imageUrl = _imageUrl(currentItem);
    return Padding(
      padding: const EdgeInsets.all(3),
      child: imageUrl == null
          ? _PieceFallback(color: _swatchColor())
          : Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  _PieceFallback(color: _swatchColor()),
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
            ),
    );
  }
}

class _PieceFallback extends StatelessWidget {
  const _PieceFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.orangePearlBrush),
          ),
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isWashing});

  final bool isWashing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isWashing ? AppColors.pillWashingBg : AppColors.pillReadyBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          isWashing ? 'Dicuci' : 'Siap',
          style: TextStyle(
            color: isWashing
                ? AppColors.pillWashingText
                : AppColors.pillReadyText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: AppColors.azureDolphin, size: 32),
          const SizedBox(height: 8),
          Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.azureDolphin, fontSize: 12),
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba lagi'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.azureSanMarino,
            ),
          ),
        ],
      );
}

class _LaundryScheduleCard extends StatelessWidget {
  const _LaundryScheduleCard({
    required this.weekdays,
    required this.durationDays,
    required this.isLoading,
    required this.isSaving,
    required this.isSaved,
    required this.loadError,
    required this.saveError,
    required this.onToggleWeekday,
    required this.onDurationChange,
    required this.onRetry,
  });

  final List<int> weekdays;
  final int durationDays;
  final bool isLoading;
  final bool isSaving;
  final bool isSaved;
  final String? loadError;
  final String? saveError;
  final ValueChanged<int> onToggleWeekday;
  final ValueChanged<int> onDurationChange;
  final VoidCallback onRetry;

  static const _weekdayLabels = [
    'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min',
  ];

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.whiteSolid,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.orangePearlBrush),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_laundry_service_outlined,
                  color: AppColors.azureSanMarino,
                  size: 22,
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Jadwal laundry',
                    style: TextStyle(
                      color: AppColors.azureMartinique,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isSaving)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.azureSanMarino,
                    ),
                  )
                else if (isSaved)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.pillReadyText,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (isLoading)
              const LinearProgressIndicator(
                color: AppColors.azureSanMarino,
                backgroundColor: AppColors.orangePearlBrush,
              )
            else if (loadError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loadError!,
                      style: const TextStyle(
                        color: AppColors.azureDolphin,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            else ...[
              Text(
                'Item yang direncanakan masuk cucian keesokan harinya, lalu siap '
                'kembali $durationDays hari setelah jadwal laundry berikutnya.',
                style: TextStyle(
                  color: AppColors.azureDolphin,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: List.generate(_weekdayLabels.length, (day) {
                  final selected = weekdays.contains(day);
                  return ChoiceChip(
                    label: Text(_weekdayLabels[day]),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => onToggleWeekday(day),
                    selectedColor: AppColors.azureSanMarino,
                    backgroundColor: AppColors.orangeLinen,
                    labelStyle: TextStyle(
                      color: selected
                          ? AppColors.whiteSolid
                          : AppColors.azureMartinique,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: selected
                          ? AppColors.azureSanMarino
                          : AppColors.orangePearlBrush,
                    ),
                    shape: const StadiumBorder(),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Durasi laundry',
                      style: TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _LaundryDurationButton(
                    icon: Icons.remove_rounded,
                    onPressed: durationDays > 1
                        ? () => onDurationChange(-1)
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$durationDays hari',
                      style: const TextStyle(
                        color: AppColors.azureSanMarino,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _LaundryDurationButton(
                    icon: Icons.add_rounded,
                    onPressed: durationDays < 31
                        ? () => onDurationChange(1)
                        : null,
                  ),
                ],
              ),
              if (saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  saveError!,
                  style: const TextStyle(
                    color: AppColors.redCherry,
                    fontSize: 12,
                  ),
                ),
              ],
              if (isSaved) ...[
                const SizedBox(height: 6),
                const Text(
                  'Jadwal laundry tersimpan.',
                  style: TextStyle(
                    color: AppColors.pillReadyText,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ],
        ),
      );
}

class _LaundryDurationButton extends StatelessWidget {
  const _LaundryDurationButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.yellowPeachYellow,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(
              icon,
              size: 18,
              color: onPressed == null
                  ? AppColors.azure57
                  : AppColors.azureSanMarino,
            ),
          ),
        ),
      );
}

