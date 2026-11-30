import 'package:get/get.dart';

import 'cafe_model.dart';
import 'location_service.dart';
import 'nearby_places_service.dart';

class CafeResult {
  const CafeResult({
    required this.latitude,
    required this.longitude,
    required this.cafes,
  });

  final double latitude;
  final double longitude;
  final List<Cafe> cafes;
}

/// Controller GetX untuk fitur LBS: mengambil koordinat GPS dan daftar tempat sekitar dari OpenStreetMap.
class CafeController extends GetxController {
  CafeController({
    LocationService? locationService,
    NearbyPlacesService? placesService,
  }) : _location = locationService ?? Get.find<LocationService>(),
       _places = placesService ?? Get.find<NearbyPlacesService>();

  final LocationService _location;
  final NearbyPlacesService _places;

  final result = Rxn<CafeResult>();
  final isLoading = false.obs;
  final error = Rxn<Object>();
  final selectedIndex = RxnInt();

  Future<void> fetch() async {
    selectedIndex.value = null;
    isLoading.value = true;
    error.value = null;
    try {
      final pos = await _location.currentPosition();
      final cafes = await _places.search(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      result.value = CafeResult(
        latitude: pos.latitude,
        longitude: pos.longitude,
        cafes: cafes,
      );
    } catch (e) {
      error.value = e;
    } finally {
      isLoading.value = false;
    }
  }

  void select(int index) => selectedIndex.value = index;

  void clearSelection() => selectedIndex.value = null;

  Future<void> openSettings(LocationAction action) =>
      _location.openSettings(action);
}
