import 'package:flutter_test/flutter_test.dart';
import 'package:jappeos_services/jappeos_services.dart';
import 'package:jappeos_services/src/services/network_manager/service/network_device_controller.dart'
    show wifiConnectionFailure;

void main() {
  test('only credential failures prompt for a password', () {
    for (final reason in ['noSecrets', 'loginFailed']) {
      expect(wifiConnectionFailure(reason, ''), isA<WifiAuthException>());
    }
    for (final reason in [
      'connectTimeout',
      'ipConfigInvalid',
      'deviceRemoved',
    ]) {
      final failure = wifiConnectionFailure(
        reason,
        'Connection activation failed',
      );
      expect(failure, isA<WifiConnectException>());
      expect(
        (failure as WifiConnectException).message,
        isNot('Connection activation failed'),
      );
    }
  });

  test('activation rejection preserves the service explanation', () {
    final failure = wifiConnectionFailure('activationStartFailed', 'Radio off');
    expect((failure as WifiConnectException).message, 'Radio off');
  });
}
