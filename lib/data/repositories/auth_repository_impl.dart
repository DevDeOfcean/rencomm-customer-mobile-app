import 'dart:io';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/models/user_model.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/storage_helper.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;

  AuthRepositoryImpl(this._apiClient);

  @override
  Future<Either<Failure, User>> login(String email, String password) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['accessToken'];
        final refreshToken = response.data['refreshToken'];
        final userModel = UserModel.fromJson(response.data['user']);
        final user = _mapModelToEntity(userModel);

        // Save token and user
        await StorageHelper.saveToken(token);
        if (refreshToken != null) {
          await StorageHelper.saveRefreshToken(refreshToken);
        }
        await StorageHelper.saveUser(userModel);

        return Right(user);
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Login failed'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'Login failed',
        ));
      } else {
        return const Left(
            NetworkFailure('Network error. Please check your connection.'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> requestOtp(String phone) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.tenantLogin,
        data: {
          'phone': phone,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return Right(response.data['message'] ?? 'OTP sent');
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Failed to send OTP'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'Failed to send OTP',
        ));
      } else {
        return const Left(
            NetworkFailure('Network error. Please check your connection.'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> verifyOtp(String phone, String otp) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.tenantVerifyOtp,
        data: {
          'phone': phone,
          'otp': otp,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['accessToken'];
        final userModel = UserModel.fromJson(response.data['user']);
        final user = _mapModelToEntity(userModel);

        // Save token and user
        await StorageHelper.saveToken(token);
        await StorageHelper.saveUser(userModel);

        return Right(user);
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'OTP verification failed'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'OTP verification failed',
        ));
      } else {
        return const Left(
            NetworkFailure('Network error. Please check your connection.'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> getCurrentUser() async {
    try {
      final response = await _apiClient.dio.get(ApiConstants.getMe);

      if (response.statusCode == 200 && response.data['success'] == true) {
        final userModel = UserModel.fromJson(response.data['user']);
        await StorageHelper.saveUser(userModel);
        return Right(_mapModelToEntity(userModel));
      } else {
        return const Left(ServerFailure('Failed to get user data'));
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await StorageHelper.clearAll();
        return const Left(
            AuthenticationFailure('Session expired. Please login again.'));
      }
      return Left(
          ServerFailure(e.response?.data['message'] ?? 'Failed to get user'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> registerCustomer({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String qatarId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.customerRegister,
        data: {
          'name': name,
          'email': email,
          'password': password,
          'phone': phone,
          'qatarId': qatarId,
        },
      );

      if (response.statusCode == 201 && response.data['success'] == true) {
        final userModel = UserModel.fromJson(response.data['user']);
        final user = _mapModelToEntity(userModel);

        // Do not auto-login or store tokens upon registration so the customer
        // is prompted to sign in with their credentials on the Login screen.
        return Right(user);
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Registration failed'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'Registration failed',
        ));
      } else {
        return const Left(
            NetworkFailure('Network error. Please check your connection.'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> loginCustomer({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.customerLogin,
        data: {
          'identifier': identifier,
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['accessToken'];
        final refreshToken = response.data['refreshToken'];
        final userModel = UserModel.fromJson(response.data['user']);
        final user = _mapModelToEntity(userModel);

        await StorageHelper.saveToken(token);
        if (refreshToken != null) {
          await StorageHelper.saveRefreshToken(refreshToken);
        }
        await StorageHelper.saveUser(userModel);

        return Right(user);
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Customer login failed'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'Customer login failed',
        ));
      } else {
        return const Left(
            NetworkFailure('Network error. Please check your connection.'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> uploadCustomerDocuments(
    Map<String, List<File>> documentFiles,
  ) async {
    try {
      final formData = FormData();

      for (var entry in documentFiles.entries) {
        for (var file in entry.value) {
          formData.files.add(MapEntry(
            entry.key,
            await MultipartFile.fromFile(
              file.path,
              filename: file.path.split(Platform.pathSeparator).last,
            ),
          ));
        }
      }

      final response = await _apiClient.dio.post(
        ApiConstants.customerDocuments,
        data: formData,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final userModel = UserModel.fromJson(response.data['user']);
        await StorageHelper.saveUser(userModel);
        return Right(_mapModelToEntity(userModel));
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Upload failed'));
      }
    } on DioException catch (e) {
      if (e.response != null) {
        return Left(ServerFailure(
          e.response?.data['message'] ?? 'Upload failed',
        ));
      } else {
        return const Left(NetworkFailure('Network error'));
      }
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCustomerDocument({
    required String docType,
    required String url,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        ApiConstants.customerDocuments,
        data: {
          'docType': docType,
          'url': url,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        // Refresh local user
        await getCurrentUser();
        return const Right(null);
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Delete failed'));
      }
    } on DioException catch (e) {
      return Left(ServerFailure(e.response?.data['message'] ?? 'Delete failed'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _apiClient.dio.post(ApiConstants.logout);
      return const Right(null);
    } catch (e) {
      // Even if API call fails, clear local storage
      return const Right(null);
    } finally {
      await StorageHelper.clearAll();
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = await StorageHelper.getToken();
    return token != null && token.isNotEmpty;
  }

  User _mapModelToEntity(UserModel model) {
    return User(
      id: model.id,
      name: model.name,
      email: model.email,
      role: model.role,
      permissions: model.permissions,
      employeeId: model.employeeId,
      department: model.department,
      isActive: model.isActive,
      phone: model.phone,
      qatarId: model.qatarId,
      passportFrontDoc: model.passportFrontDoc,
      passportBackDoc: model.passportBackDoc,
      qatarIdDoc: model.qatarIdDoc,
      otherDocs: model.otherDocs,
    );
  }
}
