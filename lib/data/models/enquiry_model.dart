class EnquiryModel {
  final String id;
  final String date;
  final String name;
  final String phone;
  final String type;
  final String? details;
  final String status;
  final String? propertyId;
  final String? tenantId;
  final String? propertyName;
  final String? propertyAddress;
  final List<String> propertyImages;
  final String? createdAt;
  final String? updatedAt;

  const EnquiryModel({
    required this.id,
    required this.date,
    required this.name,
    required this.phone,
    required this.type,
    this.details,
    required this.status,
    this.propertyId,
    this.tenantId,
    this.propertyName,
    this.propertyAddress,
    this.propertyImages = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory EnquiryModel.fromJson(Map<String, dynamic> json) {
    final prop = json['property'] is Map<String, dynamic>
        ? json['property'] as Map<String, dynamic>
        : null;

    return EnquiryModel(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      type: json['type']?.toString() ?? 'General Enquiry',
      details: json['details']?.toString(),
      status: json['status']?.toString() ?? 'Pending',
      propertyId: json['propertyId']?.toString(),
      tenantId: json['tenantId']?.toString(),
      propertyName: prop?['name']?.toString(),
      propertyAddress: prop?['address']?.toString(),
      propertyImages: (prop?['images'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'name': name,
      'phone': phone,
      'type': type,
      'details': details,
      'status': status,
      'propertyId': propertyId,
      'tenantId': tenantId,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }
}
