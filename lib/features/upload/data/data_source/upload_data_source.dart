import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../domain/entities/media_entity.dart';
import '../models/upload_response_model.dart';

abstract class UploadDataSource {
  Future<UploadResponseModel> uploadFile(MediaEntity media);
}

class UploadDataSourceImpl implements UploadDataSource {
  final Dio dio;
  final String baseUrl;

  UploadDataSourceImpl({
    required this.dio,
    required this.baseUrl,
  });

  @override
  Future<UploadResponseModel> uploadFile(MediaEntity media) async {
    debugPrint('📤 UploadDataSource.uploadFile: Starting upload for ${media.fileName}');
    debugPrint('📤 UploadDataSource.uploadFile: Server URL: $baseUrl/upload');
    final file = File(media.filePath);
    
    if (!await file.exists()) {
      debugPrint('❌ UploadDataSource.uploadFile: File not found: ${media.filePath}');
      throw Exception('File not found: ${media.filePath}');
    }

    debugPrint('📤 UploadDataSource.uploadFile: File exists, size: ${await file.length()} bytes');
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        media.filePath,
        filename: media.fileName,
      ),
    });

    try {
      debugPrint('📤 UploadDataSource.uploadFile: Sending request to server...');
      final response = await dio.post(
        '$baseUrl/upload',
        data: formData,
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data',
          },
        ),
      );

      debugPrint('✅ UploadDataSource.uploadFile: Upload successful - ${response.statusCode}');
      debugPrint('✅ UploadDataSource.uploadFile: Response: ${response.data}');
      return UploadResponseModel.fromJson(response.data);
    } catch (e) {
      debugPrint('❌ UploadDataSource.uploadFile: Upload failed - $e');
      rethrow;
    }
  }
}

