import '../../../../core/database/database_helper.dart';
import '../../domain/entities/media_entity.dart';
import '../models/media_model.dart';

abstract class MediaLocalDataSource {
  Future<void> saveMedia(MediaEntity media);
  Future<List<MediaEntity>> getPendingUploads();
  Future<void> updateMediaStatus(int id, String status, {int? uploadedAt});
  Future<void> deleteMedia(int id);
  Future<List<MediaEntity>> getAllMedia();
  Future<bool> mediaExists(String filePath);
  Future<List<MediaEntity>> getUploadedMedia();
}

class MediaLocalDataSourceImpl implements MediaLocalDataSource {
  final DatabaseHelper databaseHelper;

  MediaLocalDataSourceImpl(this.databaseHelper);

  @override
  Future<void> saveMedia(MediaEntity media) async {
    final db = await databaseHelper.database;
    final model = MediaModel.fromEntity(media);
    await db.insert('pending_uploads', model.toDatabase());
  }

  @override
  Future<List<MediaEntity>> getPendingUploads() async {
    final db = await databaseHelper.database;
    final maps = await db.query(
      'pending_uploads',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );
    return maps.map((map) => MediaModel.fromDatabase(map)).toList();
  }

  @override
  Future<void> updateMediaStatus(int id, String status, {int? uploadedAt}) async {
    final db = await databaseHelper.database;
    final data = <String, dynamic>{'status': status};
    if (uploadedAt != null) {
      data['uploaded_at'] = uploadedAt;
    }
    await db.update(
      'pending_uploads',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteMedia(int id) async {
    final db = await databaseHelper.database;
    await db.delete(
      'pending_uploads',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<MediaEntity>> getAllMedia() async {
    final db = await databaseHelper.database;
    final maps = await db.query(
      'pending_uploads',
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => MediaModel.fromDatabase(map)).toList();
  }

  @override
  Future<bool> mediaExists(String filePath) async {
    final db = await databaseHelper.database;
    final maps = await db.query(
      'pending_uploads',
      where: 'file_path = ?',
      whereArgs: [filePath],
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  @override
  Future<List<MediaEntity>> getUploadedMedia() async {
    final db = await databaseHelper.database;
    final maps = await db.query(
      'pending_uploads',
      where: 'status = ?',
      whereArgs: ['completed'],
      orderBy: 'uploaded_at DESC',
    );
    return maps.map((map) => MediaModel.fromDatabase(map)).toList();
  }
}

