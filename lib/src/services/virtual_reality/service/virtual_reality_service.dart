import 'package:dbus/dbus.dart';
import 'package:logging/logging.dart';

import '../../../logger.dart';
import '../../../utils/dbus/property_watcher.dart';
import '../../service.dart';
import '../dbus/virtual_reality_proxy.dart';
import '../model/paired_device.dart';

class VirtualRealityService extends Service {
  final Logger log = createLogger('VirtualRealityService');
  late final VirtualRealityProxy _proxy;
  late final DbusPropertyWatcher _properties;

  bool _backendAvailable = false;
  bool _backendRunning = false;
  bool _headsetConnected = false;
  bool _sessionRunning = false;
  bool _pairingEnabled = false;
  String _pairingPin = '';
  String _headsetName = '';
  List<PairedDevice> _pairedDevices = const [];
  List<double> _supportedRefreshRates = const [];
  bool _handTrackingSupported = false;
  bool _eyeTrackingSupported = false;
  bool _faceTrackingSupported = false;

  VirtualRealityService({DBusClient? busClient})
    : super(ServiceType.session, client: busClient) {
    _proxy = VirtualRealityProxy(client);
    _properties = DbusPropertyWatcher(
      object: _proxy.object,
      interface: VirtualRealityProxy.interface,
      onChanged: _applyProperties,
      onUnavailable: () => _applyProperties(const {}),
      onError:
          (error, stack) =>
              log.severe('Virtual reality watch failed', error, stack),
    );
    initializeResources([_properties.resource]);
  }

  bool get backendAvailable => _backendAvailable;
  bool get backendRunning => _backendRunning;
  bool get headsetConnected => _headsetConnected;
  bool get sessionRunning => _sessionRunning;
  bool get pairingEnabled => _pairingEnabled;
  String get pairingPin => _pairingPin;
  String get headsetName => _headsetName;
  List<PairedDevice> get pairedDevices => _pairedDevices;
  List<double> get supportedRefreshRates => _supportedRefreshRates;
  bool get handTrackingSupported => _handTrackingSupported;
  bool get eyeTrackingSupported => _eyeTrackingSupported;
  bool get faceTrackingSupported => _faceTrackingSupported;

  @override
  void dispose() {
    _properties.dispose();
    super.dispose();
  }

  Future<void> setState(bool state) => _proxy.setState(state);

  /// Enables pairing for the given number of seconds and returns the PIN.
  Future<String> enablePairing(int timeoutSecs) =>
      _proxy.enablePairing(timeoutSecs);

  Future<void> disablePairing() => _proxy.disablePairing();

  Future<void> disconnectDevice() => _proxy.disconnectDevice();

  Future<void> forgetDevice(PairedDevice device) =>
      _proxy.forgetDevice(device.publicKey);

  Future<void> renameDevice(PairedDevice device, String name) =>
      _proxy.renameDevice(device.publicKey, name);

  Stream<String> backendError() => _proxy.backendError();

  void _applyProperties(Map<String, DBusValue> properties) {
    _backendAvailable =
        properties[VirtualRealityProxy.kBackendAvailable]?.asBoolean() ?? false;
    _backendRunning =
        properties[VirtualRealityProxy.kBackendRunning]?.asBoolean() ?? false;
    _headsetConnected =
        properties[VirtualRealityProxy.kHeadsetConnected]?.asBoolean() ?? false;
    _sessionRunning =
        properties[VirtualRealityProxy.kSessionRunning]?.asBoolean() ?? false;
    _pairingEnabled =
        properties[VirtualRealityProxy.kPairingEnabled]?.asBoolean() ?? false;
    _pairingPin =
        properties[VirtualRealityProxy.kPairingPin]?.asString() ?? '';
    _headsetName =
        properties[VirtualRealityProxy.kHeadsetName]?.asString() ?? '';

    _handTrackingSupported =
        properties[VirtualRealityProxy.kHandTrackingSupported]?.asBoolean() ??
        false;
    _eyeTrackingSupported =
        properties[VirtualRealityProxy.kEyeTrackingSupported]?.asBoolean() ??
        false;
    _faceTrackingSupported =
        properties[VirtualRealityProxy.kFaceTrackingSupported]?.asBoolean() ??
        false;
    _pairedDevices = List.unmodifiable(
      properties[VirtualRealityProxy.kPairedDevices]?.asArray().map((value) {
            final fields = value.asStruct();
            final seconds = fields[2].asInt64();
            return PairedDevice(
              name: fields[0].asString(),
              publicKey: fields[1].asString(),
              lastConnected:
                  seconds == 0
                      ? null
                      : DateTime.fromMillisecondsSinceEpoch(
                        seconds * 1000,
                        isUtc: true,
                      ),
            );
          }) ??
          const <PairedDevice>[],
    );
    _supportedRefreshRates = List.unmodifiable(
      properties[VirtualRealityProxy.kSupportedRefreshRates]?.asDoubleArray() ??
          const <double>[],
    );
    notifyListeners();
  }
}
