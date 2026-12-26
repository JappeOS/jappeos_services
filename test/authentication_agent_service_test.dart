import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jappeos_services/jappeos_services.dart';
import 'package:jappeos_services/src/utils/dbus/signals.dart';

const agent = 'org.jappeos.Authentication1';
const session = '$agent.Session';
const root = '/org/jappeos/Authentication1';

class _Agent extends DBusObject {
  final paths = <DBusObjectPath>[];
  _Agent() : super(DBusObjectPath(root));

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    expect(call.interface, agent);
    expect(call.name, 'GetSessions');
    expect(call.values, isEmpty);
    return DBusMethodSuccessResponse([DBusArray.objectPath(paths)]);
  }
}

class _Session extends DBusObject {
  final String login;
  final calls = <DBusMethodCall>[];
  _Session(int id, this.login) : super(DBusObjectPath('$root/Session/$id'));

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async {
    expect(interface, session);
    return DBusGetAllPropertiesResponse({
      'ActionId': DBusString('example.action'),
      'Message': DBusString('Authorize'),
      'IconName': DBusString('settings'),
      'LoginSessionId': DBusString(login),
      'Details': DBusDict(DBusSignature('s'), DBusSignature('s'), {
        DBusString('key'): DBusString('value'),
      }),
      'Identities': DBusArray(DBusSignature('(ss)'), [
        DBusStruct([DBusString('unix-user:1000'), DBusString('Alice')]),
      ]),
      'State': DBusString('selecting-identity'),
      'SelectedIdentity': DBusString(''),
      'Prompt': DBusString(''),
      'EchoOn': DBusBoolean(false),
      'PromptId': DBusUint64(0),
      'InfoMessage': DBusString(''),
      'ErrorMessage': DBusString(''),
      'AttemptsRemaining': DBusUint32(3),
    });
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    expect(call.interface, session);
    calls.add(call);
    return DBusMethodSuccessResponse([]);
  }
}

Future<void> until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Missing authentication update');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late DBusServer bus;
  late DBusClient server, client;
  late _Agent manager;
  late _Session local;
  late AuthenticationAgentService service;

  setUp(() async {
    bus = DBusServer();
    final address = await bus.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
    server = DBusClient(address);
    client = DBusClient(address);
    manager = _Agent();
    local = _Session(1, 'c1');
    final other = _Session(2, 'c2');
    manager.paths.addAll([local.path, other.path]);
    await server.registerObject(manager);
    await server.registerObject(local);
    await server.registerObject(other);
    await server.requestName(agent);
    service = AuthenticationAgentService(
      busClient: client,
      loginSessionId: 'c1',
    );
    await service.init();
  });

  tearDown(() async {
    service.dispose();
    await dbusSignalBarrier(client);
    await client.close();
    await server.close();
    await bus.close();
  });

  test(
    'routes prompts by login and answers only the displayed prompt',
    () async {
      final initial = service.sessions.single;
      expect(initial.path, local.path);
      expect(initial.details, {'key': 'value'});
      expect(initial.identities.single.displayName, 'Alice');
      await expectLater(service.respond(initial, 'early'), throwsStateError);
      await service.selectIdentity(initial, initial.identities.single.identity);
      expect(local.calls.single.name, 'SelectIdentity');
      expect(local.calls.single.values, [DBusString('unix-user:1000')]);
      await local.emitPropertiesChanged(
        session,
        changedProperties: {
          'State': DBusString('waiting-for-response'),
          'PromptId': DBusUint64(0x100000001),
          'Prompt': DBusString('Password'),
        },
      );
      await until(
        () =>
            service.sessions.single.state ==
            AuthenticationState.waitingForResponse,
      );
      final prompt = service.sessions.single;
      expect(prompt.echoOn, isFalse);
      await expectLater(service.respond(prompt, 'a\nb'), throwsArgumentError);
      await expectLater(
        service.respond(prompt, 'é' * 2048),
        throwsArgumentError,
      );
      await local.emitPropertiesChanged(
        session,
        changedProperties: {'PromptId': DBusUint64(0x100000002)},
      );
      await until(() => service.sessions.single.promptId != prompt.promptId);
      await expectLater(service.respond(prompt, 'stale'), throwsStateError);
      final current = service.sessions.single;
      final result = service.completed(current).first;
      await dbusSignalBarrier(client);
      await service.respond(current, 'answer');
      expect(local.calls.length, 2);
      expect(local.calls.last.name, 'Respond');
      expect(local.calls.last.values, [
        DBusUint64(0x100000002),
        DBusString('answer'),
      ]);
      await local.emitSignal(session, 'Completed', [DBusString('succeeded')]);
      await manager.emitSignal(agent, 'SessionRemoved', [local.path]);
      expect(
        await result.timeout(const Duration(seconds: 2)),
        AuthenticationState.succeeded,
      );
      await until(() => service.sessions.isEmpty);
    },
  );

  test('rejects old snapshots when a path is reused', () async {
    final old = service.sessions.single;
    await manager.emitSignal(agent, 'SessionRemoved', [local.path]);
    await until(() => service.sessions.isEmpty);
    await manager.emitSignal(agent, 'SessionAdded', [local.path]);
    await until(() => service.sessions.isNotEmpty);
    await expectLater(service.cancel(old), throwsStateError);
    await service.cancel(service.sessions.single);
    expect(local.calls.single.name, 'Cancel');
    expect(local.calls.single.values, isEmpty);
  });
}
