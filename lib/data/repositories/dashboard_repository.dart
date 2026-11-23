import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../models/dashboard_models.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardData>> getDashboardData();
}

@LazySingleton(as: DashboardRepository)
class DashboardRepositoryImpl implements DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepositoryImpl(this._apiClient);

  @override
  Future<Either<Failure, DashboardData>> getDashboardData() async {
    try {
      final response = await _apiClient.dio.get(ApiConstants.tenantDashboard);
      if (response.statusCode == 200 && response.data['success'] == true) {
        return Right(DashboardData.fromJson(response.data['data']));
      } else {
        return Left(ServerFailure(response.data['message'] ?? 'Failed to load dashboard'));
      }
    } on DioException catch (e) {
      return Left(ServerFailure(e.response?.data?['message'] ?? 'Failed to load dashboard data'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
