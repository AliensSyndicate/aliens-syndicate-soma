import '../../core/utils/map_reader.dart';

/// Someone outside the circle who is told when an SOS is sent.
class EmergencyContact {
  const EmergencyContact({required this.id, required this.name, required this.phone});

  final String id;
  final String name;
  final String phone;

  Map<String, dynamic> toMap() => <String, dynamic>{'id': id, 'name': name, 'phone': phone};

  static EmergencyContact fromMap(Map<String, dynamic> map) =>
      EmergencyContact(id: map.str('id'), name: map.str('name'), phone: map.str('phone'));
}
