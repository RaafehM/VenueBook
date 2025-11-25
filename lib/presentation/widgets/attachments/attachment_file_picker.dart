import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';

class AttachmentFilePicker {
  AttachmentFilePicker._();

  static const _typeGroups = <XTypeGroup>[
    XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'heic', 'webp'],
    ),
    XTypeGroup(label: 'PDF', extensions: ['pdf']),
  ];

  static Future<List<AttachmentDraft>> pickDrafts(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final drafts = <AttachmentDraft>[];
    try {
      final files = await openFiles(acceptedTypeGroups: _typeGroups);
      if (files.isEmpty) {
        return drafts;
      }
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          continue;
        }
        final maxBuffer = Attachment.maxFileSizeBytes * 4;
        if (bytes.length > maxBuffer) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                '${file.name} is too large. Try compressing it before attaching.',
              ),
            ),
          );
          continue;
        }
        drafts.add(
          AttachmentDraft(
            fileName: file.name,
            mimeType: file.mimeType ?? inferMimeType(file.name),
            bytes: bytes,
          ),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed to pick files: $error')),
      );
    }
    return drafts;
  }

  static String formatSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }

  static String inferMimeType(String fileName) {
    final parts = fileName.split('.');
    final extension = parts.isNotEmpty ? parts.last.toLowerCase() : '';
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'bmp':
        return 'image/bmp';
      case 'heic':
        return 'image/heic';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }
}

