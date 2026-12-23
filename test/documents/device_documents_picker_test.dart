import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/device/device_documents.dart';
import 'package:reader_documents/features/documents/data/archive/zip_archive_format.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Android picker receives the supported-files and all-files modes',
    () async {
      const channel = MethodChannel(
        'uz.freyzan.mdocumentsmanager/device_documents',
      );
      final modes = <bool>[];
      final mimeLists = <List<Object?>?>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'pick');
        final arguments = call.arguments as Map<Object?, Object?>;
        modes.add(arguments['showAllFiles'] == true);
        mimeLists.add(arguments['mimeTypes'] as List<Object?>?);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      const device = AndroidDeviceDocuments();
      expect(await device.pick(), isNull);
      expect(await device.pick(showAllFiles: true), isNull);
      expect(modes, [false, true]);
      expect(mimeLists.first, ImportableFormats.mimeTypes);
      expect(mimeLists.last, isNull);
    },
  );
}
