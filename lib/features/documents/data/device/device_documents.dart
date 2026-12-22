import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import '../models/document_file.dart';
import '../models/document_origin.dart';

class PickedDocument {
  const PickedDocument({required this.path, required this.origin});

  final String path;
  final DocumentOrigin origin;
}

abstract interface class DeviceDocuments {
  factory DeviceDocuments.forPlatform() => Platform.isAndroid
      ? const AndroidDeviceDocuments()
      : const PickerDeviceDocuments();

  Future<PickedDocument?> pick({bool showAllFiles = false});

  Future<bool> deleteOriginal(String uri);

  Future<void> forgetOriginal(String uri);
}

class AndroidDeviceDocuments implements DeviceDocuments {
  const AndroidDeviceDocuments();

  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/device_documents',
  );

  @override
  Future<PickedDocument?> pick({bool showAllFiles = false}) async {
    final picked = await _channel.invokeMapMethod<String, Object?>('pick', {
      'showAllFiles': showAllFiles,
      'mimeTypes': showAllFiles ? null : DocumentType.supportedMimeTypes,
    });
    final path = picked?['path'] as String?;
    if (path == null) return null;
    return PickedDocument(
      path: path,
      origin: DocumentOrigin.device(
        originalUri: picked?['originalUri'] as String?,
      ),
    );
  }

  @override
  Future<bool> deleteOriginal(String uri) async {
    try {
      return await _channel.invokeMethod<bool>('delete', {'uri': uri}) ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> forgetOriginal(String uri) async {
    try {
      await _channel.invokeMethod<void>('release', {'uri': uri});
    } on PlatformException {
      return;
    }
  }
}

class PickerDeviceDocuments implements DeviceDocuments {
  const PickerDeviceDocuments();

  @override
  Future<PickedDocument?> pick({bool showAllFiles = false}) async {
    final file = await FilePicker.pickFile(
      type: showAllFiles ? FileType.any : FileType.custom,
      allowedExtensions: showAllFiles ? null : DocumentType.supportedExtensions,
    );
    final path = file?.path;
    if (path == null) return null;
    return PickedDocument(path: path, origin: const DocumentOrigin.device());
  }

  @override
  Future<bool> deleteOriginal(String uri) async => false;

  @override
  Future<void> forgetOriginal(String uri) async {}
}
