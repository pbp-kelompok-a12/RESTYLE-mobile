import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../closet/models/clothing_item.dart';
import '../../closet/services/closet_service.dart';
import '../services/planner_location_service.dart';
import '../services/planner_service.dart';

/// First iteration of the mobile planner: weekly layout and visual foundation.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({this.isActive = true, super.key});

  final bool isActive;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final PlannerService _plannerService = PlannerService();
  final ClosetService _closetService = ClosetService();
  final PlannerLocationService _locationService = PlannerLocationService();
  late DateTime _weekStart;
  late DateTime _selectedDate;
  Map<String, Map<String, dynamic>> _weekSlots = {};
  // Lazy initialization also survives hot reloads that add this state field.
  late Map<int, ClothingItem> _itemsById = <int, ClothingItem>{};
  Future<List<ClothingItem>>? _closetItemsFuture;
  Map<String, dynamic>? _weatherLocation;
  Map<String, dynamic>? _currentWeather;
  bool _isLoadingWeather = false;
  String? _weatherError;
  bool _hasRequestedInitialGps = false;
  bool _isLoadingWeek = true;
  String? _weekError;
  int _weekRequestId = 0;

  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  @override
  void initState() {
    super.initState();
    _weekStart = _monday(DateTime.now());
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadWeek();
    if (widget.isActive) _requestInitialGps();
  }

  @override
  void didUpdateWidget(covariant PlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _requestInitialGps();
  }

  void _requestInitialGps() {
    if (_hasRequestedInitialGps || _weatherLocation != null) return;
    _hasRequestedInitialGps = true;
    _loadCurrentDeviceLocation();
  }

  DateTime _monday(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));

  String _formatWeek() {
    final end = _weekStart.add(const Duration(days: 6));
    if (_weekStart.month == end.month) {
      return '${_weekStart.day}-${end.day} ${_months[end.month - 1]} ${end.year}';
    }
    return '${_weekStart.day} ${_months[_weekStart.month - 1]} - '
        '${end.day} ${_months[end.month - 1]} ${end.year}';
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _loadWeek() async {
    final requestId = ++_weekRequestId;
    setState(() {
      _isLoadingWeek = true;
      _weekError = null;
      _weekSlots = {};
    });
    try {
      final results = await Future.wait<dynamic>([
        _plannerService.getWeek(_weekStart),
        _closetItemsFuture ??= _closetService.getItems(),
      ]);
      final response = results[0] as Map<String, dynamic>;
      final items = results[1] as List<ClothingItem>;
      final rawSlots = response['slots'];
      final slots = <String, Map<String, dynamic>>{};
      if (rawSlots is List) {
        for (final rawSlot in rawSlots.whereType<Map>()) {
          final slot = Map<String, dynamic>.from(rawSlot);
          final date = slot['date']?.toString();
          if (date != null) slots[date] = slot;
        }
      }
      if (!mounted || requestId != _weekRequestId) return;
      setState(() {
        _weekSlots = slots;
        _itemsById = {for (final item in items) item.id: item};
        _isLoadingWeek = false;
      });
    } catch (error) {
      if (!mounted || requestId != _weekRequestId) return;
      _closetItemsFuture = null;
      setState(() {
        _weekError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeek = false;
      });
    }
  }

  void _moveWeek(int offset) {
    final selectedWeekday =
        _selectedDate.difference(_weekStart).inDays.clamp(0, 6).toInt();
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * offset));
      _selectedDate = _weekStart.add(Duration(days: selectedWeekday));
    });
    _loadWeek();
  }

  String _selectedDateLabel() {
    final weekday = _weekdays[_selectedDate.weekday - 1];
    return '$weekday, ${_selectedDate.day} ${_months[_selectedDate.month - 1]}';
  }

  Future<void> _openOutfitPicker() async {
    final rawPlan = _weekSlots[_dateKey(_selectedDate)]?['plan'];
    final plan = rawPlan is Map ? Map<String, dynamic>.from(rawPlan) : null;
    final rawOutfit = plan?['outfit'];
    final outfit = rawOutfit is Map
        ? Map<String, dynamic>.from(rawOutfit)
        : null;
    final currentOutfitId = (outfit?['id'] as num?)?.toInt();

    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _OutfitPickerSheet(
        service: _plannerService,
        date: _selectedDate,
        dateLabel: _selectedDateLabel(),
        currentOutfitId: currentOutfitId,
        itemsById: _itemsById,
        weatherLocation: _weatherLocation,
        currentWeather: _currentWeather,
        onPickLocation: _pickWeatherLocation,
      ),
    );
    if (changed == true && mounted) _loadWeek();
  }

  Future<Map<String, dynamic>?> _pickWeatherLocation() async {
    final location = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.orangeLinen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WeatherLocationPicker(
        service: _plannerService,
        locationService: _locationService,
      ),
    );
    if (location == null || !mounted) return null;
    await _applyWeatherLocation(location);
    return location;
  }

  Future<void> _applyWeatherLocation(Map<String, dynamic> location) async {
    setState(() {
      _weatherLocation = location;
      _currentWeather = null;
    });
    await _loadCurrentWeather();
  }

  Future<void> _loadCurrentDeviceLocation() async {
    setState(() {
      _isLoadingWeather = true;
      _weatherError = null;
    });
    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      await _applyWeatherLocation({
        'name': 'Lokasi saat ini',
        'latitude': position.latitude,
        'longitude': position.longitude,
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });
    }
  }

  Future<void> _loadCurrentWeather() async {
    final location = _weatherLocation;
    if (location == null) return;
    setState(() {
      _isLoadingWeather = true;
      _weatherError = null;
    });
    try {
      final weather = await _plannerService.getCurrentWeather(
        latitude: (location['latitude'] as num).toDouble(),
        longitude: (location['longitude'] as num).toDouble(),
      );
      if (!mounted) return;
      setState(() {
        _currentWeather = weather;
        _weatherLocation = {...location, 'name': weather['location'] ?? location['name']};
        _isLoadingWeather = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);
    final selectedIndex = _selectedDate.difference(_weekStart).inDays;
    final safeSelectedIndex = selectedIndex.clamp(0, 6).toInt();

    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  color: AppColors.azureSanMarino,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                ),
                children: [
                  TextSpan(text: 'Plan your\n'),
                  TextSpan(
                    text: 'outfit!',
                    style: TextStyle(
                      color: AppColors.yellowPeachYellow,
                      backgroundColor: AppColors.azureSanMarino,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _WeatherPreview(
              location: _weatherLocation,
              weather: _currentWeather,
              isLoading: _isLoadingWeather,
              error: _weatherError,
              onChooseLocation: _pickWeatherLocation,
              onRefresh: _loadCurrentWeather,
              onUseGps: _loadCurrentDeviceLocation,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _WeekArrow(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => _moveWeek(-1),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _formatWeek(),
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                _WeekArrow(
                  icon: Icons.chevron_right_rounded,
                  onTap: () => _moveWeek(1),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(7, (index) {
                final date = _weekStart.add(Duration(days: index));
                final isToday = date == todayKey;
                final isSelected = index == safeSelectedIndex;
                final slot = _weekSlots[_dateKey(date)];
                final hasPlan = slot?['plan'] is Map;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: index == 6 ? 0 : 4),
                    child: _DayTile(
                      weekday: _weekdays[index],
                      day: '${date.day}',
                      isToday: isToday,
                      isSelected: isSelected,
                      hasPlan: hasPlan,
                      onTap: () => setState(() => _selectedDate = date),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Text(
              '${_weekdays[safeSelectedIndex]}, ${_selectedDate.day} '
              '${_months[_selectedDate.month - 1]}',
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (_isLoadingWeek)
              const _SelectedDaySlot.loading()
            else if (_weekError != null)
              _SelectedDaySlot.error(
                message: _weekError!,
                onRetry: _loadWeek,
              )
            else
              _SelectedDaySlot(
                slot: _weekSlots[_dateKey(_selectedDate)],
                itemsById: _itemsById,
                onTap: _openOutfitPicker,
              ),
          ],
        ),
      ),
    );
  }
}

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
  });

  final PlannerService service;
  final DateTime date;
  final String dateLabel;
  final int? currentOutfitId;
  final Map<int, ClothingItem> itemsById;
  final Map<String, dynamic>? weatherLocation;
  final Map<String, dynamic>? currentWeather;
  final Future<Map<String, dynamic>?> Function() onPickLocation;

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
      final isToday = widget.date.year == today.year &&
          widget.date.month == today.month &&
          widget.date.day == today.day;
      final current = widget.currentWeather;
      final sameCurrentLocation = current != null &&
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
          ids.addAll((entry.value as List).whereType<num>().map((id) => id.toInt()));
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
    final common = preferences.skip(1).fold<Set<String>>(
      preferences.first,
      (shared, weather) => shared.intersection(weather),
    );
    const order = [
      'Hot', 'Stormy', 'Cool', 'Moderate', 'Rainy', 'Drizzle', 'Thunderstorm'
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
    recommended.sort((a, b) =>
        (a['status'] == 'ready' ? 0 : 1).compareTo(b['status'] == 'ready' ? 0 : 1));
    return recommended.take(3).toList();
  }

  Widget _buildOutfitContent() {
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
            height: 204,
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
        _selectedId = (response['selected_id'] as num?)?.toInt() ??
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
    try {
      await widget.service.savePlan(widget.date, id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  Future<void> _removePlan() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.service.deletePlan(widget.date);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .86,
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
              Expanded(child: _buildOutfitContent()),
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
              color: selected ? AppColors.azureSanMarino : AppColors.orangePearlBrush,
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
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.azureSanMarino, size: 20),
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
                  style: TextStyle(
                    color: AppColors.redCherry,
                    fontSize: 11,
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

class _NoOutfits extends StatelessWidget {
  const _NoOutfits();

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.checkroom_outlined,
                  color: AppColors.azure57, size: 44),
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

class _WeatherLocationPicker extends StatefulWidget {
  const _WeatherLocationPicker({
    required this.service,
    required this.locationService,
  });

  final PlannerService service;
  final PlannerLocationService locationService;

  @override
  State<_WeatherLocationPicker> createState() =>
      _WeatherLocationPickerState();
}

class _WeatherLocationPickerState extends State<_WeatherLocationPicker> {
  final TextEditingController _queryController = TextEditingController();
  List<Map<String, dynamic>> _locations = [];
  bool _isSearching = false;
  String? _error;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _queryController.text.trim();
    if (query.length < 2) {
      setState(() {
        _locations = [];
        _error = 'Masukkan minimal 2 karakter untuk mencari kota.';
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _error = null;
      _locations = [];
    });
    try {
      final locations = await widget.service.searchLocations(query);
      if (!mounted) return;
      setState(() {
        _locations = locations;
        _isSearching = false;
        if (locations.isEmpty) _error = 'Lokasi tidak ditemukan.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSearching = false;
      });
    }
  }

  Future<void> _useGps() async {
    setState(() {
      _isSearching = true;
      _error = null;
    });
    try {
      final position = await widget.locationService.getCurrentPosition();
      if (!mounted) return;
      Navigator.of(context).pop({
        'name': 'Lokasi saat ini',
        'latitude': position.latitude,
        'longitude': position.longitude,
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSearching = false;
      });
    }
  }

  void _choose(Map<String, dynamic> location) {
    final latitude = (location['latitude'] as num?)?.toDouble();
    final longitude = (location['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) return;
    Navigator.of(context).pop({
      'name': location['name']?.toString() ?? 'Lokasi terpilih',
      'latitude': latitude,
      'longitude': longitude,
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .72,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih lokasi cuaca',
                  style: TextStyle(
                    color: AppColors.azureMartinique,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Cari kota untuk melihat cuaca lokal dan rekomendasi outfit.',
                  style: TextStyle(
                    color: AppColors.azureDolphin,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSearching ? null : _useGps,
                    icon: const Icon(Icons.my_location_rounded),
                    label: const Text('Gunakan lokasi perangkat'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.azureSanMarino,
                      side: const BorderSide(color: AppColors.azure57),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Text(
                    'atau cari kota',
                    style: TextStyle(
                      color: AppColors.azureDolphin,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _queryController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Depok',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      onPressed: _isSearching ? null : _search,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      tooltip: 'Cari lokasi',
                    ),
                    filled: true,
                    fillColor: AppColors.whiteSolid,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.orangePearlBrush,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.orangePearlBrush,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.azureDolphin,
                        fontSize: 13,
                      ),
                    ),
                  ),
                Expanded(
                  child: _isSearching
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.azureSanMarino,
                          ),
                        )
                      : ListView.separated(
                          itemCount: _locations.length,
                          separatorBuilder: (_, _) => const Divider(
                            color: AppColors.orangePearlBrush,
                            height: 1,
                          ),
                          itemBuilder: (context, index) {
                            final location = _locations[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.location_on_outlined,
                                color: AppColors.azureSanMarino,
                              ),
                              title: Text(
                                location['name']?.toString() ?? '',
                                style: const TextStyle(
                                  color: AppColors.azureMartinique,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () => _choose(location),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      );
}
