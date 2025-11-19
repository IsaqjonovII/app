import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PhotoMonitorService {
  static const String _keyLastCheckTime = 'last_photo_check_time';
  static const String _keyLastPhotoId = 'last_photo_id';
  
  StreamController<int>? _photoCountController;
  Timer? _monitorTimer;
  int _lastPhotoCount = 0;

  /// Request photo permissions
  Future<bool> requestPermission() async {
    debugPrint('🔐 PhotoMonitorService.requestPermission: Requesting...');
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    final granted = ps.isAuth;
    debugPrint('🔐 PhotoMonitorService.requestPermission: ${granted ? "GRANTED" : "DENIED"} (state: ${ps.toString()})');
    return granted;
  }

  /// Check if permission is granted (without requesting)
  Future<bool> hasPermission() async {
    try {
      // Try to get asset path list - this will fail if no permission
      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: true,
      );
      // If we can get albums, we have permission
      final hasPerm = albums.isNotEmpty;
      debugPrint('📸 PhotoMonitorService.hasPermission: $hasPerm (found ${albums.length} albums)');
      return hasPerm;
    } catch (e) {
      // If it throws, we don't have permission
      debugPrint('❌ PhotoMonitorService.hasPermission: false - Error: $e');
      return false;
    }
  }

  /// Get total photo count
  Future<int> getTotalPhotoCount() async {
    debugPrint('📊 PhotoMonitorService.getTotalPhotoCount: Checking...');
    if (!await hasPermission()) {
      debugPrint('📊 PhotoMonitorService.getTotalPhotoCount: No permission, returning 0');
      return 0;
    }

    try {
      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: true,
      );

      if (albums.isEmpty) {
        return 0;
      }

      // Get the "All Photos" album which contains all images
      final allPhotosAlbum = albums.firstWhere(
        (album) => album.isAll,
        orElse: () => albums.first,
      );

      // Use the album's length property if available, otherwise estimate
      try {
        // Try to get count by fetching a reasonable range
        // We'll fetch in chunks to get an accurate count
        int totalCount = 0;
        int chunkSize = 500;
        int start = 0;
        
        while (true) {
          final chunk = await allPhotosAlbum.getAssetListRange(
            start: start,
            end: start + chunkSize,
          );
          
          if (chunk.isEmpty) {
            break;
          }
          
          totalCount += chunk.length;
          
          // If we got less than chunkSize, we've reached the end
          if (chunk.length < chunkSize) {
            break;
          }
          
          start += chunkSize;
          
          // Safety limit to avoid infinite loops
          if (start > 10000) {
            break;
          }
        }
        
        debugPrint('📊 PhotoMonitorService.getTotalPhotoCount: Found $totalCount photos');
        return totalCount;
      } catch (e) {
        // Fallback: return 0 if we can't determine
        debugPrint('❌ PhotoMonitorService.getTotalPhotoCount: Error counting - $e');
        return 0;
      }
    } catch (e) {
      debugPrint('❌ PhotoMonitorService.getTotalPhotoCount: Error - $e');
      return 0;
    }
  }

  /// Start monitoring photo count changes
  Stream<int> startMonitoring({Duration interval = const Duration(seconds: 5)}) {
    _photoCountController ??= StreamController<int>.broadcast();
    
    _monitorTimer?.cancel();
    _monitorTimer = Timer.periodic(interval, (timer) async {
      final count = await getTotalPhotoCount();
      
      // Only emit if count changed
      if (count != _lastPhotoCount) {
        _lastPhotoCount = count;
        _photoCountController?.add(count);
      }
    });

    // Get initial count
    getTotalPhotoCount().then((count) {
      _lastPhotoCount = count;
      _photoCountController?.add(count);
    });

    return _photoCountController!.stream;
  }

  /// Stop monitoring
  void stopMonitoring() {
    _monitorTimer?.cancel();
    _monitorTimer = null;
    _photoCountController?.close();
    _photoCountController = null;
  }

  /// Get new photos since last check
  Future<List<AssetEntity>> getNewPhotos() async {
    debugPrint('🔍 PhotoMonitorService.getNewPhotos: Scanning for new photos...');
    if (!await hasPermission()) {
      debugPrint('❌ PhotoMonitorService.getNewPhotos: No permission');
      return [];
    }

    final prefs = await SharedPreferences.getInstance();
    final lastCheckTime = prefs.getInt(_keyLastCheckTime) ?? 0;
    final lastPhotoId = prefs.getString(_keyLastPhotoId) ?? '';
    final isFirstRun = lastCheckTime == 0 && lastPhotoId.isEmpty;

    debugPrint('🔍 PhotoMonitorService.getNewPhotos: isFirstRun=$isFirstRun, lastCheckTime=$lastCheckTime, lastPhotoId=$lastPhotoId');

    // Get all albums
    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
    );

    if (albums.isEmpty) {
      return [];
    }

    final allPhotosAlbum = albums.firstWhere(
      (album) => album.isAll,
      orElse: () => albums.first,
    );

    // On first run, get more photos to check all existing ones
    // Otherwise, just get recent photos
    final photoLimit = isFirstRun ? 1000 : 100;
    final List<AssetEntity> recentPhotos = await allPhotosAlbum.getAssetListRange(
      start: 0,
      end: photoLimit,
    );

    debugPrint('🔍 PhotoMonitorService.getNewPhotos: Retrieved ${recentPhotos.length} photos from album');

    // Filter new photos
    final List<AssetEntity> newPhotos = [];
    bool foundLastPhoto = lastPhotoId.isEmpty;

    for (final photo in recentPhotos) {
      if (!foundLastPhoto) {
        if (photo.id == lastPhotoId) {
          foundLastPhoto = true;
        }
        continue;
      }

      // On first run, include all photos
      // Otherwise, check if photo is newer than last check
      if (isFirstRun) {
        newPhotos.add(photo);
      } else {
        final createTime = await photo.createDateTime;
        if (createTime.millisecondsSinceEpoch > lastCheckTime) {
          newPhotos.add(photo);
        }
      }
    }

    // Update last check time and last photo ID only if we found photos
    if (recentPhotos.isNotEmpty) {
      final latestPhoto = recentPhotos.first;
      await prefs.setInt(
        _keyLastCheckTime,
        DateTime.now().millisecondsSinceEpoch,
      );
      await prefs.setString(_keyLastPhotoId, latestPhoto.id);
      debugPrint('🔍 PhotoMonitorService.getNewPhotos: Updated lastCheckTime and lastPhotoId');
    }

    debugPrint('✅ PhotoMonitorService.getNewPhotos: Found ${newPhotos.length} new photos');
    return newPhotos;
  }

  /// Get all recent photos (for initial sync)
  Future<List<AssetEntity>> getAllRecentPhotos({int limit = 1000}) async {
    debugPrint('🔍 PhotoMonitorService.getAllRecentPhotos: Getting all photos (limit: $limit)');
    if (!await hasPermission()) {
      debugPrint('❌ PhotoMonitorService.getAllRecentPhotos: No permission');
      return [];
    }

    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
    );

    if (albums.isEmpty) {
      debugPrint('❌ PhotoMonitorService.getAllRecentPhotos: No albums found');
      return [];
    }

    final allPhotosAlbum = albums.firstWhere(
      (album) => album.isAll,
      orElse: () => albums.first,
    );

    final photos = await allPhotosAlbum.getAssetListRange(
      start: 0,
      end: limit,
    );
    
    debugPrint('✅ PhotoMonitorService.getAllRecentPhotos: Retrieved ${photos.length} photos');
    return photos;
  }

  /// Get file from asset entity
  Future<String?> getPhotoPath(AssetEntity asset) async {
    final file = await asset.originFile;
    return file?.path;
  }
}

