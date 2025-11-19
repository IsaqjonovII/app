import '../../../../core/utils/usecase.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/failures/failure.dart';
import '../entities/media_entity.dart';
import '../repositories/upload_repository.dart';

class UploadMediaUseCase extends UseCase<void, MediaEntity> {
  final UploadRepository repository;

  UploadMediaUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(MediaEntity params) {
    return repository.uploadMedia(params);
  }
}

