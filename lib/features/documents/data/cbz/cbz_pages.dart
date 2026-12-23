import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../archive/zip_contents.dart';

final class CbzPage {
  const CbzPage(this.entry);

  final ZipEntryInfo entry;

  String get name => entry.name;
}

abstract final class CbzPages {
  static const _extensions = {'.png', '.jpg', '.jpeg', '.webp'};
  static const _maxPageBytes = 100 * 1024 * 1024;
  static final _nameParts = RegExp(r'\d+|\D+');

  static Future<List<CbzPage>> list(String path) async {
    final entries = await ZipContents.list(path);
    final pages = [
      for (final entry in entries)
        if (_isPage(entry)) CbzPage(entry),
    ]..sort((a, b) => _compareNatural(a.entry.path, b.entry.path));
    if (pages.isEmpty) throw ZipReadFailure.empty;
    return pages;
  }

  static bool _isPage(ZipEntryInfo entry) {
    if (!entry.readable || entry.size <= 0 || entry.size > _maxPageBytes) {
      return false;
    }
    if (!_extensions.contains(p.extension(entry.path).toLowerCase())) {
      return false;
    }
    return entry.path
        .split('/')
        .every((part) => !part.startsWith('.') && part != '__MACOSX');
  }

  static Future<Uint8List> read(String archivePath, CbzPage page) async {
    final directory = await Directory.systemTemp.createTemp('cbz_page_');
    try {
      final name = 'page${p.extension(page.name).toLowerCase()}';
      final result = await ZipContents.extract(archivePath, {
        page.entry.index: name,
      }, directory.path);
      if (result.files.isEmpty) throw ZipReadFailure.damaged;
      return await File(result.files.single).readAsBytes();
    } finally {
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  static int _compareNatural(String a, String b) {
    final left = _nameParts
        .allMatches(a.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();
    final right = _nameParts
        .allMatches(b.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();
    for (var i = 0; i < left.length && i < right.length; i++) {
      final aNumber = int.tryParse(left[i]);
      final bNumber = int.tryParse(right[i]);
      final order = aNumber != null && bNumber != null
          ? aNumber.compareTo(bNumber)
          : left[i].compareTo(right[i]);
      if (order != 0) return order;
    }
    return left.length.compareTo(right.length);
  }
}
