import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:petcare_mobile/core/errors/app_failure.dart';

Future<String?> Function()? googleSignInFor(Uri backend) {
  const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  final android = defaultTargetPlatform == TargetPlatform.android;
  if (backend.scheme != 'https' ||
      serverClientId.isEmpty ||
      (!android && !(ios && iosClientId.isNotEmpty))) {
    return null;
  }
  return _GoogleSignInProvider(
    serverClientId,
    ios ? iosClientId : null,
  ).requestToken;
}

class _GoogleSignInProvider {
  _GoogleSignInProvider(this._serverClientId, this._clientId);

  final String _serverClientId;
  final String? _clientId;
  final _google = GoogleSignIn.instance;
  bool _initialized = false;

  Future<String?> requestToken() async {
    try {
      if (!_initialized) {
        await _google.initialize(
          serverClientId: _serverClientId,
          clientId: _clientId,
        );
        _initialized = true;
      }
      final account = await _google.authenticate();
      final token = account.authentication.idToken;
      // PetCare owns its session. Clear the plugin session to allow account
      // selection on the next interactive sign-in.
      await _google.signOut();
      if (token == null || token.isEmpty) {
        throw const AppFailure('INVALID_GOOGLE_TOKEN');
      }
      return token;
    } on GoogleSignInException catch (exception) {
      if (exception.code == GoogleSignInExceptionCode.canceled) return null;
      throw const AppFailure('GOOGLE_SIGN_IN_UNAVAILABLE');
    }
  }
}
