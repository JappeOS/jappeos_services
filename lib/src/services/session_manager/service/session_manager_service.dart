import 'package:dbus/dbus.dart';

import '../../service.dart';
import '../dbus/session_manager_proxy.dart';
import '../model/session_created_info.dart';
import '../model/session_info.dart';

class SessionManagerService extends Service {
  late final SessionManagerProxy _proxy;

  SessionManagerService({DBusClient? busClient})
    : super(ServiceType.system, client: busClient) {
    _proxy = SessionManagerProxy(client);
  }

  /// Tries to create a session with the specified parameters. Throws on failure.
  Future<SessionCreatedInfo> createSession(String username, String password) =>
      _proxy.createSession(username, password);

  /// Tries to stop a session with the specified ID. Throws on failure.
  Future<void> stopSession([String sessionId = '']) =>
      _proxy.stopSession(sessionId);

  /// Returns the current session ID. Throws if the session is invalid.
  Future<String> getSessionId() => _proxy.getSessionId();

  /// Locks the specified session. Throws on failure.
  Future<void> lockSession(String sessionId) => _proxy.lockSession(sessionId);

  /// Unlocks the specified session using its password. Throws on failure.
  Future<void> unlockSession(String sessionId, String password) =>
      _proxy.unlockSession(sessionId, password);

  /// Confirms that the specified session is locked. Throws on failure.
  /// Call this after receiving a SessionLocked signal to acknowledge that
  /// the session is locked.
  Future<void> confirmSessionLocked(String sessionId, int lockRequestId) =>
      _proxy.confirmSessionLocked(sessionId, lockRequestId);

  /// Queries whether the specified session is currently locked. Throws on failure.
  Future<bool> isSessionLocked(String sessionId) =>
      _proxy.isSessionLocked(sessionId);

  /// Session IDs and request IDs of sessions that become locked after
  /// subscribing; no initial snapshot.
  /// Cancel the subscription when it is no longer needed, before disposal.
  Stream<(String, int)> sessionLocked() => _proxy.sessionLocked();

  /// IDs of sessions that become unlocked after subscribing; no initial snapshot.
  /// Cancel the subscription when it is no longer needed, before disposal.
  Stream<String> sessionUnlocked() => _proxy.sessionUnlocked();

  /// Returns a list of all currently running sessions on the system. Throws on failure and skips invalid items.
  Future<List<SessionInfo>> listSessions() => _proxy.listSessions();
}
