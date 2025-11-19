// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MediaModel _$MediaModelFromJson(Map<String, dynamic> json) => MediaModel(
  id: (json['id'] as num?)?.toInt(),
  filePath: json['filePath'] as String,
  fileName: json['fileName'] as String,
  fileSize: (json['fileSize'] as num).toInt(),
  mimeType: json['mimeType'] as String,
  status: json['status'] as String? ?? 'pending',
  retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
  createdAt: (json['createdAt'] as num).toInt(),
  uploadedAt: (json['uploadedAt'] as num?)?.toInt(),
);

Map<String, dynamic> _$MediaModelToJson(MediaModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'filePath': instance.filePath,
      'fileName': instance.fileName,
      'fileSize': instance.fileSize,
      'mimeType': instance.mimeType,
      'status': instance.status,
      'retryCount': instance.retryCount,
      'createdAt': instance.createdAt,
      'uploadedAt': instance.uploadedAt,
    };
