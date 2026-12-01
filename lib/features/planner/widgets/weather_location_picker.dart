part of 'package:restyle_mobile/features/planner/screens/planner_screen.dart';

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

