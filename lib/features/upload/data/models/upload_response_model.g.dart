// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UploadResponseModel _$UploadResponseModelFromJson(Map<String, dynamic> json) =>
    UploadResponseModel(
      success: json['success'] as bool,
      filename: json['filename'] as String,
      originalName: json['originalName'] as String,
      size: (json['size'] as num).toInt(),
      uploadedAt: json['uploadedAt'] as String,
    );

Map<String, dynamic> _$UploadResponseModelToJson(
  UploadResponseModel instance,
) => <String, dynamic>{
  'success': instance.success,
  'filename': instance.filename,
  'originalName': instance.originalName,
  'size': instance.size,
  'uploadedAt': instance.uploadedAt,
};
