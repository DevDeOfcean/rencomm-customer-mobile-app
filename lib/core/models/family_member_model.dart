import 'package:equatable/equatable.dart';

class FamilyMemberModel extends Equatable {
  final String id;
  final String tenantId;
  final String name;
  final String relation;
  final String? phone;
  final String? documentUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FamilyMemberModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.relation,
    this.phone,
    this.documentUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) {
    return FamilyMemberModel(
      id: json['id'] ?? '',
      tenantId: json['tenantId'] ?? '',
      name: json['name'] ?? '',
      relation: json['relation'] ?? '',
      phone: json['phone'],
      documentUrl: json['documentUrl'],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenantId': tenantId,
      'name': name,
      'relation': relation,
      'phone': phone,
      'documentUrl': documentUrl,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        tenantId,
        name,
        relation,
        phone,
        documentUrl,
        createdAt,
        updatedAt,
      ];
}
