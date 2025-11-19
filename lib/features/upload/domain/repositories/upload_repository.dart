import '../../../../core/utils/either.dart';
import '../../../../core/failures/failure.dart';
import '../entities/media_entity.dart';

abstract class UploadRepository {
  Future<Either<Failure, void>> uploadMedia(MediaEntity media);
  Future<Either<Failure, List<MediaEntity>>> getPendingUploads();
  Future<Either<Failure, void>> saveMediaToQueue(MediaEntity media);
  Future<Either<Failure, void>> updateMediaStatus(int id, String status, {int? uploadedAt});
  Future<Either<Failure, void>> deleteMediaFromQueue(int id);
  Future<Either<Failure, List<MediaEntity>>> getNewMedia();
  Future<Either<Failure, List<MediaEntity>>> getUploadedMedia();
}

