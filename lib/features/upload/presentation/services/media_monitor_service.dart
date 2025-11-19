import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/entities/media_entity.dart';
import '../../domain/repositories/upload_repository.dart';

class MediaMonitorService {
  final UploadRepository uploadRepository;
  Timer? _monitorTimer;
  bool _isMonitoring = false;

  MediaMonitorService(this.uploadRepository);

  void startMonitoring({
    required Function(List<MediaEntity>) onNewMedia,
    Duration interval = const Duration(minutes: 5),
  }) {
    if (_isMonitoring) return;

    _isMonitoring = true;
    _monitorTimer = Timer.periodic(interval, (timer) async {
      final result = await uploadRepository.getNewMedia();
      result.fold(
        (failure) {
          debugPrint('Error monitoring media: ${failure.errorMessage}');
        },
        (newMedia) {
          if (newMedia.isNotEmpty) {
            onNewMedia(newMedia);
          }
        },
      );
    });
  }

  void stopMonitoring() {
    _monitorTimer?.cancel();
    _monitorTimer = null;
    _isMonitoring = false;
  }

  bool get isMonitoring => _isMonitoring;
}

