import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/models/property_model.dart';
import '../../core/models/paginated_response.dart';
import '../../core/network/api_client.dart';

class PropertyRepository {
  final ApiClient _apiClient;

  PropertyRepository(this._apiClient);

  Future<PaginatedResponse<PropertyModel>> getProperties({
    int page = 1,
    int limit = 10,
    String? search,
    String? type,
    String? createdById,
    bool? vacantOnly,
  }) async {
    try {
      final queryParams = {
        'page': page,
        'limit': limit,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (type != null && type.trim().isNotEmpty && type.toLowerCase() != 'all') 'type': type.trim(),
        if (createdById != null && createdById.isNotEmpty) 'createdById': createdById,
        if (vacantOnly == true) 'vacant': 'true',
      };

      final response = await _apiClient.dio.get(
        ApiConstants.properties,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return PaginatedResponse<PropertyModel>.fromJson(
          response.data,
          (json) => PropertyModel.fromJson(json),
          dataKey: 'properties',
        );
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to fetch properties');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  Future<PropertyModel> getPropertyById(String id) async {
    try {
      final response =
          await _apiClient.dio.get('${ApiConstants.properties}/$id');

      if (response.statusCode == 200 && response.data['success'] == true) {
        return PropertyModel.fromJson(response.data['property']);
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to fetch property');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  Future<PropertyModel> createProperty(
      Map<String, dynamic> propertyData) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.properties,
        data: propertyData,
      );

      if (response.statusCode == 201 && response.data['success'] == true) {
        return PropertyModel.fromJson(response.data['property']);
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to create property');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  Future<PropertyModel> updateProperty(
      String id, Map<String, dynamic> propertyData) async {
    try {
      final response = await _apiClient.dio.put(
        '${ApiConstants.properties}/$id',
        data: propertyData,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return PropertyModel.fromJson(response.data['property']);
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to update property');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  Future<void> deleteProperty(String id) async {
    try {
      final response =
          await _apiClient.dio.delete('${ApiConstants.properties}/$id');

      if (response.statusCode != 200 || response.data['success'] != true) {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to delete property');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
