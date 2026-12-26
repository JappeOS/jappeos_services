import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';
import 'authentication_agent_proxy.dart';

class AuthenticationSessionProxy extends DbusProxy {
  static const interface = 'org.jappeos.Authentication1.Session';
  
  static const kActionId = 'ActionId';
  static const kMessage = 'Message';
  static const kIconName = 'IconName';
  static const kLoginSessionId = 'LoginSessionId';
  static const kDetails = 'Details';
  static const kIdentities = 'Identities';
  static const kState = 'State';
  static const kSelectedIdentity = 'SelectedIdentity';
  static const kPrompt = 'Prompt';
  static const kEchoOn = 'EchoOn';
  static const kPromptId = 'PromptId';
  static const kInfoMessage = 'InfoMessage';
  static const kErrorMessage = 'ErrorMessage';
  static const kAttemptsRemaining = 'AttemptsRemaining';

  AuthenticationSessionProxy(
    super.client,
    super.path, {
    super.serviceName = AuthenticationAgentProxy.interface,
  });

  Future<Map<String, DBusValue>> getProperties() =>
      object.getAllProperties(interface);

  Future<void> selectIdentity(String identity) async {
    await object.callMethod(interface, 'SelectIdentity', [
      DBusString(identity),
    ], replySignature: DBusSignature(''));
  }

  Future<void> respond(int promptId, String response) async {
    await object.callMethod(interface, 'Respond', [
      DBusUint64(promptId),
      DBusString(response),
    ], replySignature: DBusSignature(''));
  }

  Future<void> cancel() async {
    await object.callMethod(
      interface,
      'Cancel',
      const [],
      replySignature: DBusSignature(''),
    );
  }

  Stream<String> completed() => signals(
    interface,
    'Completed',
    DBusSignature('s'),
  ).map((signal) => signal.values.single.asString());
}
