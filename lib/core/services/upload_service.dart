import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class UploadService {
  final Dio _dio = Dio();
  final SharedPreferences _prefs;

  UploadService(this._prefs) {
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
  }

  /// Upload a photo file
  Future<UploadResult> uploadPhoto(String filePath, {Function(int, int)? onProgress}) async {
    final serverUrl = _prefs.getString(AppConfig.keyServerUrl) ?? AppConfig.serverUrl;
    final uploadUrl = '$serverUrl/upload';

    final file = File(filePath);
    if (!await file.exists()) {
      return UploadResult(
        success: false,
        error: 'File does not exist',
      );
    }

    final fileName = file.path.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        filePath,
        filename: fileName,
      ),
    });

    int retries = 0;
    Exception? lastError;

    while (retries < AppConfig.maxRetries) {
      try {
        final response = await _dio.post(
          uploadUrl,
          data: formData,
          onSendProgress: onProgress,
        );

        if (response.statusCode == 200 && response.data['success'] == true) {
          // Mark as uploaded
          await _markAsUploaded(filePath);
          
          return UploadResult(
            success: true,
            filename: response.data['filename'],
            size: response.data['size'],
          );
        } else {
          return UploadResult(
            success: false,
            error: response.data['error'] ?? 'Upload failed',
          );
        }
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        retries++;
        
        if (retries < AppConfig.maxRetries) {
          await Future.delayed(AppConfig.retryDelay);
        }
      }
    }

    return UploadResult(
      success: false,
      error: lastError?.toString() ?? 'Upload failed after ${AppConfig.maxRetries} retries',
    );
  }

  /// Check if photo is already uploaded
  Future<bool> isUploaded(String filePath) async {
    final uploadedFiles = _prefs.getStringList(AppConfig.keyUploadedPhotos) ?? [];
    return uploadedFiles.contains(filePath);
  }

  /// Mark photo as uploaded
  Future<void> _markAsUploaded(String filePath) async {
    final uploadedFiles = _prefs.getStringList(AppConfig.keyUploadedPhotos) ?? [];
    if (!uploadedFiles.contains(filePath)) {
      uploadedFiles.add(filePath);
      await _prefs.setStringList(AppConfig.keyUploadedPhotos, uploadedFiles);
    }
  }

  /// Test server connection
  Future<bool> testConnection(String serverUrl) async {
    try {
      final response = await _dio.get(
        '$serverUrl/health',
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

class UploadResult {
  final bool success;
  final String? filename;
  final int? size;
  final String? error;

  UploadResult({
    required this.success,
    this.filename,
    this.size,
    this.error,
  });
}

