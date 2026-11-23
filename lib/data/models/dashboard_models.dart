import '../../core/constants/api_constants.dart';

class DashboardData {
  final DashboardStats stats;
  final List<PropertyModel> featuredProperties;
  final List<PropertyModel> nearbyProperties;

  DashboardData({
    required this.stats,
    required this.featuredProperties,
    required this.nearbyProperties,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      stats: DashboardStats.fromJson(json['stats'] ?? {}),
      featuredProperties: (json['featuredProperties'] as List? ?? [])
          .map((item) => PropertyModel.fromJson(item))
          .toList(),
      nearbyProperties: (json['nearbyProperties'] as List? ?? [])
          .map((item) => PropertyModel.fromJson(item))
          .toList(),
    );
  }
}

class DashboardStats {
  final int activeLeases;
  final int pendingRepairs;
  final int documentsCount;

  DashboardStats({
    required this.activeLeases,
    required this.pendingRepairs,
    required this.documentsCount,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      activeLeases: json['activeLeases'] ?? 0,
      pendingRepairs: json['pendingRepairs'] ?? 0,
      documentsCount: json['documentsCount'] ?? 0,
    );
  }
}

class PropertyModel {
  final String id;
  final String name;
  final String type;
  final String? address;
  final List<String> images;
  final List<String> amenities;
  final String? managerName;
  final String? managerPhone;
  final String? managerEmail;
  final bool isAvailable;
  final List<RoomInfo> rooms;
  final double? minRent;
  final double? maxRent;
  final String? displayPrice;

  PropertyModel({
    required this.id,
    required this.name,
    required this.type,
    this.address,
    required this.images,
    this.amenities = const [],
    this.managerName,
    this.managerPhone,
    this.managerEmail,
    this.isAvailable = true,
    this.rooms = const [],
    this.minRent,
    this.maxRent,
    this.displayPrice,
  });

  String get priceLabel {
    if (displayPrice != null && displayPrice!.isNotEmpty) {
      return displayPrice!;
    }
    final validRents = rooms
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
    return 'AED 2,500';
  }

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      address: json['address'],
      images: (json['images'] as List? ?? []).map((e) {
        final url = e.toString();
        if (url.startsWith('http')) return url;
        if (url.startsWith('/')) return '${ApiConstants.serverUrl}$url';
        return '${ApiConstants.serverUrl}/$url';
      }).toList(),
      amenities: (json['amenities'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      managerName: json['managerName'],
      managerPhone: json['managerPhone'],
      managerEmail: json['managerEmail'],
      isAvailable: json['isAvailable'] ?? true,
      rooms: (json['rooms'] as List? ?? [])
          .map((r) => RoomInfo.fromJson(r))
          .toList(),
      minRent: json['minRent'] != null
          ? (json['minRent'] as num).toDouble()
          : null,
      maxRent: json['maxRent'] != null
          ? (json['maxRent'] as num).toDouble()
          : null,
      displayPrice: json['displayPrice'],
    );
  }
}

class RoomInfo {
  final String id;
  final String number;
  final String? type;
  final String? status;
  final double? defaultRent;
  final double? defaultDeposit;

  RoomInfo({
    required this.id,
    required this.number,
    this.type,
    this.status,
    this.defaultRent,
    this.defaultDeposit,
  });

  factory RoomInfo.fromJson(Map<String, dynamic> json) {
    return RoomInfo(
      id: json['id'] ?? '',
      number: json['number']?.toString() ?? '',
      type: json['type'],
      status: json['status'],
      defaultRent: json['defaultRent'] != null
          ? (json['defaultRent'] as num).toDouble()
          : null,
      defaultDeposit: json['defaultDeposit'] != null
          ? (json['defaultDeposit'] as num).toDouble()
          : null,
    );
  }
}
