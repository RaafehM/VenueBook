import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/google_auth_storage.dart';

class DriveConfigurationException implements Exception {
  DriveConfigurationException(this.message);

  final String message;

  @override
  String toString() => 'DriveConfigurationException($message)';
}

class GoogleDriveRemoteDataSource implements DriveRemoteDataSource {
  GoogleDriveRemoteDataSource({
    required this.clientId,
    required this.authStorage,
    http.Client? httpClient,
    this.fileName = 'venuebook-cloud-backup.json',
    Future<bool> Function(Uri)? urlLauncher,
    List<String>? scopes,
  }) : _httpClient = httpClient ?? http.Client(),
       _launchUrl = urlLauncher ?? launchUrl,
       _scopes =
           scopes ??
           const [
             drive.DriveApi.driveAppdataScope,
             drive.DriveApi.driveFileScope,
           ];

  final ClientId? clientId;
  final GoogleAuthStorage authStorage;
  final String fileName;
  final http.Client _httpClient;
  final Future<bool> Function(Uri) _launchUrl;
  final List<String> _scopes;

  AutoRefreshingAuthClient? _client;

  @override
  Future<bool> get isSignedIn async {
    if (_client != null) {
      return true;
    }
    final creds = await authStorage.read();
    return creds != null;
  }

  @override
  Future<void> signIn() async {
    final id = clientId ?? _clientIdFromEnv();
    if (id == null) {
      throw DriveConfigurationException(
        'Google Drive OAuth client is not configured. '
        'Set GOOGLE_DRIVE_CLIENT_ID and GOOGLE_DRIVE_CLIENT_SECRET '
        'environment variables.',
      );
    }

    Future<void> prompt(String consentUrl) async {
      await _launchUrl(Uri.parse(consentUrl));
    }
    final client = await clientViaUserConsent(
      id,
      _scopes,
      prompt,
      baseClient: _httpClient,
    );
    _client?.close();
    _client = client;
    await authStorage.save(client.credentials);
  }

  @override
  Future<void> signOut() async {
    await authStorage.clear();
    _client?.close();
    _client = null;
  }

  @override
  Future<DriveFileMetadata?> fetchLatest() async {
    final api = await _driveApi();
    if (api == null) {
      return null;
    }
    final files = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$fileName'",
      orderBy: 'modifiedTime desc',
      pageSize: 1,
      $fields: 'files(id,name,modifiedTime,size)',
      supportsAllDrives: false,
    );
    final list = files.files;
    if (list == null || list.isEmpty) {
      return null;
    }
    final file = list.first;
    return DriveFileMetadata(
      id: file.id!,
      name: file.name ?? fileName,
      modifiedTime: file.modifiedTime ?? DateTime.now().toUtc(),
      sizeBytes: int.tryParse(file.size ?? '0') ?? 0,
    );
  }

  @override
  Future<DriveFileMetadata> uploadBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final api = await _driveApi(requireAuth: true);
    if (api == null) {
      throw StateError('Google Drive client is not authenticated.');
    }
    final media = drive.Media(Stream.value(bytes), bytes.length);
    final file = drive.File()
      ..name = this.fileName
      ..parents = ['appDataFolder'];
    final existing = await fetchLatest();
    final result = existing == null
        ? await api.files.create(
            file,
            uploadMedia: media,
            supportsAllDrives: false,
            $fields: 'id, name, modifiedTime, size',
          )
        : await api.files.update(
            drive.File(name: this.fileName),
            existing.id,
            uploadMedia: media,
            supportsAllDrives: false,
            $fields: 'id, name, modifiedTime, size',
          );
    return DriveFileMetadata(
      id: result.id!,
      name: result.name ?? fileName,
      modifiedTime: result.modifiedTime ?? DateTime.now().toUtc(),
      sizeBytes: int.tryParse(result.size ?? '0') ?? bytes.length,
    );
  }

  @override
  Future<Uint8List> downloadFile(String fileId) async {
    final api = await _driveApi(requireAuth: true);
    if (api == null) {
      throw StateError('Google Drive client is not authenticated.');
    }
    final media =
        await api.files.get(
              fileId,
              supportsAllDrives: false,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;

    final buffer = BytesBuilder();
    await for (final chunk in media.stream) {
      buffer.add(chunk);
    }
    return buffer.toBytes();
  }

  Future<drive.DriveApi?> _driveApi({bool requireAuth = false}) async {
    final client = await _authorizedClient();
    if (client == null) {
      if (requireAuth) {
        throw StateError('No Google Drive credentials available.');
      }
      return null;
    }
    return drive.DriveApi(client);
  }

  Future<AutoRefreshingAuthClient?> _authorizedClient() async {
    if (_client != null) {
      return _client;
    }
    final creds = await authStorage.read();
    if (creds == null) {
      return null;
    }
    final id = clientId ?? _clientIdFromEnv();
    if (id == null) {
      throw DriveConfigurationException(
        'Google Drive OAuth client is not configured.',
      );
    }
    _client = autoRefreshingClient(id, creds, _httpClient);
    return _client;
  }

  ClientId? _clientIdFromEnv() {
    final id = Platform.environment['GOOGLE_DRIVE_CLIENT_ID'];
    final secret = Platform.environment['GOOGLE_DRIVE_CLIENT_SECRET'];
    if (id == null || secret == null) {
      return null;
    }
    return ClientId(id, secret);
  }
}
