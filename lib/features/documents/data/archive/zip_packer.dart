import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';

import 'zip_pack_plan.dart';

class ZipPackCancelled implements Exception {
  const ZipPackCancelled();
}

class ZipPackFailed implements Exception {
  const ZipPackFailed(this.message);

  final String message;

  @override
  String toString() => 'ZipPackFailed: $message';
}

class ZipPacker {
  const ZipPacker();

  Future<ZipPackJob> start(ZipPackPlan plan, String outputPath) =>
      ZipPackJob._spawn(plan, outputPath);
}

class ZipPackJob {
  ZipPackJob._(this.outputPath) {
    _result.future.ignore();
  }

  final String outputPath;
  final _port = ReceivePort();
  final _progress = StreamController<ZipPackProgress>.broadcast();
  final _result = Completer<File>();
  Isolate? _isolate;

  Stream<ZipPackProgress> get progress => _progress.stream;

  Future<File> get result => _result.future;

  static Future<ZipPackJob> _spawn(ZipPackPlan plan, String outputPath) async {
    final job = ZipPackJob._(outputPath);
    job._port.listen(job._receive);
    job._isolate = await Isolate.spawn(
      _PackTask.run,
      _PackTask(job._port.sendPort, plan, outputPath),
      onExit: job._port.sendPort,
      onError: job._port.sendPort,
    );
    return job;
  }

  Future<void> cancel() async {
    if (_result.isCompleted) return;
    _isolate?.kill(priority: Isolate.immediate);
    await _fail(const ZipPackCancelled());
  }

  void _receive(Object? message) {
    switch (message) {
      case ZipPackProgress():
        _progress.add(message);
      case _PackDone():
        _complete();
      case _PackError(:final message):
        unawaited(_fail(ZipPackFailed(message)));
      case [final error, _]:
        unawaited(_fail(ZipPackFailed('$error')));
      default:
        unawaited(_fail(const ZipPackFailed('stopped')));
    }
  }

  void _complete() {
    if (_result.isCompleted) return;
    _result.complete(File(outputPath));
    _close();
  }

  Future<void> _fail(Exception error) async {
    if (_result.isCompleted) return;
    _result.completeError(error);
    _close();
    final output = File(outputPath);
    if (await output.exists()) await output.delete();
  }

  void _close() {
    _port.close();
    unawaited(_progress.close());
  }
}

class _PackTask {
  const _PackTask(this.port, this.plan, this.outputPath);

  final SendPort port;
  final ZipPackPlan plan;
  final String outputPath;

  static Future<void> run(_PackTask task) async {
    try {
      await task._pack();
      task.port.send(const _PackDone());
    } catch (error) {
      task.port.send(_PackError('$error'));
    }
  }

  Future<void> _pack() async {
    final encoder = ZipFileEncoder()..create(outputPath);
    final entries = plan.entries;
    final total = plan.totalBytes;
    var done = 0;
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      port.send(
        ZipPackProgress(
          entryIndex: i,
          entryCount: entries.length,
          entryName: entry.name,
          doneBytes: done,
          totalBytes: total,
        ),
      );
      encoder.addArchiveFile(entry.toArchiveFile());
      done += entry.size;
    }
    await encoder.close();
  }
}

class _PackDone {
  const _PackDone();
}

class _PackError {
  const _PackError(this.message);

  final String message;
}
