import 'dart:typed_data';

class AttachmentDraft {
  AttachmentDraft({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;

  int get sizeBytes => bytes.lengthInBytes;
}

