import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';

class VirtualRealityProxy extends DbusProxy {
  static const interface = 'org.jappeos.VirtualReality1';

  static const kBackendAvailable = 'BackendAvailable';
  static const kBackendRunning = 'BackendRunning';
  static const kHeadsetConnected = 'HeadsetConnected';
  static const kSessionRunning = 'SessionRunning';
  static const kPairingEnabled = 'PairingEnabled';
  static const kPairingPin = 'PairingPin';
  static const kHeadsetName = 'HeadsetName';
  static const kPairedDevices = 'PairedDevices';
  static const kSupportedRefreshRates = 'SupportedRefreshRates';
  static const kHandTrackingSupported = 'HandTrackingSupported';
  static const kEyeTrackingSupported = 'EyeTrackingSupported';
  static const kFaceTrackingSupported = 'FaceTrackingSupported';

  VirtualRealityProxy(DBusClient client, {String serviceName = interface})
    : super(
        client,
        DBusObjectPath('/org/jappeos/VirtualReality1'),
        serviceName: serviceName,
      );

  Future<void> _call(String method, List<DBusValue> arguments) async {
    await object.callMethod(
      interface,
      method,
      arguments,
      replySignature: DBusSignature(''),
    );
  }

  Future<void> setState(bool state) => _call('SetState', [DBusBoolean(state)]);

  Future<String> enablePairing(int timeoutSecs) async {
    final reply = await object.callMethod(interface, 'EnablePairing', [
      DBusInt32(timeoutSecs),
    ], replySignature: DBusSignature('s'));
    return reply.returnValues.single.asString();
  }

  Future<void> disablePairing() => _call('DisablePairing', const []);

  Future<void> disconnectDevice() => _call('DisconnectDevice', const []);

  Future<void> forgetDevice(String deviceId) =>
      _call('ForgetDevice', [DBusString(deviceId)]);

  Future<void> renameDevice(String deviceId, String name) =>
      _call('RenameDevice', [DBusString(deviceId), DBusString(name)]);

  Stream<String> backendError() => signals(
    interface,
    'BackendError',
    DBusSignature('s'),
  ).map((signal) => signal.values.single.asString());
}
