import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:formz/formz.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/photo_monitor_service.dart';
import '../bloc/upload_bloc.dart';
import '../widgets/pending_upload_item.dart';
import '../widgets/upload_status_widget.dart';
import '../widgets/photo_stats_widget.dart';

class UploadScreen extends StatefulWidget {
  static MaterialPageRoute route() => MaterialPageRoute(builder: (context) => const UploadScreen());

  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  late final UploadBloc _uploadBloc;
  late final PhotoMonitorService _photoMonitorService;
  bool _hasPermission = false;
  bool _isCheckingPermission = true;
  StreamSubscription<int>? _photoCountSubscription;

  @override
  void initState() {
    super.initState();
    _uploadBloc = sl<UploadBloc>();
    _photoMonitorService = PhotoMonitorService();
    _requestPermissions();
  }

  void _startPhotoMonitoring() {
    debugPrint('📡 UploadScreen._startPhotoMonitoring: Starting photo monitoring...');
    // Start monitoring photo count changes
    _photoCountSubscription?.cancel();
    _photoCountSubscription = _photoMonitorService
        .startMonitoring(interval: const Duration(seconds: 5))
        .listen((count) {
      debugPrint('📡 UploadScreen: Photo count changed to $count');
      _uploadBloc.add(PhotoCountChangedEvent(photoCount: count));
    });

    // Get initial photo count
    _photoMonitorService.getTotalPhotoCount().then((count) {
      debugPrint('📡 UploadScreen: Initial photo count: $count');
      _uploadBloc.add(PhotoCountChangedEvent(photoCount: count));
    });
  }

  Future<void> _requestPermissions() async {
    debugPrint('🔐 UploadScreen._requestPermissions: Starting permission check...');
    // First check if we already have permission (without requesting)
    bool hasPermission = await _photoMonitorService.hasPermission();
    debugPrint('🔐 UploadScreen._requestPermissions: Initial check: $hasPermission');
    
    // If we don't have permission, request it
    if (!hasPermission) {
      debugPrint('🔐 UploadScreen._requestPermissions: Requesting permission...');
      hasPermission = await _photoMonitorService.requestPermission();
      debugPrint('🔐 UploadScreen._requestPermissions: After request: $hasPermission');
      
      // If PhotoManager permission failed, try permission_handler as fallback
      if (!hasPermission) {
        debugPrint('🔐 UploadScreen._requestPermissions: Trying permission_handler fallback...');
        PermissionStatus status = await Permission.photos.request();
        if (status.isDenied || status.isPermanentlyDenied) {
          status = await Permission.storage.request();
        }
        hasPermission = status.isGranted;
        debugPrint('🔐 UploadScreen._requestPermissions: Fallback result: $hasPermission (status: $status)');
        
        if (status.isPermanentlyDenied) {
          debugPrint('⚠️ UploadScreen._requestPermissions: Permission permanently denied');
          _showPermissionDeniedDialog();
        }
      }
    }
    
    setState(() {
      _hasPermission = hasPermission;
      _isCheckingPermission = false;
    });
    debugPrint('✅ UploadScreen._requestPermissions: Final permission state: $hasPermission');

    if (hasPermission) {
      debugPrint('🚀 UploadScreen._requestPermissions: Permission granted, starting services...');
      _uploadBloc.add(GetPendingUploadsEvent());
      _uploadBloc.add(GetNewMediaEvent());
      _uploadBloc.add(GetUploadedMediaEvent());
      _startPhotoMonitoring();
    } else {
      debugPrint('❌ UploadScreen._requestPermissions: Permission denied, showing error screen');
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'Photo access is required for the app to work. Please enable it in app settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _photoCountSubscription?.cancel();
    _photoMonitorService.stopMonitoring();
    _uploadBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;

    // Show loading while checking permissions
    if (_isCheckingPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('Auto Uploader')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Requesting permissions...'),
            ],
          ),
        ),
      );
    }

    // Show permission denied screen
    if (!_hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('Auto Uploader')),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(screenWidth * 0.1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: screenWidth * 0.3,
                  color: Colors.grey,
                ),
                SizedBox(height: screenHeight * 0.03),
                const Text(
                  'Photo Permission Required',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: screenHeight * 0.02),
                const Text(
                  'This app needs access to your photos to automatically upload them to your server.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: screenHeight * 0.05),
                ElevatedButton.icon(
                  onPressed: _requestPermissions,
                  icon: const Icon(Icons.lock_open),
                  label: const Text('Grant Permission'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => openAppSettings(),
                  child: const Text('Open App Settings'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return BlocProvider.value(
      value: _uploadBloc,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Auto Uploader'),
          actions: [
            BlocBuilder<UploadBloc, UploadState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: state.isUploading
                      ? null
                      : () {
                          _uploadBloc.add(GetPendingUploadsEvent());
                          _uploadBloc.add(GetNewMediaEvent());
                        },
                );
              },
            ),
            BlocBuilder<UploadBloc, UploadState>(
              builder: (context, state) {
                return IconButton(
                  icon: const Icon(Icons.cloud_upload),
                  onPressed: state.isUploading
                      ? null
                      : () {
                          _uploadBloc.add(ProcessPendingUploadsEvent());
                        },
                );
              },
            ),
          ],
        ),
        body: BlocBuilder<UploadBloc, UploadState>(
          builder: (context, state) {
            if (state.pendingUploadsStatus.isInProgress) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.pendingUploadsStatus.isFailure) {
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: PhotoStatsWidget(
                      totalPhotos: state.totalPhotoCount,
                      newPhotosDetected: state.newPhotosDetected,
                      pendingUploads: state.pendingUploads.length,
                      uploadedPhotos: state.uploadedMedia.length,
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            'Error: ${state.errorMessage}',
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => _uploadBloc.add(GetPendingUploadsEvent()),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: PhotoStatsWidget(
                    totalPhotos: state.totalPhotoCount,
                    newPhotosDetected: state.newPhotosDetected,
                    pendingUploads: state.pendingUploads.length,
                    uploadedPhotos: state.uploadedMedia.length,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04, vertical: screenWidth * 0.02),
                    child: BlocBuilder<UploadBloc, UploadState>(
                      builder: (context, currentState) {
                        return ElevatedButton.icon(
                          onPressed: currentState.newMediaStatus.isInProgress
                              ? null
                              : () {
                                  _uploadBloc.add(GetNewMediaEvent(
                                    onSuccess: () {
                                      final newState = _uploadBloc.state;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            newState.newMedia.isEmpty
                                                ? 'No new photos found'
                                                : 'Found ${newState.newMedia.length} new photo(s) and added to queue',
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    },
                                    onError: (msg) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Error: $msg'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    },
                                  ));
                                },
                          icon: currentState.newMediaStatus.isInProgress
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.search),
                          label: Text(currentState.newMediaStatus.isInProgress ? 'Scanning...' : 'Scan for New Photos'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                            minimumSize: Size(double.infinity, screenHeight * 0.06),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: UploadStatusWidget(
                    isUploading: state.isUploading,
                    pendingCount: state.pendingUploads.length,
                  ),
                ),
                if (state.pendingUploads.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_done,
                            size: screenWidth * 0.2,
                            color: Colors.grey,
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          const Text(
                            'No pending uploads',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          SizedBox(height: screenHeight * 0.02),
                          const Text(
                            'Tap "Scan for New Photos" to find photos to upload',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.all(screenWidth * 0.04),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final media = state.pendingUploads[index];
                          return PendingUploadItem(
                            media: media,
                            onUpload: () {
                              _uploadBloc.add(UploadMediaEvent(media: media));
                            },
                            onDelete: () {
                              _uploadBloc.add(DeleteMediaEvent(mediaId: media.id!));
                            },
                          );
                        },
                        childCount: state.pendingUploads.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

