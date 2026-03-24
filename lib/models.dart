// lib/models.dart
class TableModel {
  final int id;
  final String number;
  final List<GuestGroup> guestGroups;

  TableModel({required this.id, required this.number, required this.guestGroups});

  factory TableModel.fromJson(Map<String, dynamic> json) {
    var list = json['guest_groups'] as List? ?? [];
    List<GuestGroup> groups = list.map((i) => GuestGroup.fromJson(i)).toList();
    
    return TableModel(
      id: json['id'],
      number: json['number'],
      guestGroups: groups,
    );
  }

  bool get isOccupied => guestGroups.isNotEmpty;
}

class GuestGroup {
  final int id;
  final int guestCount;
  final String? staffId;

  GuestGroup({required this.id, required this.guestCount, this.staffId});

  factory GuestGroup.fromJson(Map<String, dynamic> json) {
    return GuestGroup(
      id: json['id'],
      guestCount: json['guest_count'],
      staffId: json['staff_id'],
    );
  }
}