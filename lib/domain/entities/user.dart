import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String name;
  final String email;
  final String role;
  final List<String> permissions;
  final String? employeeId;
  final String? department;
  final bool isActive;
  final String phone;
  final String? qatarId;
  final List<String> passportFrontDoc;
  final List<String> passportBackDoc;
  final List<String> qatarIdDoc;
  final List<String> otherDocs;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.permissions,
    this.employeeId,
    this.department,
    this.isActive = true,
    this.phone = '',
    this.qatarId,
    this.passportFrontDoc = const [],
    this.passportBackDoc = const [],
    this.qatarIdDoc = const [],
    this.otherDocs = const [],
  });

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        role,
        permissions,
        employeeId,
        department,
        isActive,
        phone,
        qatarId,
        passportFrontDoc,
        passportBackDoc,
        qatarIdDoc,
        otherDocs,
      ];
}
