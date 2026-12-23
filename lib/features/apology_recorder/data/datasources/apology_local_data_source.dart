import 'dart:convert';

import 'package:perdon_por_pasarme/core/error/exceptions.dart';
import 'package:perdon_por_pasarme/features/apology_recorder/data/models/apology_video_record_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ApologyLocalDataSource {
  Future<List<ApologyVideoRecordModel>> getRecords();

  Future<void> saveRecords(List<ApologyVideoRecordModel> records);

  Future<ApologyVideoRecordModel> upsertRecord(ApologyVideoRecordModel record);
}

final class ApologyLocalDataSourceImpl implements ApologyLocalDataSource {
  static const String storageKey = 'apology_records_v1';

  final SharedPreferences _preferences;

  const ApologyLocalDataSourceImpl(this._preferences);

  @override
  Future<List<ApologyVideoRecordModel>> getRecords() async {
    try {
      final rawJson = _preferences.getString(storageKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return const <ApologyVideoRecordModel>[];
      }

      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! List<Object?>) {
        throw const CacheException(
          'Stored apology records payload has an invalid format',
          code: 'INVALID_APOLOGIES_CACHE',
        );
      }

      final records = <ApologyVideoRecordModel>[];
      for (final item in decoded) {
        if (item is Map<Object?, Object?>) {
          final map = <String, Object?>{};
          for (final entry in item.entries) {
            if (entry.key is String) {
              map[entry.key! as String] = entry.value;
            }
          }
          records.add(ApologyVideoRecordModel.fromJson(map));
        }
      }
      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return records;
    } on CacheException {
      rethrow;
    } on FormatException catch (error) {
      throw CacheException(
        'Failed to parse cached apology records: ${error.message}',
        code: 'APOLOGIES_PARSE_ERROR',
      );
    } catch (error) {
      throw CacheException(
        'Failed to read cached apology records: $error',
        code: 'APOLOGIES_READ_ERROR',
      );
    }
  }

  @override
  Future<void> saveRecords(List<ApologyVideoRecordModel> records) async {
    try {
      final sorted = List<ApologyVideoRecordModel>.of(records)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final encoded = jsonEncode(
        sorted.map((record) => record.toJson()).toList(growable: false),
      );
      final saved = await _preferences.setString(storageKey, encoded);
      if (!saved) {
        throw const CacheException(
          'Failed to persist apology records to local storage',
          code: 'APOLOGIES_WRITE_ERROR',
        );
      }
    } on CacheException {
      rethrow;
    } catch (error) {
      throw CacheException(
        'Failed to write cached apology records: $error',
        code: 'APOLOGIES_WRITE_ERROR',
      );
    }
  }

  @override
  Future<ApologyVideoRecordModel> upsertRecord(
    ApologyVideoRecordModel record,
  ) async {
    final current = List<ApologyVideoRecordModel>.of(await getRecords());
    final existingIndex = current.indexWhere((item) => item.id == record.id);
    if (existingIndex >= 0) {
      current[existingIndex] = record;
    } else {
      current.insert(0, record);
    }
    await saveRecords(current);
    return record;
  }
}
