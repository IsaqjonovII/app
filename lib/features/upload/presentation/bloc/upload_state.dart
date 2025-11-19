part of 'upload_bloc.dart';

class UploadState extends Equatable {
  final FormzSubmissionStatus pendingUploadsStatus;
  final FormzSubmissionStatus newMediaStatus;
  final FormzSubmissionStatus uploadStatus;
  final List<MediaEntity> pendingUploads;
  final List<MediaEntity> newMedia;
  final List<MediaEntity> uploadedMedia;
  final String errorMessage;
  final bool isUploading;
  final int totalPhotoCount;
  final int newPhotosDetected;

  const UploadState({
    this.pendingUploadsStatus = FormzSubmissionStatus.initial,
    this.newMediaStatus = FormzSubmissionStatus.initial,
    this.uploadStatus = FormzSubmissionStatus.initial,
    this.pendingUploads = const [],
    this.newMedia = const [],
    this.uploadedMedia = const [],
    this.errorMessage = '',
    this.isUploading = false,
    this.totalPhotoCount = 0,
    this.newPhotosDetected = 0,
  });

  UploadState copyWith({
    FormzSubmissionStatus? pendingUploadsStatus,
    FormzSubmissionStatus? newMediaStatus,
    FormzSubmissionStatus? uploadStatus,
    List<MediaEntity>? pendingUploads,
    List<MediaEntity>? newMedia,
    List<MediaEntity>? uploadedMedia,
    String? errorMessage,
    bool? isUploading,
    int? totalPhotoCount,
    int? newPhotosDetected,
  }) {
    return UploadState(
      pendingUploadsStatus: pendingUploadsStatus ?? this.pendingUploadsStatus,
      newMediaStatus: newMediaStatus ?? this.newMediaStatus,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      pendingUploads: pendingUploads ?? this.pendingUploads,
      newMedia: newMedia ?? this.newMedia,
      uploadedMedia: uploadedMedia ?? this.uploadedMedia,
      errorMessage: errorMessage ?? this.errorMessage,
      isUploading: isUploading ?? this.isUploading,
      totalPhotoCount: totalPhotoCount ?? this.totalPhotoCount,
      newPhotosDetected: newPhotosDetected ?? this.newPhotosDetected,
    );
  }

  @override
  List<Object> get props => [
        pendingUploadsStatus,
        newMediaStatus,
        uploadStatus,
        pendingUploads,
        newMedia,
        uploadedMedia,
        errorMessage,
        isUploading,
        totalPhotoCount,
        newPhotosDetected,
      ];
}

