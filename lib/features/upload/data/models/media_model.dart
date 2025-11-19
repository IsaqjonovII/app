import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/media_entity.dart';

part 'media_model.g.dart';

@JsonSerializable()
class MediaModel extends MediaEntity {
  const MediaModel({
    super.id,
    required super.filePath,
    required super.fileName,
    required super.fileSize,
    required super.mimeType,
    super.status,
    super.retryCount,
    required super.createdAt,
    super.uploadedAt,
  });

  factory MediaModel.fromJson(Map<String, dynamic> json) => _$MediaModelFromJson(json);
  Map<String, dynamic> toJson() => _$MediaModelToJson(this);

  factory MediaModel.fromEntity(MediaEntity entity) {
    return MediaModel(
      id: entity.id,
      filePath: entity.filePath,
      fileName: entity.fileName,
      fileSize: entity.fileSize,
      mimeType: entity.mimeType,
      status: entity.status,
      retryCount: entity.retryCount,
      createdAt: entity.createdAt,
      uploadedAt: entity.uploadedAt,
    );
  }

  factory MediaModel.fromDatabase(Map<String, dynamic> map) {
    return MediaModel(
      id: map['id'] as int?,
      filePath: map['file_path'] as String,
      fileName: map['file_name'] as String,
      fileSize: map['file_size'] as int,
      mimeType: map['mime_type'] as String,
      status: map['status'] as String,
      retryCount: map['retry_count'] as int,
      createdAt: map['created_at'] as int,
      uploadedAt: map['uploaded_at'] as int?,
    );
  }

  Map<String, dynamic> toDatabase() {
    return {
      if (id != null) 'id': id,
      'file_path': filePath,
      'file_name': fileName,
      'file_size': fileSize,
      'mime_type': mimeType,
      'status': status,
      'retry_count': retryCount,
      'created_at': createdAt,
      if (uploadedAt != null) 'uploaded_at': uploadedAt,
    };
  }
}

