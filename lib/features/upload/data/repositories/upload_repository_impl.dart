import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/failures/failure.dart';
import '../../../../core/utils/exception_handler.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/services/photo_monitor_service.dart';
import '../../domain/entities/media_entity.dart';
import '../../domain/repositories/upload_repository.dart';
import '../data_source/upload_data_source.dart';
import '../data_source/media_local_data_source.dart';
import '../models/media_model.dart';

class UploadRepositoryImpl implements UploadRepository {
  final UploadDataSource uploadDataSource;
  final MediaLocalDataSource mediaLocalDataSource;
  final DatabaseHelper databaseHelper;

  UploadRepositoryImpl({
    required this.uploadDataSource,
    required this.mediaLocalDataSource,
    required this.databaseHelper,
  });

  @override
  Future<Either<Failure, void>> uploadMedia(MediaEntity media) async {
    try {
      final file = File(media.filePath);
      if (!await file.exists()) {
        return Left(CacheFailure('File not found: ${media.filePath}'));
      }

      await uploadDataSource.uploadFile(media);
      await mediaLocalDataSource.updateMediaStatus(
        media.id!,
        'completed',
        uploadedAt: DateTime.now().millisecondsSinceEpoch,
      );
      return const Right(null);
    } catch (e) {
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, List<MediaEntity>>> getPendingUploads() async {
    try {
      final result = await mediaLocalDataSource.getPendingUploads();
      return Right(result);
    } catch (e) {
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveMediaToQueue(MediaEntity media) async {
    try {
      // Check if media already exists (to prevent duplicates)
      final exists = await mediaLocalDataSource.mediaExists(media.filePath);
      if (exists) {
        debugPrint('⏭️ UploadRepositoryImpl.saveMediaToQueue: Media already exists, skipping ${media.fileName}');
        return const Right(null); // Already exists, no error
      }
      
      debugPrint('💾 UploadRepositoryImpl.saveMediaToQueue: Saving ${media.fileName} to queue');
      await mediaLocalDataSource.saveMedia(media);
      return const Right(null);
    } catch (e) {
      debugPrint('❌ UploadRepositoryImpl.saveMediaToQueue: Error - $e');
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateMediaStatus(int id, String status, {int? uploadedAt}) async {
    try {
      await mediaLocalDataSource.updateMediaStatus(id, status, uploadedAt: uploadedAt);
      return const Right(null);
    } catch (e) {
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteMediaFromQueue(int id) async {
    try {
      await mediaLocalDataSource.deleteMedia(id);
      return const Right(null);
    } catch (e) {
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, List<MediaEntity>>> getNewMedia() async {
    try {
      debugPrint('🔍 UploadRepositoryImpl.getNewMedia: Starting...');
      // Use PhotoMonitorService to get new photos
      final photoMonitorService = PhotoMonitorService();
      if (!await photoMonitorService.hasPermission()) {
        debugPrint('🔍 UploadRepositoryImpl.getNewMedia: No permission, requesting...');
        // Try to request permission
        final granted = await photoMonitorService.requestPermission();
        if (!granted) {
          debugPrint('❌ UploadRepositoryImpl.getNewMedia: Permission denied');
          return Left(const PermissionFailure('Photo permission not granted. Please grant permission in app settings.'));
        }
        debugPrint('✅ UploadRepositoryImpl.getNewMedia: Permission granted');
      }

      final List<MediaEntity> newMedia = [];
      final now = DateTime.now();
      final lastCheck = await _getLastMediaCheckTime();
      
      // Check if database is empty (no photos uploaded or queued)
      final allMedia = await mediaLocalDataSource.getAllMedia();
      final isDatabaseEmpty = allMedia.isEmpty;
      final isFirstRun = lastCheck == null || isDatabaseEmpty;
      
      // If database is empty, we need to check all photos regardless of time
      // Otherwise, only check recent photos
      DateTime checkSince;
      if (isFirstRun) {
        checkSince = now.subtract(const Duration(days: 365)); // Check last year on first run
      } else {
        // If isFirstRun is false, lastCheck is guaranteed to be non-null
        // (because isFirstRun = lastCheck == null || isDatabaseEmpty)
        checkSince = lastCheck ?? now.subtract(const Duration(minutes: 5));
      }

      debugPrint('🔍 UploadRepositoryImpl.getNewMedia: isFirstRun=$isFirstRun, isDatabaseEmpty=$isDatabaseEmpty, checkSince=${checkSince.millisecondsSinceEpoch}');
      debugPrint('🔍 UploadRepositoryImpl.getNewMedia: Database has ${allMedia.length} total media entries');

      // Get new photos using photo_manager
      // If database is empty, we need to get all photos, not just "new" ones
      final newPhotos = isDatabaseEmpty 
          ? await photoMonitorService.getAllRecentPhotos(limit: 1000)
          : await photoMonitorService.getNewPhotos();
      debugPrint('🔍 UploadRepositoryImpl.getNewMedia: PhotoMonitorService returned ${newPhotos.length} photos');
      
      for (final photo in newPhotos) {
        final createTime = await photo.createDateTime;
        
        // If database is empty, check all photos regardless of time
        // Otherwise, only check photos newer than checkSince
        if (!isDatabaseEmpty && createTime.millisecondsSinceEpoch <= checkSince.millisecondsSinceEpoch) {
          debugPrint('⏭️ UploadRepositoryImpl.getNewMedia: Photo too old, skipping (created: ${createTime.millisecondsSinceEpoch}, checkSince: ${checkSince.millisecondsSinceEpoch})');
          continue;
        }
        
        final file = await photo.originFile;
        if (file == null) {
          debugPrint('⏭️ UploadRepositoryImpl.getNewMedia: Could not get file for photo ${photo.id}');
          continue;
        }
        
        final filePath = file.path;
        
        // Check if this photo is already uploaded or in queue
        final alreadyExists = await mediaLocalDataSource.mediaExists(filePath);
        if (alreadyExists) {
          debugPrint('⏭️ UploadRepositoryImpl.getNewMedia: Photo already exists in database, skipping ${filePath}');
          continue; // Skip already uploaded/queued photos
        }
        
        final fileName = photo.title ?? file.path.split('/').last;
        debugPrint('✅ UploadRepositoryImpl.getNewMedia: Adding new photo: $fileName (${filePath})');
        newMedia.add(MediaModel(
          filePath: filePath,
          fileName: fileName,
          fileSize: await file.length(),
          mimeType: photo.mimeType ?? 'image/jpeg',
          createdAt: createTime.millisecondsSinceEpoch,
        ));
      }

      await _saveLastMediaCheckTime(now);
      debugPrint('✅ UploadRepositoryImpl.getNewMedia: Found ${newMedia.length} new media files');
      return Right(newMedia);
    } catch (e) {
      debugPrint('❌ UploadRepositoryImpl.getNewMedia: Exception - $e');
      return Left(handleException(e));
    }
  }

  @override
  Future<Either<Failure, List<MediaEntity>>> getUploadedMedia() async {
    try {
      final result = await mediaLocalDataSource.getUploadedMedia();
      debugPrint('✅ UploadRepositoryImpl.getUploadedMedia: Found ${result.length} uploaded media');
      return Right(result);
    } catch (e) {
      debugPrint('❌ UploadRepositoryImpl.getUploadedMedia: Exception - $e');
      return Left(handleException(e));
    }
  }


  Future<DateTime?> _getLastMediaCheckTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt('last_media_check_time');
      return timestamp != null ? DateTime.fromMillisecondsSinceEpoch(timestamp) : null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveLastMediaCheckTime(DateTime time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('last_media_check_time', time.millisecondsSinceEpoch);
    } catch (e) {
      // Ignore errors
    }
  }
}

