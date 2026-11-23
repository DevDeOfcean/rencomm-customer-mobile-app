import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../models/repair_request_model.dart';

class RepairRepository {
  final ApiClient _apiClient;

  RepairRepository(this._apiClient);

  /// Fetch repair requests for current tenant
  Future<List<RepairRequestModel>> getRepairs({String? status}) async {
    try {
      final response = await _apiClient.dio.get(
        ApiConstants.repairs,
        queryParameters: status != null && status != 'All' ? {'status': status} : null,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> list = response.data['repairs'] ?? [];
        return list
            .map((e) => RepairRequestModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        throw ServerFailure(response.data['message'] ?? 'Failed to fetch repair requests');
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response?.data['message'] : null;
      throw ServerFailure(msg ?? 'Network error fetching repairs');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }

  /// Create a new repair request
  Future<RepairRequestModel> createRepairRequest({
    required String department,
    required String category,
    String? priority,
    String? propertyId,
    String? roomId,
    String? description,
    List<String>? images,
  }) async {
    try {
      final payload = {
        'department': department,
        'category': category,
        if (priority != null) 'priority': priority,
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (roomId != null && roomId.isNotEmpty) 'roomId': roomId,
        if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
        if (images != null && images.isNotEmpty) 'images': images,
      };

      final response = await _apiClient.dio.post(
        ApiConstants.repairs,
        data: payload,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        return RepairRequestModel.fromJson(
          response.data['repairRequest'] as Map<String, dynamic>,
        );
      } else {
        throw ServerFailure(response.data['message'] ?? 'Failed to submit repair request');
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response?.data['message'] : null;
      throw ServerFailure(msg ?? 'Network error creating repair request');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }

  /// Cancel a pending repair request
  Future<void> cancelRepairRequest(String id) async {
    try {
      final response = await _apiClient.dio.put(
        '${ApiConstants.repairs}/$id/status',
        data: {'status': 'Cancelled'},
      );

      if (response.statusCode != 200 || response.data['success'] != true) {
        throw ServerFailure(response.data['message'] ?? 'Failed to cancel repair request');
      }
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response?.data['message'] : null;
      throw ServerFailure(msg ?? 'Network error cancelling repair request');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }
}
