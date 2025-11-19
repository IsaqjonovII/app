import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:formz/formz.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/utils/usecase.dart';
import '../../domain/entities/media_entity.dart';
import '../../domain/usecases/upload_media_usecase.dart';
import '../../domain/usecases/get_pending_uploads_usecase.dart';
import '../../domain/usecases/get_new_media_usecase.dart';
import '../../domain/usecases/save_media_to_queue_usecase.dart';
import '../../domain/usecases/get_uploaded_media_usecase.dart';

part 'upload_event.dart';
part 'upload_state.dart';

class UploadBloc extends Bloc<UploadEvent, UploadState> {
  final UploadMediaUseCase _uploadMediaUseCase;
  final GetPendingUploadsUseCase _getPendingUploadsUseCase;
  final GetNewMediaUseCase _getNewMediaUseCase;
  final SaveMediaToQueueUseCase _saveMediaToQueueUseCase;
  final GetUploadedMediaUseCase _getUploadedMediaUseCase;

  UploadBloc({
    required UploadMediaUseCase uploadMediaUseCase,
    required GetPendingUploadsUseCase getPendingUploadsUseCase,
    required GetNewMediaUseCase getNewMediaUseCase,
    required SaveMediaToQueueUseCase saveMediaToQueueUseCase,
    required GetUploadedMediaUseCase getUploadedMediaUseCase,
  })  : _uploadMediaUseCase = uploadMediaUseCase,
        _getPendingUploadsUseCase = getPendingUploadsUseCase,
        _getNewMediaUseCase = getNewMediaUseCase,
        _saveMediaToQueueUseCase = saveMediaToQueueUseCase,
        _getUploadedMediaUseCase = getUploadedMediaUseCase,
        super(const UploadState()) {
    on<GetPendingUploadsEvent>(_onGetPendingUploads);
    on<GetNewMediaEvent>(_onGetNewMedia);
    on<UploadMediaEvent>(_onUploadMedia);
    on<SaveMediaToQueueEvent>(_onSaveMediaToQueue);
    on<ProcessPendingUploadsEvent>(_onProcessPendingUploads);
    on<DeleteMediaEvent>(_onDeleteMedia);
    on<GetPhotoCountEvent>(_onGetPhotoCount);
    on<PhotoCountChangedEvent>(_onPhotoCountChanged);
    on<GetUploadedMediaEvent>(_onGetUploadedMedia);
  }

  Future<void> _onGetPendingUploads(
    GetPendingUploadsEvent event,
    Emitter<UploadState> emit,
  ) async {
    debugPrint('📋 UploadBloc._onGetPendingUploads: Getting pending uploads...');
    emit(state.copyWith(pendingUploadsStatus: FormzSubmissionStatus.inProgress));
    final result = await _getPendingUploadsUseCase.call(NoParams());
    result.either(
      (l) {
        debugPrint('❌ UploadBloc._onGetPendingUploads: Error - ${l.errorMessage}');
        emit(state.copyWith(
          pendingUploadsStatus: FormzSubmissionStatus.failure,
          errorMessage: l.errorMessage,
        ));
        event.onError?.call(l.errorMessage);
      },
      (r) {
        debugPrint('✅ UploadBloc._onGetPendingUploads: Found ${r.length} pending uploads');
        emit(state.copyWith(
          pendingUploads: r,
          pendingUploadsStatus: FormzSubmissionStatus.success,
        ));
        event.onSuccess?.call();
      },
    );
  }

  Future<void> _onGetNewMedia(
    GetNewMediaEvent event,
    Emitter<UploadState> emit,
  ) async {
    debugPrint('🔍 UploadBloc._onGetNewMedia: Scanning for new media...');
    emit(state.copyWith(newMediaStatus: FormzSubmissionStatus.inProgress));
    final result = await _getNewMediaUseCase.call(NoParams());
    result.either(
      (l) {
        debugPrint('❌ UploadBloc._onGetNewMedia: Error - ${l.errorMessage}');
        emit(state.copyWith(
          newMediaStatus: FormzSubmissionStatus.failure,
          errorMessage: l.errorMessage,
        ));
        event.onError?.call(l.errorMessage);
      },
      (r) {
        debugPrint('✅ UploadBloc._onGetNewMedia: Found ${r.length} new photos');
        // Automatically save new photos to queue
        for (final media in r) {
          debugPrint('💾 UploadBloc._onGetNewMedia: Queuing ${media.fileName}');
          add(SaveMediaToQueueEvent(media: media));
        }
        
        emit(state.copyWith(
          newMedia: r,
          newMediaStatus: FormzSubmissionStatus.success,
        ));
        
        // Refresh pending uploads to show newly queued photos
        debugPrint('🔄 UploadBloc._onGetNewMedia: Refreshing pending uploads...');
        add(GetPendingUploadsEvent());
        event.onSuccess?.call();
      },
    );
  }

  Future<void> _onUploadMedia(
    UploadMediaEvent event,
    Emitter<UploadState> emit,
  ) async {
    debugPrint('☁️ UploadBloc._onUploadMedia: Uploading ${event.media.fileName} (${event.media.fileSize} bytes)');
    emit(state.copyWith(
      uploadStatus: FormzSubmissionStatus.inProgress,
      isUploading: true,
    ));
    final result = await _uploadMediaUseCase.call(event.media);
    result.either(
      (l) {
        debugPrint('❌ UploadBloc._onUploadMedia: Upload failed - ${l.errorMessage}');
        emit(state.copyWith(
          uploadStatus: FormzSubmissionStatus.failure,
          errorMessage: l.errorMessage,
          isUploading: false,
        ));
        event.onError?.call(l.errorMessage);
      },
      (r) {
        debugPrint('✅ UploadBloc._onUploadMedia: Upload successful for ${event.media.fileName}');
        emit(state.copyWith(
          uploadStatus: FormzSubmissionStatus.success,
          isUploading: false,
        ));
        event.onSuccess?.call();
        // Refresh pending uploads and uploaded media
        add(GetPendingUploadsEvent());
        add(GetUploadedMediaEvent());
      },
    );
  }

  Future<void> _onSaveMediaToQueue(
    SaveMediaToQueueEvent event,
    Emitter<UploadState> emit,
  ) async {
    final result = await _saveMediaToQueueUseCase.call(event.media);
    result.either(
      (l) {
        emit(state.copyWith(errorMessage: l.errorMessage));
        event.onError?.call(l.errorMessage);
      },
      (r) {
        event.onSuccess?.call();
        // Refresh pending uploads
        add(GetPendingUploadsEvent());
      },
    );
  }

  Future<void> _onProcessPendingUploads(
    ProcessPendingUploadsEvent event,
    Emitter<UploadState> emit,
  ) async {
    if (state.isUploading) return;

    emit(state.copyWith(isUploading: true));
    final result = await _getPendingUploadsUseCase.call(NoParams());
    
    result.either(
      (l) {
        emit(state.copyWith(
          isUploading: false,
          errorMessage: l.errorMessage,
        ));
        event.onError?.call(l.errorMessage);
      },
      (r) async {
        for (final media in r.take(5)) {
          final uploadResult = await _uploadMediaUseCase.call(media);
          uploadResult.either(
            (l) {
              // Retry logic can be added here
            },
            (r) {
              // Success
            },
          );
        }
        emit(state.copyWith(isUploading: false));
        add(GetPendingUploadsEvent());
        add(GetUploadedMediaEvent()); // Refresh uploaded media count
        event.onSuccess?.call();
      },
    );
  }

  Future<void> _onGetUploadedMedia(
    GetUploadedMediaEvent event,
    Emitter<UploadState> emit,
  ) async {
    debugPrint('📦 UploadBloc._onGetUploadedMedia: Loading uploaded media...');
    final result = await _getUploadedMediaUseCase.call(NoParams());
    result.either(
      (l) {
        debugPrint('❌ UploadBloc._onGetUploadedMedia: Error - ${l.errorMessage}');
        event.onError?.call(l.errorMessage);
      },
      (r) {
        debugPrint('✅ UploadBloc._onGetUploadedMedia: Found ${r.length} uploaded media');
        emit(state.copyWith(uploadedMedia: r));
        event.onSuccess?.call();
      },
    );
  }

  Future<void> _onDeleteMedia(
    DeleteMediaEvent event,
    Emitter<UploadState> emit,
  ) async {
    // Implementation would require a delete usecase
    add(GetPendingUploadsEvent());
    event.onSuccess?.call();
  }

  Future<void> _onGetPhotoCount(
    GetPhotoCountEvent event,
    Emitter<UploadState> emit,
  ) async {
    // This will be handled by the service directly via stream
    event.onSuccess?.call();
  }

  Future<void> _onPhotoCountChanged(
    PhotoCountChangedEvent event,
    Emitter<UploadState> emit,
  ) async {
    final previousCount = state.totalPhotoCount;
    final newCount = event.photoCount;
    final newPhotos = newCount > previousCount ? newCount - previousCount : 0;

    debugPrint('📊 UploadBloc._onPhotoCountChanged: Count changed from $previousCount to $newCount (new: $newPhotos)');

    emit(state.copyWith(
      totalPhotoCount: newCount,
      newPhotosDetected: state.newPhotosDetected + newPhotos,
    ));

    // If new photos detected, check for new media
    if (newPhotos > 0) {
      debugPrint('🆕 UploadBloc._onPhotoCountChanged: $newPhotos new photos detected, triggering scan...');
      add(GetNewMediaEvent());
    }

    event.onSuccess?.call();
  }
}

