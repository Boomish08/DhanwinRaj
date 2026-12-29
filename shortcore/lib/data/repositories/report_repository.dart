import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/short_report.dart';

class ReportRepository {
  ReportRepository._(this._database, this._documentsDirectory);

  final Database _database;
  final Directory _documentsDirectory;
  static const _uuid = Uuid();

  String get _evidencePath => p.join(_documentsDirectory.path, 'evidence');

  static Future<ReportRepository> open() async {
    final documents = await getApplicationDocumentsDirectory();
    final database = await openDatabase(
      p.join(documents.path, 'shortcore.sqlite'),
      version: 1,
      onCreate: (db, version) => db.execute(
        'CREATE TABLE reports (id TEXT PRIMARY KEY, updated_at TEXT NOT NULL, payload TEXT NOT NULL)',
      ),
    );
    await Directory(p.join(documents.path, 'evidence')).create(recursive: true);
    return ReportRepository._(database, documents);
  }

  Future<List<ShortReport>> getAll() async {
    final rows = await _database.query('reports', orderBy: 'updated_at DESC');
    return rows
        .map(
          (row) => ShortReport.fromJson(
            jsonDecode(row['payload']! as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<ShortReport?> getById(String id) async {
    final rows = await _database.query(
      'reports',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ShortReport.fromJson(
      jsonDecode(rows.first['payload']! as String) as Map<String, dynamic>,
    );
  }

  Future<ShortReport> save(ShortReport report) async {
    final old = await getById(report.id);
    final evidenceDirectory = Directory(p.join(_evidencePath, report.id));
    await evidenceDirectory.create(recursive: true);
    final storedPaths = <String>[];

    for (var index = 0; index < report.evidencePaths.length; index++) {
      final sourcePath = report.evidencePaths[index];
      final source = File(sourcePath);
      if (!await source.exists()) {
        throw FileSystemException(
          'An attached photo could not be found.',
          sourcePath,
        );
      }
      if (p.isWithin(_evidencePath, sourcePath)) {
        storedPaths.add(sourcePath);
        continue;
      }
      final extension = p.extension(sourcePath).isEmpty
          ? '.jpg'
          : p.extension(sourcePath);
      final destination = p.join(
        evidenceDirectory.path,
        '${_uuid.v4()}$extension',
      );
      await source.copy(destination);
      storedPaths.add(destination);
    }

    final saved = report.copyWith(evidencePaths: storedPaths);
    await _database.insert('reports', {
      'id': saved.id,
      'updated_at': saved.updatedAt.toIso8601String(),
      'payload': jsonEncode(saved.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    if (old != null) {
      for (final oldPath in old.evidencePaths) {
        if (!storedPaths.contains(oldPath) &&
            p.isWithin(_evidencePath, oldPath)) {
          final file = File(oldPath);
          if (await file.exists()) await file.delete();
        }
      }
    }
    return saved;
  }

  Future<void> delete(String id) async {
    final report = await getById(id);
    await _database.delete('reports', where: 'id = ?', whereArgs: [id]);
    if (report != null) {
      for (final path in report.evidencePaths) {
        if (p.isWithin(_evidencePath, path)) {
          final file = File(path);
          if (await file.exists()) await file.delete();
          final parent = Directory(p.dirname(path));
          if (await parent.exists() && (await parent.list().isEmpty)) {
            await parent.delete();
          }
        }
      }
    }
    final directory = Directory(p.join(_evidencePath, id));
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> deleteAll() async {
    final oldReports = await getAll();
    await _database.delete('reports');
    final evidence = Directory(_evidencePath);
    if (await evidence.exists()) await evidence.delete(recursive: true);
    await evidence.create(recursive: true);
    for (final report in oldReports) {
      final directory = Directory(p.join(_evidencePath, report.id));
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  Future<File> createBackupFile() async {
    final reports = await getAll();
    final backupReports = <Map<String, dynamic>>[];
    for (final report in reports) {
      final evidence = <Map<String, String>>[];
      for (final imagePath in report.evidencePaths) {
        final image = File(imagePath);
        if (!await image.exists()) {
          throw FileSystemException('An evidence photo is missing.', imagePath);
        }
        evidence.add({
          'name': p.basename(imagePath),
          'data': base64Encode(await image.readAsBytes()),
        });
      }
      backupReports.add({
        ...report.toJson(),
        'evidence': evidence,
        'evidencePaths': <String>[],
      });
    }

    final backup = {
      'format': 'shortcore-backup',
      'version': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'reports': backupReports,
    };
    final file = File(
      p.join(
        _documentsDirectory.path,
        'shortcore-backup-${DateTime.now().millisecondsSinceEpoch}.json',
      ),
    );
    return file.writeAsString(jsonEncode(backup), flush: true);
  }

  Future<int> restoreBackup(
    Uint8List bytes, {
    required bool replaceExisting,
  }) async {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'shortcore-backup' ||
        decoded['version'] != 1 ||
        decoded['reports'] is! List<dynamic>) {
      throw const FormatException('This is not a supported Shortcore backup.');
    }

    final prepared =
        <
          ({
            ShortReport report,
            List<Uint8List> photos,
            List<String> extensions,
          })
        >[];
    final ids = <String>{};
    for (final item in decoded['reports'] as List<dynamic>) {
      if (item is! Map<String, dynamic> || item['evidence'] is! List<dynamic>) {
        throw const FormatException('The backup contains an invalid report.');
      }
      final reportJson = Map<String, dynamic>.from(item)
        ..remove('evidence')
        ..['evidencePaths'] = <String>[];
      final report = ShortReport.fromJson(reportJson);
      if (!report.calculation.isValid || !ids.add(report.id)) {
        throw const FormatException(
          'The backup contains invalid or duplicate reports.',
        );
      }
      final photos = <Uint8List>[];
      final extensions = <String>[];
      for (final photo in item['evidence'] as List<dynamic>) {
        if (photo is! Map<String, dynamic> ||
            photo['name'] is! String ||
            photo['data'] is! String) {
          throw const FormatException('The backup contains invalid evidence.');
        }
        final extension = p.extension(photo['name'] as String).toLowerCase();
        if (!const {'.jpg', '.jpeg', '.png', '.webp'}.contains(extension)) {
          throw const FormatException(
            'The backup contains an unsupported image.',
          );
        }
        photos.add(base64Decode(photo['data'] as String));
        extensions.add(extension);
      }
      prepared.add((report: report, photos: photos, extensions: extensions));
    }

    final existing = await getAll();
    if (!replaceExisting &&
        prepared.any(
          (entry) => existing.any((report) => report.id == entry.report.id),
        )) {
      throw const FormatException(
        'This backup contains report IDs that already exist. Choose replace existing data.',
      );
    }

    final restored = <ShortReport>[];
    for (final entry in prepared) {
      final directory = Directory(
        p.join(_evidencePath, '${entry.report.id}_${_uuid.v4()}'),
      );
      await directory.create(recursive: true);
      final paths = <String>[];
      for (var index = 0; index < entry.photos.length; index++) {
        final target = File(
          p.join(directory.path, '${_uuid.v4()}${entry.extensions[index]}'),
        );
        await target.writeAsBytes(entry.photos[index], flush: true);
        paths.add(target.path);
      }
      restored.add(entry.report.copyWith(evidencePaths: paths));
    }

    await _database.transaction((transaction) async {
      if (replaceExisting) await transaction.delete('reports');
      for (final report in restored) {
        await transaction.insert('reports', {
          'id': report.id,
          'updated_at': report.updatedAt.toIso8601String(),
          'payload': jsonEncode(report.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });

    if (replaceExisting) {
      for (final report in existing) {
        for (final imagePath in report.evidencePaths) {
          if (!p.isWithin(_evidencePath, imagePath)) continue;
          final image = File(imagePath);
          if (await image.exists()) await image.delete();
          final parent = Directory(p.dirname(imagePath));
          if (await parent.exists() && (await parent.list().isEmpty)) {
            await parent.delete();
          }
        }
        final directory = Directory(p.join(_evidencePath, report.id));
        if (await directory.exists()) await directory.delete(recursive: true);
      }
    }
    return restored.length;
  }
}
