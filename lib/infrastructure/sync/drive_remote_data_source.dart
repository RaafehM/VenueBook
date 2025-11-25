import 'dart:typed_data';

class DriveFileMetadata {
  DriveFileMetadata({
    required this.id,
    required this.name,
    required this.modifiedTime,
    required this.sizeBytes,
  });

  final String id;
  final String name;
  final DateTime modifiedTime;
  final int sizeBytes;
}

abstract class DriveRemoteDataSource {
  Future<bool> get isSignedIn;

  Future<void> signIn();

  Future<void> signOut();

  Future<DriveFileMetadata?> fetchLatest();

  Future<DriveFileMetadata> uploadBytes({
    required String fileName,
    required Uint8List bytes,
  });

  Future<Uint8List> downloadFile(String fileId);
}
