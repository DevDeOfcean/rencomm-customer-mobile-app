import 'dart:io';
import 'package:fpdart/fpdart.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/user.dart';

abstract class AuthRepository {
  Future<Either<Failure, User>> login(String email, String password);
  Future<Either<Failure, User>> loginCustomer({
    required String identifier,
    required String password,
  });
  Future<Either<Failure, User>> registerCustomer({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String qatarId,
  });
  Future<Either<Failure, User>> uploadCustomerDocuments(
    Map<String, List<File>> documentFiles,
  );
  Future<Either<Failure, void>> deleteCustomerDocument({
    required String docType,
    required String url,
  });
  Future<Either<Failure, String>> requestOtp(String phone);
  Future<Either<Failure, User>> verifyOtp(String phone, String otp);
  Future<Either<Failure, void>> logout();
  Future<Either<Failure, User>> getCurrentUser();
  Future<bool> isAuthenticated();
}
