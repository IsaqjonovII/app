part of 'upload_bloc.dart';

abstract class UploadEvent {
  final void Function()? onSuccess;
  final Function(String errorMessage)? onError;

  UploadEvent({this.onSuccess, this.onError});
}

class GetPendingUploadsEvent extends UploadEvent {
  GetPendingUploadsEvent({super.onSuccess, super.onError});
}

class GetNewMediaEvent extends UploadEvent {
  GetNewMediaEvent({super.onSuccess, super.onError});
}

class UploadMediaEvent extends UploadEvent {
  final MediaEntity media;

  UploadMediaEvent({
    required this.media,
    super.onSuccess,
    super.onError,
  });
}

class SaveMediaToQueueEvent extends UploadEvent {
  final MediaEntity media;

  SaveMediaToQueueEvent({
    required this.media,
    super.onSuccess,
    super.onError,
  });
}

class ProcessPendingUploadsEvent extends UploadEvent {
  ProcessPendingUploadsEvent({super.onSuccess, super.onError});
}

class DeleteMediaEvent extends UploadEvent {
  final int mediaId;

  DeleteMediaEvent({
    required this.mediaId,
    super.onSuccess,
    super.onError,
  });
}

class GetPhotoCountEvent extends UploadEvent {
  GetPhotoCountEvent({super.onSuccess, super.onError});
}

class PhotoCountChangedEvent extends UploadEvent {
  final int photoCount;

  PhotoCountChangedEvent({
    required this.photoCount,
    super.onSuccess,
    super.onError,
  });
}

class GetUploadedMediaEvent extends UploadEvent {
  GetUploadedMediaEvent({super.onSuccess, super.onError});
}

