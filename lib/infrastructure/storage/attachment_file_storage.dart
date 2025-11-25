import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:venuebook/domain/entities/attachment.dart';

typedef DirectoryProvider = Future<Directory> Function();

class AttachmentStorageException implements Exception {
  AttachmentStorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'AttachmentStorageException($message, cause: $cause)';
}

class StoredAttachmentFile {
  const StoredAttachmentFile({
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.mimeType,
  });

  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final String mimeType;
}

class AttachmentFileStorage {
  AttachmentFileStorage({
    DirectoryProvider? documentsDirectoryProvider,
    Future<Uint8List> Function(Uint8List bytes, int quality)? imageCompressor,
    DateTime Function()? nowProvider,
  })  : _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
        _imageCompressor = imageCompressor ?? _defaultImageCompressor,
        _nowProvider = nowProvider ?? DateTime.now;

  final DirectoryProvider _documentsDirectoryProvider;
  final Future<Uint8List> Function(Uint8List bytes, int quality)
      _imageCompressor;
  final DateTime Function() _nowProvider;

  static const _attachmentDirectoryName = 'attachments';
  static const _minImageQuality = 40;

  Future<StoredAttachmentFile> save({
    required Uint8List data,
    required String originalFileName,
    required String mimeType,
  }) async {
    try {
      final processedBytes = await _processBytes(data, mimeType);
      if (processedBytes.length > Attachment.maxFileSizeBytes) {
        throw AttachmentStorageException(
          'File exceeds ${Attachment.maxFileSizeBytes ~/ (1024 * 1024)}MB limit',
        );
      }

      final directory = await _ensureAttachmentDirectory();
      final sanitizedName = _uniqueFileName(originalFileName);
      final file = File(p.join(directory.path, sanitizedName));

      await file.writeAsBytes(processedBytes, flush: true);

      return StoredAttachmentFile(
        filePath: file.path,
        fileName: sanitizedName,
        fileSizeBytes: processedBytes.length,
        mimeType: mimeType,
      );
    } catch (error) {
      if (error is AttachmentStorageException) {
        rethrow;
      }
      throw AttachmentStorageException('Failed to save attachment', error);
    }
  }

  Future<File?> resolve(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  Future<void> delete(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Swallow errors for idempotent deletion.
    }
  }

  Future<Directory> _ensureAttachmentDirectory() async {
    final root = await _documentsDirectoryProvider();
    final directory = Directory(p.join(root.path, _attachmentDirectoryName));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  String _uniqueFileName(String original) {
    final sanitized = _sanitizeFileName(original);
    final timestamp = _nowProvider().millisecondsSinceEpoch;
    final extension = p.extension(sanitized);
    final base = p.basenameWithoutExtension(sanitized);
    return '$base-$timestamp$extension';
  }

  String _sanitizeFileName(String fileName) {
    final name = p.basename(fileName);
    final sanitized = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return sanitized.isEmpty ? 'attachment' : sanitized;
  }

  Future<Uint8List> _processBytes(Uint8List bytes, String mimeType) async {
    if (!mimeType.toLowerCase().startsWith('image/')) {
      return bytes;
    }

    var quality = 90;
    var current = bytes;
    while (quality >= _minImageQuality &&
        current.length > Attachment.maxFileSizeBytes) {
      final compressed = await _imageCompressor(current, quality);
      if (compressed.isEmpty) {
        break;
      }
      current = compressed;
      quality -= 10;
    }
    return current;
  }

  static Future<Uint8List> _defaultImageCompressor(
    Uint8List bytes,
    int quality,
  ) async {
    final result = await FlutterImageCompress.compressWithList(
      bytes,
      quality: quality,
      keepExif: true,
    );
    return Uint8List.fromList(result);
  }
}

