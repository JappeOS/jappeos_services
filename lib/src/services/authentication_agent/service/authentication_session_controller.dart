import 'dart:convert';

import 'package:dbus/dbus.dart';

import '../../../utils/dbus/object_controller.dart';
import '../dbus/authentication_session_proxy.dart';
import '../model/authentication_session.dart';

class AuthenticationSessionController
    extends DbusObjectController<AuthenticationSession> {
  final AuthenticationSessionProxy _proxy;

  AuthenticationSessionController(
    super.client,
    super.path, {
    required super.serviceName,
  }) : _proxy = AuthenticationSessionProxy(
         client,
         path,
         serviceName: serviceName,
       );

  @override
  String get interfaceName => AuthenticationSessionProxy.interface;

  @override
  Future<AuthenticationSession> loadInitial() async {
    final properties = await _proxy.getProperties();
    final details = properties[AuthenticationSessionProxy.kDetails]!.asDict();
    final identities =
        properties[AuthenticationSessionProxy.kIdentities]!.asArray();
    return AuthenticationSession(
      path: path,
      actionId: properties[AuthenticationSessionProxy.kActionId]!.asString(),
      message: properties[AuthenticationSessionProxy.kMessage]!.asString(),
      iconName: properties[AuthenticationSessionProxy.kIconName]!.asString(),
      loginSessionId:
          properties[AuthenticationSessionProxy.kLoginSessionId]!.asString(),
      details: Map.unmodifiable(
        details.map((key, value) => MapEntry(key.asString(), value.asString())),
      ),
      identities: List.unmodifiable(
        identities.map((value) {
          final pair = value.asStruct();
          return AuthenticationIdentity(
            identity: pair[0].asString(),
            displayName: pair[1].asString(),
          );
        }),
      ),
      state: _state(properties[AuthenticationSessionProxy.kState]!.asString()),
      selectedIdentity:
          properties[AuthenticationSessionProxy.kSelectedIdentity]!.asString(),
      prompt: properties[AuthenticationSessionProxy.kPrompt]!.asString(),
      echoOn: properties[AuthenticationSessionProxy.kEchoOn]!.asBoolean(),
      promptId: properties[AuthenticationSessionProxy.kPromptId]!.asUint64(),
      infoMessage:
          properties[AuthenticationSessionProxy.kInfoMessage]!.asString(),
      errorMessage:
          properties[AuthenticationSessionProxy.kErrorMessage]!.asString(),
      attemptsRemaining:
          properties[AuthenticationSessionProxy.kAttemptsRemaining]!.asUint32(),
    );
  }

  @override
  AuthenticationSession applyChanges(
    AuthenticationSession current,
    Map<String, DBusValue> properties,
  ) => current.copyWith(
    state:
        properties[AuthenticationSessionProxy.kState] == null
            ? null
            : _state(properties[AuthenticationSessionProxy.kState]!.asString()),
    selectedIdentity:
        properties[AuthenticationSessionProxy.kSelectedIdentity]?.asString(),
    prompt: properties[AuthenticationSessionProxy.kPrompt]?.asString(),
    echoOn: properties[AuthenticationSessionProxy.kEchoOn]?.asBoolean(),
    promptId: properties[AuthenticationSessionProxy.kPromptId]?.asUint64(),
    infoMessage:
        properties[AuthenticationSessionProxy.kInfoMessage]?.asString(),
    errorMessage:
        properties[AuthenticationSessionProxy.kErrorMessage]?.asString(),
    attemptsRemaining:
        properties[AuthenticationSessionProxy.kAttemptsRemaining]?.asUint32(),
  );

  static AuthenticationState _state(String value) => switch (value) {
    'selecting-identity' => AuthenticationState.selectingIdentity,
    'authenticating' => AuthenticationState.authenticating,
    'waiting-for-response' => AuthenticationState.waitingForResponse,
    'succeeded' => AuthenticationState.succeeded,
    'failed' => AuthenticationState.failed,
    'cancelled' => AuthenticationState.cancelled,
    _ => AuthenticationState.unknown,
  };

  Future<void> selectIdentity(String identity) =>
      _proxy.selectIdentity(identity);

  Future<void> respond(int promptId, String response) async {
    if (current?.state != AuthenticationState.waitingForResponse ||
        current?.promptId != promptId) {
      throw StateError('Authentication prompt is no longer current');
    }
    if (response.contains('\n') ||
        response.contains('\x00') ||
        utf8.encode(response).length > 4095) {
      throw ArgumentError(
        'Expected one response line of at most 4095 UTF-8 bytes',
      );
    }
    await _proxy.respond(promptId, response);
  }

  Future<void> cancel() => _proxy.cancel();

  Stream<AuthenticationState> completed() =>
      _proxy.completed().map(_state).take(1);
}
