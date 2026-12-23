import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/core/storage/session_store.dart';
import 'package:petcare_mobile/shared/models/current_user.dart';

typedef SessionGrant = ({String token, Duration expiresIn, String userId});

class SessionManager extends ChangeNotifier implements SessionAccess {
  SessionManager(this._store, this._loadUser, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SessionStore _store;
  final Future<CurrentUser> Function(String accessToken) _loadUser;
  final DateTime Function() _now;
  StoredSession? _session;
  CurrentUser? _user;
  Timer? _expiryTimer;
  Future<void>? _clearing;
  bool _disposed = false;
  bool _busy = false;
  bool _opening = false;
  bool _ready = false;
  bool _clearPending = false;
  AppFailure? _failure;
  AppFailure? _notice;

  bool get busy => _busy;
  bool get ready => _ready;
  bool get clearPending => _clearPending;
  CurrentUser? get user => _user;
  AppFailure? get failure => _failure;
  AppFailure? get notice => _notice;
  bool get canAuthenticate =>
      _ready &&
      !_clearPending &&
      !_busy &&
      !_opening &&
      _session == null &&
      !_disposed;

  @override
  UserRole? get role => _user?.identity.role;

  Future<void> restore() => _transition(() async {
    if (_ready || _clearPending) return;
    final saved = await _store.read();
    if (saved != null) {
      try {
        _checkExpiry(saved);
        final profile = _validated(await _loadUser(saved.accessToken));
        _checkExpiry(saved);
        _activate(saved, profile);
      } on AppFailure catch (error) {
        if (!error.invalidSession) rethrow;
        await _clearSession(_sessionNotice(error));
      }
    }
    _ready = true;
  });

  Future<void> open(Future<SessionGrant?> Function() authenticate) async {
    if (!canAuthenticate) return;
    _opening = true;
    _notice = null;
    try {
      final startedAt = _now();
      final grant = await authenticate();
      if (grant == null || _disposed) return;
      final session = StoredSession(
        grant.token,
        startedAt.add(grant.expiresIn),
      );
      final profile = _validated(await _loadUser(session.accessToken));
      if (profile.identity.id != grant.userId) {
        throw const AppFailure('INVALID_RESPONSE');
      }
      _checkExpiry(session);
      if (_disposed) return;
      await _store.write(session);
      _activate(session, profile);
    } finally {
      _opening = false;
      _notify();
    }
  }

  @override
  Future<AuthenticatedResult<T>> runAuthenticated<T>(
    Future<T> Function(String accessToken) action,
  ) => _runAuthenticated((session) async => action(session.accessToken));

  Future<AuthenticatedResult<CurrentUser>> updateUser(
    Future<CurrentUser> Function(String) action,
  ) => _runAuthenticated((session) async {
    final profile = _validated(await action(session.accessToken));
    if (_isCurrent(session)) {
      _checkExpiry(session);
      if (_user?.identity.id != profile.identity.id) {
        throw const AppFailure('INVALID_RESPONSE');
      }
      _user = profile;
      _notify();
    }
    return profile;
  });

  Future<AuthenticatedResult<CurrentUser>> refreshUser() =>
      updateUser(_loadUser);

  Future<AppFailure?> endAfterPasswordChange(
    Future<void> Function(String) changePassword,
  ) async {
    final result = await _runAuthenticated((session) async {
      await changePassword(session.accessToken);
      if (_isCurrent(session)) {
        await _invalidate(const AppFailure('PASSWORD_CHANGED'));
      }
    }, allowRequiredChange: true);
    return result.failure;
  }

  Future<AuthenticatedResult<T>> _runAuthenticated<T>(
    Future<T> Function(StoredSession) action, {
    bool allowRequiredChange = false,
  }) async {
    final session = _session;
    if (session == null ||
        _disposed ||
        (!allowRequiredChange && _user?.identity.mustChangePassword != false)) {
      return (data: null, failure: null);
    }
    try {
      _checkExpiry(session);
      final data = await action(session);
      if (!_isCurrent(session)) return (data: null, failure: null);
      _checkExpiry(session);
      return (data: data, failure: null);
    } on AppFailure catch (failure) {
      if (!_isCurrent(session)) return (data: null, failure: null);
      if (failure.invalidSession) {
        await _invalidate(_sessionNotice(failure));
        return (data: null, failure: null);
      }
      return (data: null, failure: failure);
    }
  }

  Future<void> logout() => _transition(() => _clearSession(null));
  Future<void> retryClear() => _transition(() => _clearSession(_notice));

  Future<void> _invalidate(AppFailure notice) async {
    try {
      await _clearSession(notice);
    } on AppFailure catch (failure) {
      _failure = failure;
      _notify();
    }
  }

  CurrentUser _validated(CurrentUser profile) {
    if (profile.status != AccountStatus.active) {
      throw const AppFailure('ACCOUNT_LOCKED');
    }
    if (profile.emailVerifiedAt == null) {
      throw const AppFailure('EMAIL_NOT_VERIFIED');
    }
    return profile;
  }

  AppFailure _sessionNotice(AppFailure error) =>
      error.code == 'ACCOUNT_LOCKED' || error.code == 'EMAIL_NOT_VERIFIED'
      ? error
      : const AppFailure('SESSION_EXPIRED');

  bool _isCurrent(StoredSession session) =>
      !_disposed && identical(_session, session);

  void _checkExpiry(StoredSession session) {
    if (!session.expiresAt.isAfter(_now())) {
      throw const AppFailure('SESSION_EXPIRED');
    }
  }

  void _activate(StoredSession session, CurrentUser profile) {
    if (_disposed) return;
    _session = session;
    _user = profile;
    _expiryTimer?.cancel();
    _expiryTimer = Timer(session.expiresAt.difference(_now()), () {
      if (_isCurrent(session)) {
        unawaited(_invalidate(const AppFailure('SESSION_EXPIRED')));
      }
    });
  }

  Future<void> _clearSession(AppFailure? notice) =>
      _clearing ??= _eraseSession(notice).whenComplete(() => _clearing = null);

  Future<void> _eraseSession(AppFailure? notice) async {
    _notice = notice;
    _expiryTimer?.cancel();
    _session = null;
    _user = null;
    _clearPending = true;
    _notify();
    await _store.clear();
    _clearPending = false;
    _ready = true;
    _failure = null;
    _notify();
  }

  Future<void> _transition(Future<void> Function() action) async {
    if (_busy || _opening || _disposed) return;
    _busy = true;
    _failure = null;
    _notify();
    try {
      await action();
    } on AppFailure catch (failure) {
      _failure = failure;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    super.dispose();
  }
}
