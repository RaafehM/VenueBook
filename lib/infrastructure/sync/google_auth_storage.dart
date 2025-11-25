import 'dart:convert';

import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';

class GoogleAuthStorage {
  GoogleAuthStorage(this.repository);

  final AppSettingsRepository repository;

  static const _credentialsKey = 'google_drive_credentials';

  Future<void> save(AccessCredentials credentials) async {
    final payload = {
      'access_token': credentials.accessToken.data,
      'access_token_expiry': credentials.accessToken.expiry?.toIso8601String(),
      'refresh_token': credentials.refreshToken,
      'scopes': credentials.scopes,
      'id_token': credentials.idToken,
    };
    await repository.upsert(_credentialsKey, jsonEncode(payload));
  }

  Future<AccessCredentials?> read() async {
    final stored = await repository.read(_credentialsKey);
    if (stored == null) {
      return null;
    }
    try {
      final decoded = jsonDecode(stored);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final expiry = decoded['access_token_expiry'] as String?;
      final fallbackExpiry = DateTime.now().toUtc().add(
        const Duration(hours: 1),
      );
      final accessToken = AccessToken(
        'Bearer',
        decoded['access_token'] as String,
        expiry != null ? DateTime.parse(expiry) : fallbackExpiry,
      );
      return AccessCredentials(
        accessToken,
        decoded['refresh_token'] as String?,
        (decoded['scopes'] as List<dynamic>).cast<String>(),
        idToken: decoded['id_token'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    await repository.upsert(_credentialsKey, '');
  }
}
