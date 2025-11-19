import 'package:equatable/equatable.dart';

class MediaEntity extends Equatable {
  final int? id;
  final String filePath;
  final String fileName;
  final int fileSize;
  final String mimeType;
  final String status;
  final int retryCount;
  final int createdAt;
  final int? uploadedAt;

  const MediaEntity({
    this.id,
    required this.filePath,
    required this.fileName,
    required this.fileSize,
    required this.mimeType,
    this.status = 'pending',
    this.retryCount = 0,
    required this.createdAt,
    this.uploadedAt,
  });

  @override
  List<Object?> get props => [
        id,
        filePath,
        fileName,
        fileSize,
        mimeType,
        status,
        retryCount,
        createdAt,
        uploadedAt,
      ];
}

