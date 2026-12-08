import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../closet/models/clothing_item.dart';
import '../../closet/services/closet_service.dart';
import '../services/planner_location_service.dart';
import '../services/planner_service.dart';

part 'package:restyle_mobile/features/planner/widgets/planner_screen_widgets.dart';
part 'package:restyle_mobile/features/planner/widgets/outfit_picker_sheet.dart';
part 'package:restyle_mobile/features/planner/widgets/weather_location_picker.dart';

enum _PlannerPlanChange { created, updated, removed }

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
  bool _hasLoadedInitialData = false;
  bool _isLoadingWeek = true;
  String? _weekError;
  int _weekRequestId = 0;
  List<int> _laundryWeekdays = [6];
  int _laundryTimeDays = 2;
  bool _isLoadingLaundry = true;
  bool _isSavingLaundry = false;
  bool _laundrySavePending = false;
  int _laundryEditVersion = 0;
  String? _laundryLoadError;
  Timer? _laundrySaveTimer;
  AppToastHandle? _plannerToast;

  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  void initState() {
    super.initState();
    _weekStart = _monday(DateTime.now());
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    if (widget.isActive) _activatePlanner();
  }

  @override
  void dispose() {
    _laundrySaveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLaundrySettings() async {
    setState(() {
      _isLoadingLaundry = true;
      _laundryLoadError = null;
    });
    try {
      final settings = await _plannerService.getSettings();
      final rawDays = settings['laundry_weekdays'];
      final days = rawDays is List
          ? (rawDays
                .whereType<num>()
                .map((day) => day.toInt())
                .where((day) => day >= 0 && day <= 6)
                .toSet()
                .toList()
              ..sort())
          : <int>[];
      final rawDuration = settings['laundry_time_days'];
      if (!mounted) return;
      setState(() {
        _laundryWeekdays = days.isEmpty ? [6] : days;
        _laundryTimeDays = (rawDuration is num ? rawDuration.toInt() : 2)
            .clamp(1, 31)
            .toInt();
        _isLoadingLaundry = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _laundryLoadError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingLaundry = false;
      });
    }
  }

  void _toggleLaundryWeekday(int weekday) {
    if (_isLoadingLaundry || _laundryLoadError != null) return;
    final selected = _laundryWeekdays.contains(weekday);
    if (selected && _laundryWeekdays.length == 1) return;
    setState(() {
      _laundryWeekdays = selected
          ? (_laundryWeekdays.where((day) => day != weekday).toList()..sort())
          : (<int>[..._laundryWeekdays, weekday]..sort());
      _laundryEditVersion++;
    });
    _scheduleLaundrySave();
  }

  void _changeLaundryDuration(int amount) {
    if (_isLoadingLaundry || _laundryLoadError != null) return;
    final next = (_laundryTimeDays + amount).clamp(1, 31).toInt();
    if (next == _laundryTimeDays) return;
    setState(() {
      _laundryTimeDays = next;
      _laundryEditVersion++;
    });
    _scheduleLaundrySave();
  }

  void _scheduleLaundrySave() {
    _laundrySaveTimer?.cancel();
    _laundrySaveTimer = Timer(
      const Duration(milliseconds: 450),
      _saveLaundrySettings,
    );
  }

  Future<void> _saveLaundrySettings() async {
    if (_isSavingLaundry) {
      _laundrySavePending = true;
      return;
    }
    final version = _laundryEditVersion;
    final days = List<int>.from(_laundryWeekdays);
    final duration = _laundryTimeDays;
    setState(() {
      _isSavingLaundry = true;
    });
    _showPlannerToast(
      'Menyimpan jadwal laundry...',
      type: AppToastType.loading,
    );
    try {
      final saved = await _plannerService.updateSettings(
        laundryWeekdays: days,
        laundryTimeDays: duration,
      );
      if (!mounted) return;
      if (version == _laundryEditVersion) {
        final savedDays = saved['laundry_weekdays'];
        final savedDuration = saved['laundry_time_days'];
        setState(() {
          if (savedDays is List) {
            _laundryWeekdays =
                savedDays.whereType<num>().map((day) => day.toInt()).toList()
                  ..sort();
          }
          if (savedDuration is num) _laundryTimeDays = savedDuration.toInt();
        });
      }
      await _loadWeek();
      if (mounted && version == _laundryEditVersion) {
        _showPlannerToast('Jadwal laundry tersimpan.');
      }
    } catch (error) {
      if (!mounted) return;
      _showPlannerToast(
        error.toString().replaceFirst('Exception: ', ''),
        type: AppToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingLaundry = false);
        if (_laundrySavePending || version != _laundryEditVersion) {
          _laundrySavePending = false;
          _saveLaundrySettings();
        }
      }
    }
  }

  void _showPlannerToast(
    String message, {
    AppToastType type = AppToastType.success,
  }) {
    if (!mounted) return;
    if (_plannerToast == null || !_plannerToast!.isActive) {
      _plannerToast = AppToast.show(context, message, type: type);
    } else {
      _plannerToast!.update(message, type: type);
    }
  }

  @override
  void didUpdateWidget(covariant PlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _activatePlanner();
  }

  void _activatePlanner() {
    if (!_hasLoadedInitialData) {
      _hasLoadedInitialData = true;
      _loadWeek();
      _loadLaundrySettings();
    }
    _requestInitialGps();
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
    final selectedWeekday = _selectedDate
        .difference(_weekStart)
        .inDays
        .clamp(0, 6)
        .toInt();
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

    final change = await showModalBottomSheet<_PlannerPlanChange>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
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
        onActionStart: () => _showPlannerToast(
          'Menyimpan outfit planner...',
          type: AppToastType.loading,
        ),
        onActionError: (message) =>
            _showPlannerToast(message, type: AppToastType.error),
      ),
    );
    if (change != null && mounted) {
      await _loadWeek();
      final message = switch (change) {
        _PlannerPlanChange.created => 'Outfit berhasil ditambahkan ke planner.',
        _PlannerPlanChange.updated => 'Outfit planner berhasil diperbarui.',
        _PlannerPlanChange.removed => 'Outfit berhasil dihapus dari planner.',
      };
      _showPlannerToast(message);
    }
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

  Future<void> _applyWeatherLocation(
    Map<String, dynamic> location, {
    bool showToast = true,
  }) async {
    if (showToast) {
      _showPlannerToast(
        'Memperbarui lokasi dan cuaca...',
        type: AppToastType.loading,
      );
    }
    setState(() {
      _weatherLocation = location;
      _currentWeather = null;
    });
    await _loadCurrentWeather(showToast: showToast);
  }

  Future<void> _loadCurrentDeviceLocation({bool showToast = false}) async {
    if (showToast) {
      _showPlannerToast(
        'Mengambil lokasi perangkat...',
        type: AppToastType.loading,
      );
    }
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
      }, showToast: showToast);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });
      if (showToast) {
        _showPlannerToast(
          error.toString().replaceFirst('Exception: ', ''),
          type: AppToastType.error,
        );
      }
    }
  }

  Future<void> _loadCurrentWeather({bool showToast = false}) async {
    final location = _weatherLocation;
    if (location == null) return;
    if (showToast) {
      _showPlannerToast(
        'Memuat informasi cuaca...',
        type: AppToastType.loading,
      );
    }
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
        _weatherLocation = {
          ...location,
          'name': weather['location'] ?? location['name'],
        };
        _isLoadingWeather = false;
      });
      if (showToast) _showPlannerToast('Cuaca berhasil diperbarui.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _weatherError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingWeather = false;
      });
      if (showToast) {
        _showPlannerToast(
          error.toString().replaceFirst('Exception: ', ''),
          type: AppToastType.error,
        );
      }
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
              onRefresh: () => _loadCurrentWeather(showToast: true),
              onUseGps: () => _loadCurrentDeviceLocation(showToast: true),
            ),
            const SizedBox(height: 16),
            _LaundryScheduleCard(
              weekdays: _laundryWeekdays,
              durationDays: _laundryTimeDays,
              isLoading: _isLoadingLaundry,
              loadError: _laundryLoadError,
              onToggleWeekday: _toggleLaundryWeekday,
              onDurationChange: _changeLaundryDuration,
              onRetry: _loadLaundrySettings,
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
              _SelectedDaySlot.error(message: _weekError!, onRetry: _loadWeek)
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
