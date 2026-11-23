import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../models/enquiry_model.dart';

class EnquiryRepository {
  final ApiClient _apiClient;

  EnquiryRepository(this._apiClient);

  /// Fetch enquiries for current logged-in tenant
  Future<List<EnquiryModel>> getEnquiries() async {
    try {
      final response = await _apiClient.dio.get(ApiConstants.enquiries);

      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> list = response.data['enquiries'] ?? [];
        return list.map((e) => EnquiryModel.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw ServerFailure(response.data['message'] ?? 'Failed to fetch enquiries');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }

  /// Submit a new enquiry
  Future<EnquiryModel> createEnquiry({
    required String type,
    String? details,
    String? propertyId,
    String? name,
    String? phone,
  }) async {
    try {
      final payload = {
        'type': type,
        if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
        if (propertyId != null && propertyId.isNotEmpty) 'propertyId': propertyId,
        if (name != null && name.isNotEmpty) 'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      };

      final response = await _apiClient.dio.post(
        ApiConstants.enquiries,
        data: payload,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        return EnquiryModel.fromJson(response.data['enquiry'] as Map<String, dynamic>);
      } else {
        throw ServerFailure(response.data['message'] ?? 'Failed to submit enquiry');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }

  /// Delete / cancel an enquiry
  Future<void> deleteEnquiry(String id) async {
    try {
      final response = await _apiClient.dio.delete('${ApiConstants.enquiries}/$id');

      if (response.statusCode != 200 || response.data['success'] != true) {
        throw ServerFailure(response.data['message'] ?? 'Failed to delete enquiry');
      }
    } on DioException catch (e) {
      throw ServerFailure(e.response?.data['message'] ?? 'Network error');
    } catch (e) {
      if (e is Failure) rethrow;
      throw ServerFailure(e.toString());
    }
  }
}
