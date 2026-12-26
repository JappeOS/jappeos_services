import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:logging/logging.dart';

import '../../../logger.dart';
import '../../../utils/dbus/object_collection.dart';
import '../../service.dart';
import '../dbus/authentication_agent_proxy.dart';
import '../model/authentication_session.dart';
import 'authentication_session_controller.dart';

class AuthenticationAgentService extends Service {
  final Logger log = createLogger('AuthenticationAgentService');
  final String? loginSessionId;
  late final DbusObjectCollection<
    AuthenticationSession,
    AuthenticationSessionController
  >
  _collection;

  /// Defaults to XDG_SESSION_ID. No prompts are exposed without a login ID.
  AuthenticationAgentService({DBusClient? busClient, String? loginSessionId})
    : loginSessionId = loginSessionId ?? Platform.environment['XDG_SESSION_ID'],
      super(ServiceType.session, client: busClient) {
    final proxy = AuthenticationAgentProxy(client);
    _collection = DbusObjectCollection(
      object: proxy.object,
      interface: AuthenticationAgentProxy.interface,
      addedSignal: 'SessionAdded',
      removedSignal: 'SessionRemoved',
      enumerate:
          (object) =>
              AuthenticationAgentProxy(
                client,
                serviceName: object.name,
              ).getSessions(),
      createController:
          (path, owner) =>
              AuthenticationSessionController(client, path, serviceName: owner),
      onChanged: notifyListeners,
      onError:
          (error, stack) =>
              log.severe('Authentication session watch failed', error, stack),
    );
    initializeResources([_collection.resource]);
  }

  List<AuthenticationSession> get sessions =>
      _collection.values.where(_matchesLogin).toList(growable: false);

  bool _matchesLogin(AuthenticationSession session) =>
      session.loginSessionId.isNotEmpty &&
      session.loginSessionId == loginSessionId;

  AuthenticationSessionController _controller(AuthenticationSession session) {
    final controller = _collection.controller(session.path);
    // Paths and prompt IDs can be reused after the agent restarts.
    if (controller == null ||
        !identical(controller.current, session) ||
        !_matchesLogin(session)) {
      throw StateError('Authentication session is no longer current');
    }
    return controller;
  }

  Future<void> selectIdentity(
    AuthenticationSession session,
    String identity,
  ) async => _controller(session).selectIdentity(identity);

  /// Answers the prompt shown in this snapshot. Obtain a fresh session after updates.
  Future<void> respond(AuthenticationSession session, String response) async =>
      _controller(session).respond(session.promptId, response);

  Future<void> cancel(AuthenticationSession session) async =>
      _controller(session).cancel();

  /// Subscribe before answering. Cancel the subscription if the session disappears.
  Stream<AuthenticationState> completed(AuthenticationSession session) =>
      _controller(session).completed();

  @override
  void dispose() {
    _collection.dispose();
    super.dispose();
  }
}
