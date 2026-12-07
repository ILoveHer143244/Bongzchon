import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';

/// Thrown when a picked file is not a Bongzchon backup.
class InvalidBackupException implements Exception {
  const InvalidBackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Copies the whole database to a file (to keep in Google Drive, Messenger,
/// etc.) and restores it back.
class BackupService {
  BackupService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  static const _sqliteHeader = 'SQLite format 3';

  /// Makes a backup file and opens the phone's share menu for it.
  Future<void> shareBackup() async {
    final file = await createBackupFile();
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/octet-stream')],
      subject: 'Bongzchon backup',
      text: 'Bongzchon data backup (${p.basename(file.path)}). '
          'Keep this file safe to restore your orders later.',
    ));
  }

  Future<File> createBackupFile() async {
    final source = File(await _helper.path);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final dest = File(p.join(dir.path, 'bongzchon_backup_$stamp.db'));
    // Close so every change is written to the file before copying.
    await _helper.close();
    try {
      await source.copy(dest.path);
    } finally {
      await _helper.database;
    }
    return dest;
  }

  /// Lets the user pick a backup file and replaces all current data with it.
  /// Returns false if no file was picked.
  Future<bool> pickAndRestore() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choose a Bongzchon backup',
      type: FileType.any,
    );
    if (picked.isEmpty) return false;
    await restoreFromBytes(await picked.first.readAsBytes());
    return true;
  }

  Future<void> restoreFromBytes(Uint8List bytes) async {
    if (bytes.length < 100 ||
        String.fromCharCodes(bytes.take(_sqliteHeader.length)) !=
            _sqliteHeader) {
      throw const InvalidBackupException(
          'That file is not a Bongzchon backup.');
    }

    final temp = await getTemporaryDirectory();
    final candidate = File(p.join(temp.path, 'restore_candidate.db'));
    await candidate.writeAsBytes(bytes, flush: true);

    // Make sure it has our tables before touching the real data.
    final check = await openDatabase(candidate.path,
        readOnly: true, singleInstance: false);
    try {
      final rows = await check
          .rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'");
      final names = rows.map((r) => r['name']).toSet();
      if (!DatabaseHelper.tableNames.every(names.contains)) {
        throw const InvalidBackupException(
            'That file is not a Bongzchon backup.');
      }
    } finally {
      await check.close();
    }

    final dbPath = await _helper.path;
    await _helper.close();
    try {
      // Keep the current data next to it, just in case.
      final current = File(dbPath);
      if (await current.exists()) {
        final docs = await getApplicationDocumentsDirectory();
        await current.copy(p.join(docs.path, 'bongzchon_before_restore.db'));
      }
      for (final suffix in ['-journal', '-wal', '-shm']) {
        final f = File('$dbPath$suffix');
        if (await f.exists()) await f.delete();
      }
      await candidate.copy(dbPath);
    } finally {
      if (await candidate.exists()) await candidate.delete();
      await _helper.database;
    }
  }
}
