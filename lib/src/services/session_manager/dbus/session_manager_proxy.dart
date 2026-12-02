import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';
import '../model/session_created_info.dart';
import '../model/session_info.dart';

class SessionManagerProxy extends DbusProxy {
  static const interface = 'org.jappeos.Core.SessionManagerService';

  SessionManagerProxy(
    DBusClient client, {
    String serviceName = 'org.jappeos.Core',
  }) : super(
         client,
         DBusObjectPath('/org/jappeos/Core/SessionManagerService'),
         serviceName: serviceName,
       );

  /// Tries to create a session with the specified parameters. Throws on failure.
  Future<SessionCreatedInfo> createSession(
    String username,
    String password,
  ) async {
    final response = await object.callMethod(interface, 'CreateSession', [
      DBusString(username),
      DBusString(password),
    ]);

    return SessionCreatedInfo(
      sessionId: response.returnValues[0].asString(),
      uid: response.returnValues[1].asUint32(),
      seat: response.returnValues[2].asString(),
    );
  }

  /// Tries to stop a session with the specified ID. Throws on failure.
  Future<void> stopSession([String sessionId = ""]) async {
    await object.callMethod(interface, 'StopSession', [DBusString(sessionId)]);
  }

  /// Returns the current session ID. Throws if the session is invalid.
  Future<String> getSessionId() async {
    final reply = await object.callMethod(
      interface,
      'GetSessionID',
      const [],
      replySignature: DBusSignature('s'),
    );
    return reply.returnValues.single.asString();
  }

  Future<void> lockSession(String sessionId) async {
    await object.callMethod(interface, 'LockSession', [
      DBusString(sessionId),
    ], replySignature: DBusSignature(''));
  }

  Future<void> unlockSession(String sessionId, String password) async {
    await object.callMethod(interface, 'UnlockSession', [
      DBusString(sessionId),
      DBusString(password),
    ], replySignature: DBusSignature(''));
  }

  Future<void> confirmSessionLocked(String sessionId, int lockRequestId) async {
    await object.callMethod(interface, 'ConfirmSessionLocked', [
      DBusString(sessionId),
      DBusUint32(lockRequestId),
    ], replySignature: DBusSignature(''));
  }

  Future<bool> isSessionLocked(String sessionId) async {
    final reply = await object.callMethod(interface, 'IsSessionLocked', [
      DBusString(sessionId),
    ], replySignature: DBusSignature('b'));
    return reply.returnValues.single.asBoolean();
  }

  /// Signal: SessionLocked(s).
  Stream<(String, int)> sessionLocked() => signals(
    interface,
    'SessionLocked',
    DBusSignature('su'),
  ).map((signal) => (signal.values[0].asString(), signal.values[1].asUint32()));

  /// Signal: SessionUnlocked(s).
  Stream<String> sessionUnlocked() => signals(
    interface,
    'SessionUnlocked',
    DBusSignature('s'),
  ).map((signal) => signal.values.single.asString());

  /// Returns a list of all currently running sessions on the system. Throws on failure and skips invalid items.
  Future<List<SessionInfo>> listSessions() async {
    final response = await object.callMethod(
      interface,
      'ListSessions',
      const [],
    );

    final array = response.returnValues[0].asArray();
    List<SessionInfo> list = [];
    for (var it in array) {
      final struct = it.asStruct();
      try {
        list.add(
          SessionInfo(
            sessionId: struct[0].asString(),
            username: struct[1].asString(),
            uid: struct[2].asUint32(),
            seat: struct[3].asString(),
            scope: struct[4].asString(),
          ),
        );
      } on Exception {
        continue;
      }
    }

    return list;
  }
}
