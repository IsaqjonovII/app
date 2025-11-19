import '../../../../core/utils/usecase.dart';
import '../../../../core/utils/either.dart';
import '../../../../core/failures/failure.dart';
import '../entities/media_entity.dart';
import '../repositories/upload_repository.dart';

class GetPendingUploadsUseCase extends UseCase<List<MediaEntity>, NoParams> {
  final UploadRepository repository;

  GetPendingUploadsUseCase(this.repository);

  @override
  Future<Either<Failure, List<MediaEntity>>> call(NoParams params) {
    return repository.getPendingUploads();
  }
}

