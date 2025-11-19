import '../../../../core/utils/usecase.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/failures/failure.dart';
import '../entities/media_entity.dart';
import '../repositories/upload_repository.dart';

class GetUploadedMediaUseCase extends UseCase<List<MediaEntity>, NoParams> {
  final UploadRepository repository;

  GetUploadedMediaUseCase(this.repository);

  @override
  Future<Either<Failure, List<MediaEntity>>> call(NoParams params) {
    return repository.getUploadedMedia();
  }
}

