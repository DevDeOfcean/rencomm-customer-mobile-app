import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}

class AuthRequestOtp extends AuthEvent {
  final String phone;

  const AuthRequestOtp({required this.phone});

  @override
  List<Object?> get props => [phone];
}

class AuthVerifyOtp extends AuthEvent {
  final String phone;
  final String otp;

  const AuthVerifyOtp({
    required this.phone,
    required this.otp,
  });

  @override
  List<Object?> get props => [phone, otp];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthGetCurrentUser extends AuthEvent {
  const AuthGetCurrentUser();
}

class AuthContinueAsGuest extends AuthEvent {
  const AuthContinueAsGuest();
}

class AuthCustomerRegisterRequested extends AuthEvent {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String qatarId;

  const AuthCustomerRegisterRequested({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.qatarId,
  });

  @override
  List<Object?> get props => [name, email, password, phone, qatarId];
}

class AuthCustomerLoginRequested extends AuthEvent {
  final String identifier;
  final String password;

  const AuthCustomerLoginRequested({
    required this.identifier,
    required this.password,
  });

  @override
  List<Object?> get props => [identifier, password];
}

class AuthUploadCustomerDocumentsRequested extends AuthEvent {
  final Map<String, dynamic> documentFiles;

  const AuthUploadCustomerDocumentsRequested({required this.documentFiles});

  @override
  List<Object?> get props => [documentFiles];
}

