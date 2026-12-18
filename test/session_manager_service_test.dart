import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jappeos_services/jappeos_services.dart';
import 'package:jappeos_services/src/utils/dbus/signals.dart';

const sessionInterface = 'org.jappeos.Core.SessionManagerService';

class SessionManagerObject extends DBusObject {
  final calls = <DBusMethodCall>[];
  bool locked = false;
  String? failure;

  SessionManagerObject()
    : super(DBusObjectPath('/org/jappeos/Core/SessionManagerService'));

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    calls.add(call);
    expect(call.interface, sessionInterface);
    if (failure != null) return DBusMethodErrorResponse(failure!);
    switch (call.name) {
      case 'CreateSession':
        expect(call.values, [DBusString('user'), DBusString('password')]);
        return DBusMethodSuccessResponse([
          DBusString('session-1'),
          DBusUint32(1000),
          DBusString('seat0'),
        ]);
      case 'GetSessionID':
        expect(call.values, isEmpty);
        return DBusMethodSuccessResponse([DBusString('session-1')]);
      case 'LockSession':
        expect(call.values, [DBusString('session-1')]);
        locked = true;
        await emitSignal(sessionInterface, 'SessionLocked', call.values);
        return DBusMethodSuccessResponse([]);
      case 'UnlockSession':
        expect(call.values, [DBusString('session-1'), DBusString('password')]);
        locked = false;
        await emitSignal(sessionInterface, 'SessionUnlocked', [call.values[0]]);
        return DBusMethodSuccessResponse([]);
      case 'IsSessionLocked':
        expect(call.values, [DBusString('session-1')]);
        return DBusMethodSuccessResponse([DBusBoolean(locked)]);
      default:
        return DBusMethodErrorResponse(
          'org.freedesktop.DBus.Error.UnknownMethod',
        );
    }
  }
}

void main() {
  late DBusServer bus;
  late DBusClient server;
  late DBusClient client;
  late SessionManagerObject object;
  late SessionManagerService service;

  setUp(() async {
    bus = DBusServer();
    final address = await bus.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
    server = DBusClient(address);
    client = DBusClient(address);
    object = SessionManagerObject();
    await server.registerObject(object);
    await server.requestName('org.jappeos.Core');
    service = SessionManagerService(busClient: client);
  });

  tearDown(() async {
    service.dispose();
    await client.close();
    await server.close();
    await bus.close();
  });

  test('createSession propagates a failed login and allows retry', () async {
    object.failure = 'org.freedesktop.DBus.Error.AuthFailed';
    await expectLater(
      service.createSession('user', 'wrong'),
      throwsA(isA<DBusMethodResponseException>()),
    );
    expect(object.calls.single.name, 'CreateSession');

    object.failure = null;
    final session = await service.createSession('user', 'password');
    expect(session.sessionId, 'session-1');
    expect(session.uid, 1000);
    expect(session.seat, 'seat0');
  });

  test('gets the current session ID without arguments', () async {
    expect(await service.getSessionId(), 'session-1');
    expect(object.calls.single.name, 'GetSessionID');
  });

  test('current session lookup propagates invalid session errors', () async {
    object.failure = 'org.freedesktop.DBus.Error.Failed';
    await expectLater(
      service.getSessionId(),
      throwsA(isA<DBusMethodResponseException>()),
    );
  });

  test('locking methods use the wire contract and query fresh state', () async {
    expect(await service.isSessionLocked('session-1'), isFalse);
    await service.lockSession('session-1');
    expect(await service.isSessionLocked('session-1'), isTrue);
    await service.unlockSession('session-1', 'password');
    expect(await service.isSessionLocked('session-1'), isFalse);
    expect(object.calls.map((call) => call.name), [
      'IsSessionLocked',
      'LockSession',
      'IsSessionLocked',
      'UnlockSession',
      'IsSessionLocked',
    ]);
  });

  test('locking methods propagate server errors', () async {
    object.failure = 'org.freedesktop.DBus.Error.AccessDenied';
    for (final action in <Future<dynamic> Function()>[
      () => service.lockSession('session-1'),
      () => service.unlockSession('session-1', 'wrong-password'),
      () => service.isSessionLocked('session-1'),
    ]) {
      await expectLater(action(), throwsA(isA<DBusMethodResponseException>()));
    }
    expect(object.locked, isFalse);
  });

  test('signals report session IDs and filter unrelated events', () async {
    final locked = StreamIterator(service.sessionLocked());
    final unlocked = StreamIterator(service.sessionUnlocked());
    try {
      final nextLocked = locked.moveNext();
      final nextUnlocked = unlocked.moveNext();
      await dbusSignalBarrier(client);
      await object.emitSignal('org.jappeos.Unrelated', 'SessionLocked', [
        DBusString('unrelated'),
      ]);
      await object.emitSignal(sessionInterface, 'OtherSignal', [
        DBusString('unrelated'),
      ]);
      await service.lockSession('session-1');
      expect(await nextLocked.timeout(const Duration(seconds: 2)), isTrue);
      expect(locked.current, 'session-1');
      await service.unlockSession('session-1', 'password');
      expect(await nextUnlocked.timeout(const Duration(seconds: 2)), isTrue);
      expect(unlocked.current, 'session-1');
    } finally {
      await locked.cancel();
      await unlocked.cancel();
    }
  });
}
