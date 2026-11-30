import 'package:geolocator/geolocator.dart';

class PlannerLocationService {
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi perangkat sedang nonaktif.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw Exception('Izin lokasi ditolak. Kamu tetap bisa mencari kota.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi dinonaktifkan. Aktifkan di pengaturan aplikasi atau cari kota.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }
}
