import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../models/repair_request_model.dart';

class RepairRepository {
  final ApiClient _apiClient;

  RepairRepository(this._apiClient);

  MediaType _mediaTypeForPath(String path) {
    final extension = path.split('.').last.toLowerCase();
    if (extension == 'svg') return MediaType('image', 'svg+xml');
    if (const {
      '3gp',
      'avi',
      'm4v',
      'mkv',
      'mov',
      'mp4',
      'mpeg',
      'mpg',
      'webm',
    }.contains(extension)) {
      final subtype = switch (extension) {
        '3gp' => '3gpp',
        'm4v' => 'x-m4v',
        'mkv' => 'x-matroska',
        'mov' => 'quicktime',
        _ => extension,
      };
      return MediaType('video', subtype);
    }
    return MediaType(
      'image',
      ['jpg', 'jpeg'].contains(extension) ? 'jpeg' : extension,
    );
  }

  /// Fetch repair requests for current tenant
  Future<List<RepairRequestModel>> getRepairs({
    String? status,
    String? tenantId,
  }) async {
    try {
      final queryParameters = {
        if (status != null && status != 'All') 'status': status,
        if (tenantId != null && tenantId.isNotEmpty) 'tenantId': tenantId,
      };
      final response = await _apiClient.dio.get(
        ApiConstants.repairs,
        queryParameters: queryParameters.isEmpty ? null : queryParameters,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final List<dynamic> list = response.data['repairs'] ?? [];
        return list
            .map((e) => RepairRequestModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to fetch repair requests');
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
    List<Object>? images,
  }) async {
    try {
      final payload = <String, dynamic>{
        'department': department,
        'category': category,
        if (priority != null) 'priority': priority,
        if (propertyId != null && propertyId.isNotEmpty)
          'propertyId': propertyId,
        if (roomId != null && roomId.isNotEmpty) 'roomId': roomId,
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      };
      dynamic requestData = payload;
      if (images != null && images.isNotEmpty) {
        final files = images.whereType<File>().toList();
        final existingImages = images.whereType<String>().toList();
        if (files.length + existingImages.length != images.length) {
          throw ArgumentError('Repair media must be files or image URLs.');
        }
        if (files.isEmpty) {
          payload['images'] = existingImages;
        } else {
          final formData = FormData.fromMap(payload);
          if (existingImages.isNotEmpty) {
            formData.fields.add(
              MapEntry('images', jsonEncode(existingImages)),
            );
          }
          for (final image in files) {
            formData.files.add(MapEntry(
              'images',
              await MultipartFile.fromFile(
                image.path,
                filename: image.uri.pathSegments.last,
                contentType: _mediaTypeForPath(image.path),
              ),
            ));
          }
          requestData = formData;
        }
      }

      final response = await _apiClient.dio.post(
        ApiConstants.repairs,
        data: requestData,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        return RepairRequestModel.fromJson(
          response.data['repairRequest'] as Map<String, dynamic>,
        );
      } else {
        throw ServerFailure(
            response.data['message'] ?? 'Failed to submit repair request');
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
        throw ServerFailure(
            response.data['message'] ?? 'Failed to cancel repair request');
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
