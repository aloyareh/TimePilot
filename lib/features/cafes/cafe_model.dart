/// Model tempat kerja sekitar (kafe / coworking space) dari OpenStreetMap.
class Cafe {
  const Cafe({
    required this.name,
    required this.type,
    required this.area,
    required this.note,
    this.latitude,
    this.longitude,
  });

  final String name;
  final String type;
  final String area;
  final String note;
  final double? latitude;
  final double? longitude;
}
