import 'package:equatable/equatable.dart';

class UploadResponseEntity extends Equatable {
  final bool success;
  final String filename;
  final String originalName;
  final int size;
  final String uploadedAt;

  const UploadResponseEntity({
    required this.success,
    required this.filename,
    required this.originalName,
    required this.size,
    required this.uploadedAt,
  });

  @override
  List<Object?> get props => [success, filename, originalName, size, uploadedAt];
}

