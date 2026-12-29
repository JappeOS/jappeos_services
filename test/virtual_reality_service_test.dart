import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jappeos_services/jappeos_services.dart';
import 'package:jappeos_services/src/utils/dbus/signals.dart';

const interface = 'org.jappeos.VirtualReality1';

class _VirtualReality extends DBusObject {
  final calls = <DBusMethodCall>[];
  String? disconnectError;

  _VirtualReality() : super(DBusObjectPath('/org/jappeos/VirtualReality1'));

  @override
  Future<DBusMethodResponse> getAllProperties(String name) async {
    expect(name, interface);
    return DBusGetAllPropertiesResponse({
      'BackendAvailable': DBusBoolean(true),
      'BackendRunning': DBusBoolean(true),
      'HeadsetConnected': DBusBoolean(true),
      'SessionRunning': DBusBoolean(false),
      'PairingEnabled': DBusBoolean(false),
      'HeadsetName': DBusString('Headset'),
      'PairedDevices': DBusArray(DBusSignature('(ssx)'), [
        DBusStruct([
          DBusString('First'),
          DBusString('key1'),
          DBusInt64(2200000000),
        ]),
        DBusStruct([DBusString('Second'), DBusString('key2'), DBusInt64(0)]),
      ]),
      'SupportedRefreshRates': DBusArray.double([72, 89.9]),
      'HandTrackingSupported': DBusBoolean(true),
      'EyeTrackingSupported': DBusBoolean(false),
      'FaceTrackingSupported': DBusBoolean(true),
    });
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    expect(call.interface, interface);
    calls.add(call);
    if (call.name == 'Disconnect' && disconnectError != null) {
      return DBusMethodErrorResponse(disconnectError!);
    }
    return DBusMethodSuccessResponse(
      call.name == 'EnablePairing' ? [DBusString('0123')] : [],
    );
  }
}

void main() {
  late DBusServer bus;
  late DBusClient server, client;
  late _VirtualReality remote;
  late VirtualRealityService service;

  setUp(() async {
    bus = DBusServer();
    final address = await bus.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
    server = DBusClient(address);
    client = DBusClient(address);
    remote = _VirtualReality();
    await server.registerObject(remote);
    await server.requestName(interface);
    service = VirtualRealityService(busClient: client);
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
    'loads devices and preserves unchanged properties across updates',
    () async {
      expect(service.backendAvailable, isTrue);
      expect(service.backendRunning, isTrue);
      expect(service.headsetConnected, isTrue);
      expect(service.sessionRunning, isFalse);
      expect(service.handTrackingSupported, isTrue);
      expect(service.eyeTrackingSupported, isFalse);
      expect(service.faceTrackingSupported, isTrue);
      expect(service.supportedRefreshRates, [72, 89.9]);
      expect(service.pairedDevices.first.name, 'First');
      expect(
        service.pairedDevices.first.lastConnected?.millisecondsSinceEpoch,
        2200000000000,
      );
      expect(service.pairedDevices.last.lastConnected, isNull);
      expect(service.pairingEnabled, isFalse);
      var notified = false;
      service.addListener(() => notified = service.pairingEnabled);
      await remote.emitPropertiesChanged(
        interface,
        changedProperties: {'PairingEnabled': DBusBoolean(true)},
      );
      await dbusSignalBarrier(client);
      expect(notified, isTrue);
      expect(service.headsetName, 'Headset');
      expect(service.pairedDevices, hasLength(2));
    },
  );

  test(
    'sends typed commands and preserves leading zeroes in the PIN',
    () async {
      await service.setState(true);
      expect(await service.enablePairing(30), '0123');
      await service.disablePairing();
      await service.disconnectDevice();
      await service.renameDevice(service.pairedDevices.first, 'New');
      await service.forgetDevice(service.pairedDevices.last);
      expect(remote.calls.map((call) => call.name), [
        'SetState',
        'EnablePairing',
        'DisablePairing',
        'Disconnect',
        'RenameDevice',
        'ForgetDevice',
      ]);
      expect(remote.calls.map((call) => call.values), [
        [DBusBoolean(true)],
        [DBusInt32(30)],
        [],
        [],
        [DBusString('key1'), DBusString('New')],
        [DBusString('key2')],
      ]);
    },
  );

  test('uses DisconnectDevice only when Disconnect is unknown', () async {
    remote.disconnectError = 'org.freedesktop.DBus.Error.UnknownMethod';
    await service.disconnectDevice();
    remote.disconnectError = 'org.freedesktop.DBus.Error.AccessDenied';
    await expectLater(
      service.disconnectDevice(),
      throwsA(isA<DBusMethodResponseException>()),
    );
    expect(remote.calls.map((call) => call.name), [
      'Disconnect',
      'DisconnectDevice',
      'Disconnect',
    ]);
  });

  test('forwards backend errors', () async {
    final error = service.backendError().first;
    await dbusSignalBarrier(client);
    await remote.emitSignal(interface, 'BackendError', [
      DBusString('Unavailable'),
    ]);
    expect(await error.timeout(const Duration(seconds: 2)), 'Unavailable');
  });
}
