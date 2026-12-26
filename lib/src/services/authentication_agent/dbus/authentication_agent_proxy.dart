import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';

class AuthenticationAgentProxy extends DbusProxy {
  static const interface = 'org.jappeos.Authentication1';

  AuthenticationAgentProxy(DBusClient client, {String serviceName = interface})
    : super(
        client,
        DBusObjectPath('/org/jappeos/Authentication1'),
        serviceName: serviceName,
      );

  Future<List<DBusObjectPath>> getSessions() async {
    final reply = await object.callMethod(
      interface,
      'GetSessions',
      const [],
      replySignature: DBusSignature('ao'),
    );
    return reply.returnValues.single.asObjectPathArray().toList();
  }

  Stream<DBusObjectPath> sessionAdded() =>
      objectPathSignals(interface, 'SessionAdded');
  Stream<DBusObjectPath> sessionRemoved() =>
      objectPathSignals(interface, 'SessionRemoved');
}
