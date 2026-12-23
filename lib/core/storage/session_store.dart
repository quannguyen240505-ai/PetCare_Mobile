import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:petcare_mobile/core/errors/app_failure.dart';

class StoredSession {
  const StoredSession(this.accessToken, this.expiresAt);
  final String accessToken;
  final DateTime expiresAt;
}

abstract interface class SessionStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore(this._storage, Uri apiBaseUrl)
    : _key = 'petcare.session.v1:$apiBaseUrl';
  final String _key;
  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final raw = await _access(() => _storage.read(key: _key));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final token = json['accessToken'] as String;
      if (token.trim().isEmpty) throw const FormatException();
      return StoredSession(token, DateTime.parse(json['expiresAt'] as String));
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) => _access(
    () => _storage.write(
      key: _key,
      value: jsonEncode({
        'accessToken': session.accessToken,
        'expiresAt': session.expiresAt.toUtc().toIso8601String(),
      }),
    ),
  );

  @override
  Future<void> clear() => _access(() => _storage.delete(key: _key));

  Future<T> _access<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException {
      throw const AppFailure('STORAGE');
    } on MissingPluginException {
      throw const AppFailure('STORAGE');
    }
  }
}
