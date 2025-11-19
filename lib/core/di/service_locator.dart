import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import '../database/database_helper.dart';
import '../config/app_config.dart';
import '../../features/upload/data/data_source/upload_data_source.dart';
import '../../features/upload/data/data_source/media_local_data_source.dart';
import '../../features/upload/data/repositories/upload_repository_impl.dart';
import '../../features/upload/domain/repositories/upload_repository.dart';
import '../../features/upload/domain/usecases/upload_media_usecase.dart';
import '../../features/upload/domain/usecases/get_pending_uploads_usecase.dart';
import '../../features/upload/domain/usecases/get_new_media_usecase.dart';
import '../../features/upload/domain/usecases/save_media_to_queue_usecase.dart';
import '../../features/upload/domain/usecases/get_uploaded_media_usecase.dart';
import '../../features/upload/presentation/bloc/upload_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core
  sl.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper.instance);
  
  // Data Sources
  sl.registerLazySingleton<Dio>(() {
    final dio = Dio();
    dio.options.connectTimeout = const Duration(seconds: 30);
    dio.options.receiveTimeout = const Duration(seconds: 30);
    dio.options.headers = {
      'Content-Type': 'multipart/form-data',
    };
    return dio;
  });

  sl.registerLazySingleton<UploadDataSource>(
    () => UploadDataSourceImpl(
      dio: sl(),
      baseUrl: AppConfig.serverUrl,
    ),
  );

  sl.registerLazySingleton<MediaLocalDataSource>(
    () => MediaLocalDataSourceImpl(sl<DatabaseHelper>()),
  );

  // Repositories
  sl.registerLazySingleton<UploadRepository>(
    () => UploadRepositoryImpl(
      uploadDataSource: sl(),
      mediaLocalDataSource: sl(),
      databaseHelper: sl(),
    ),
  );

  // Use Cases
  sl.registerLazySingleton(() => UploadMediaUseCase(sl<UploadRepository>()));
  sl.registerLazySingleton(() => GetPendingUploadsUseCase(sl<UploadRepository>()));
  sl.registerLazySingleton(() => GetNewMediaUseCase(sl<UploadRepository>()));
  sl.registerLazySingleton(() => SaveMediaToQueueUseCase(sl<UploadRepository>()));
  sl.registerLazySingleton(() => GetUploadedMediaUseCase(sl<UploadRepository>()));

  // Bloc
  sl.registerFactory(
    () => UploadBloc(
      uploadMediaUseCase: sl<UploadMediaUseCase>(),
      getPendingUploadsUseCase: sl<GetPendingUploadsUseCase>(),
      getNewMediaUseCase: sl<GetNewMediaUseCase>(),
      saveMediaToQueueUseCase: sl<SaveMediaToQueueUseCase>(),
      getUploadedMediaUseCase: sl<GetUploadedMediaUseCase>(),
    ),
  );
}

