import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/upload_response_entity.dart';

part 'upload_response_model.g.dart';

@JsonSerializable()
class UploadResponseModel extends UploadResponseEntity {
  const UploadResponseModel({
    required super.success,
    required super.filename,
    required super.originalName,
    required super.size,
    required super.uploadedAt,
  });

  factory UploadResponseModel.fromJson(Map<String, dynamic> json) => _$UploadResponseModelFromJson(json);
  Map<String, dynamic> toJson() => _$UploadResponseModelToJson(this);
}

