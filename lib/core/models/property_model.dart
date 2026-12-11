import 'package:equatable/equatable.dart';
import '../../data/models/dashboard_models.dart' as dm;
import '../constants/api_constants.dart';

class PropertyModel extends Equatable {
  final String id;
  final String name;
  final String type;
  final String? address;
  final String? city;
  final String? state;
  final String? country;
  final String createdAt;
  final String updatedAt;
  final String? createdByName;
  final String? createdById;
  final List<String> images;
  final List<String> amenities;
  final String? managerName;
  final String? managerPhone;
  final String? managerEmail;
  final List<FloorModel> floors;
  final List<RoomModel> rooms;

  const PropertyModel({
    required this.id,
    required this.name,
    required this.type,
    this.address,
    this.city,
    this.state,
    this.country,
    required this.createdAt,
    required this.updatedAt,
    this.createdByName,
    this.createdById,
    this.images = const [],
    this.amenities = const [],
    this.managerName,
    this.managerPhone,
    this.managerEmail,
    this.floors = const [],
    this.rooms = const [],
  });

  bool get isAvailable {
    if (rooms.isEmpty) return true;
    return rooms.any((r) =>
        r.status.toLowerCase() == 'available' || r.activeTenantsCount == 0);
  }

  int get roomCount {
    final roomIds = <String>{};
    var count = 0;
    for (final room in [
      ...rooms,
      for (final floor in floors) ...floor.rooms,
    ]) {
      if (room.id.isEmpty || roomIds.add(room.id)) count++;
    }
    return count;
  }

  String get locationLabel {
    final fullAddress = address?.trim();
    if (fullAddress != null && fullAddress.isNotEmpty) return fullAddress;

    final locality = [city, state, country]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toSet()
        .join(', ');
    return locality.isNotEmpty
        ? locality
        : 'Location details available on enquiry';
  }

  String get displayPrice {
    final allRooms = <RoomModel>[...rooms];
    for (final f in floors) {
      for (final r in f.rooms) {
        if (!allRooms.any((x) => x.id == r.id)) {
          allRooms.add(r);
        }
      }
    }
    final validRents = allRooms
        .map((r) => r.defaultRent)
        .where((r) => r != null && r > 0)
        .map((r) => r!)
        .toList();
    if (validRents.isNotEmpty) {
      final min = validRents.reduce((a, b) => a < b ? a : b);
      final max = validRents.reduce((a, b) => a > b ? a : b);
      if (min == max) {
        return 'AED ${min.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
      }
      return 'AED ${min.toInt()} - ${max.toInt()}';
    }
    final upperType = type.toUpperCase();
    if (upperType == 'VILLA') return 'AED 12,000';
    if (upperType == 'STUDIO') return 'AED 1,800';
    if (upperType == 'OFFICE') return 'AED 4,500';
    return 'AED 2,500';
  }

  dm.PropertyModel toDashboardProperty() {
    return dm.PropertyModel(
      id: id,
      name: name,
      type: type,
      address: address,
      city: city,
      state: state,
      country: country,
      images: images,
      amenities: amenities,
      managerName: managerName ?? createdByName,
      managerPhone: managerPhone,
      managerEmail: managerEmail,
      isAvailable: isAvailable,
      displayPrice: displayPrice,
      floorCount: floors.length,
      roomCount: roomCount,
      rooms: rooms
          .map((r) => dm.RoomInfo(
                id: r.id,
                number: r.number,
                type: r.type,
                status: r.status,
                defaultRent: r.defaultRent,
                defaultDeposit: r.defaultDeposit,
              ))
          .toList(),
    );
  }

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      address: json['address'],
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      country: json['country']?.toString(),
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
      createdByName: json['createdBy']?['name'],
      createdById: json['createdById'],
      images: (json['images'] as List<dynamic>?)?.map((e) {
            final url = e.toString();
            if (url.startsWith('http')) return url;
            if (url.startsWith('/')) return '${ApiConstants.serverUrl}$url';
            return '${ApiConstants.serverUrl}/$url';
          }).toList() ??
          [],
      amenities: (json['amenities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      managerName: json['managerName'],
      managerPhone: json['managerPhone'],
      managerEmail: json['managerEmail'],
      floors: (json['floors'] as List<dynamic>?)
              ?.map((e) => FloorModel.fromJson(e))
              .toList() ??
          [],
      rooms: (json['rooms'] as List<dynamic>?)
              ?.map((e) => RoomModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'images': images,
      'amenities': amenities,
      'managerName': managerName,
      'managerPhone': managerPhone,
      'managerEmail': managerEmail,
      'floors': floors.map((e) => e.toJson()).toList(),
      'rooms': rooms.map((e) => e.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        address,
        city,
        state,
        country,
        createdAt,
        updatedAt,
        createdByName,
        createdById,
        images,
        amenities,
        managerName,
        managerPhone,
        managerEmail,
        floors,
        rooms,
      ];
}

class FloorModel extends Equatable {
  final String id;
  final String number;
  final String propertyId;
  final List<RoomModel> rooms;

  const FloorModel({
    required this.id,
    required this.number,
    required this.propertyId,
    this.rooms = const [],
  });

  factory FloorModel.fromJson(Map<String, dynamic> json) {
    return FloorModel(
      id: json['id'] ?? '',
      number: json['number'] ?? '',
      propertyId: json['propertyId'] ?? '',
      rooms: (json['rooms'] as List<dynamic>?)
              ?.map((e) => RoomModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'propertyId': propertyId,
      'rooms': rooms.map((e) => e.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props => [id, number, propertyId, rooms];
}

class RoomModel extends Equatable {
  final String id;
  final String number;
  final String type;
  final String? floorId;
  final String? floorName; // Added
  final String propertyId;
  final String status; // Added
  final double? defaultRent;
  final double? defaultDeposit;
  final int activeTenantsCount;

  const RoomModel({
    required this.id,
    required this.number,
    required this.type,
    this.floorId,
    this.floorName,
    required this.propertyId,
    this.status = 'available',
    this.defaultRent,
    this.defaultDeposit,
    this.activeTenantsCount = 0,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'] ?? '',
      number: json['number'] ?? '',
      type: json['type'] ?? '',
      floorId: json['floorId'],
      floorName: json['floorName'],
      propertyId: json['propertyId'] ?? '',
      status: json['status'] ?? 'available',
      defaultRent: json['defaultRent'] != null
          ? (json['defaultRent'] as num).toDouble()
          : (json['rent'] != null ? (json['rent'] as num).toDouble() : null),
      defaultDeposit: json['defaultDeposit'] != null
          ? (json['defaultDeposit'] as num).toDouble()
          : (json['deposit'] != null
              ? (json['deposit'] as num).toDouble()
              : null),
      activeTenantsCount:
          json['tenants'] != null ? (json['tenants'] as List).length : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'type': type,
      'floorId': floorId,
      'floorName': floorName,
      'propertyId': propertyId,
      'status': status,
      'defaultRent': defaultRent,
      'defaultDeposit': defaultDeposit,
      'activeTenantsCount': activeTenantsCount,
    };
  }

  @override
  List<Object?> get props => [
        id,
        number,
        type,
        floorId,
        floorName,
        propertyId,
        status,
        defaultRent,
        defaultDeposit,
        activeTenantsCount,
      ];
}
