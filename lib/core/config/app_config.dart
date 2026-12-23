import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static Uri apiBaseUrl() {
    const configured = String.fromEnvironment('API_BASE_URL');
    final allowHttp =
        kDebugMode && defaultTargetPlatform == TargetPlatform.android;
    final uri = Uri.tryParse(
      configured.isEmpty && allowHttp ? 'http://10.0.2.2:5091' : configured,
    );
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && !(allowHttp && uri.scheme == 'http'))) {
      throw const FormatException('API_BASE_URL');
    }
    return uri;
  }
}
