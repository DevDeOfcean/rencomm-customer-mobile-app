class RepairRequestModel {
  final String id;
  final String ticket;
  final String department;
  final String category;
  final String priority;
  final String status;
  final String? description;
  final String propertyId;
  final String? propertyName;
  final String? propertyAddress;
  final String? roomId;
  final String? roomNumber;
  final String? tenantId;
  final String? customerName;
  final String? staffId;
  final String? staffName;
  final String? staffPhone;
  final List<String> images;
  final List<String> completionImages;
  final String? completionNotes;
  final String? resolvedAt;
  final String createdAt;
  final String updatedAt;

  const RepairRequestModel({
    required this.id,
    required this.ticket,
    required this.department,
    required this.category,
    required this.priority,
    required this.status,
    this.description,
    required this.propertyId,
    this.propertyName,
    this.propertyAddress,
    this.roomId,
    this.roomNumber,
    this.tenantId,
    this.customerName,
    this.staffId,
    this.staffName,
    this.staffPhone,
    this.images = const [],
    this.completionImages = const [],
    this.completionNotes,
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RepairRequestModel.fromJson(Map<String, dynamic> json) {
    final prop = json['property'] is Map<String, dynamic>
        ? json['property'] as Map<String, dynamic>
        : null;
    final rm = json['room'] is Map<String, dynamic>
        ? json['room'] as Map<String, dynamic>
        : null;
    final st = json['staff'] is Map<String, dynamic>
        ? json['staff'] as Map<String, dynamic>
        : null;
    final tn = json['tenant'] is Map<String, dynamic>
        ? json['tenant'] as Map<String, dynamic>
        : null;
    final cu = json['customer'] is Map<String, dynamic>
        ? json['customer'] as Map<String, dynamic>
        : null;

    return RepairRequestModel(
      id: json['id']?.toString() ?? '',
      ticket: json['ticket']?.toString() ?? '',
      department: json['department']?.toString() ?? 'General',
      category: json['category']?.toString() ?? '',
      priority: json['priority']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Pending',
      description: json['description']?.toString(),
      propertyId: json['propertyId']?.toString() ?? '',
      propertyName: json['propertyName']?.toString() ?? prop?['name']?.toString(),
      propertyAddress: prop?['address']?.toString(),
      roomId: json['roomId']?.toString(),
      roomNumber: json['roomNumber']?.toString() ?? rm?['number']?.toString(),
      tenantId: json['tenantId']?.toString(),
      customerName: json['customerName']?.toString() ??
          tn?['name']?.toString() ??
          cu?['name']?.toString(),
      staffId: json['staffId']?.toString(),
      staffName: json['staffName']?.toString() ?? st?['name']?.toString(),
      staffPhone: st?['phone']?.toString(),
      images:
          (json['images'] as List? ?? []).map((e) => e.toString()).toList(),
      completionImages: (json['completionImages'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      completionNotes: json['completionNotes']?.toString(),
      resolvedAt: json['resolvedAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticket': ticket,
      'department': department,
      'category': category,
      'priority': priority,
      'status': status,
      'description': description,
      'propertyId': propertyId,
      'roomId': roomId,
      'staffId': staffId,
      'images': images,
      'completionImages': completionImages,
      'completionNotes': completionNotes,
      'resolvedAt': resolvedAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  bool get isExtraService {
    final dept = department.toLowerCase();
    final cat = category.toLowerCase();
    const extraKeywords = [
      'clean',
      'laundry',
      'pest',
      'waste',
      'trash',
      'garbage',
      'housekeeping',
      'janitor',
      'ironing',
      'washing',
      'cooking gas',
      'cylinder',
      'water deliver',
      'bottled water',
      'car wash',
      'extra',
      'extras',
      'hospitality',
      'amenity service',
      'other service',
    ];
    for (final kw in extraKeywords) {
      if (dept.contains(kw) || cat.contains(kw)) return true;
    }
    return false;
  }

  String get serviceTypeLabel => isExtraService ? 'Extra Service' : 'Repair';
}
