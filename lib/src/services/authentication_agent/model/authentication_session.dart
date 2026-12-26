import 'package:dbus/dbus.dart';

enum AuthenticationState {
  selectingIdentity,
  authenticating,
  waitingForResponse,
  succeeded,
  failed,
  cancelled,
  unknown,
}

class AuthenticationIdentity {
  final String identity;
  final String displayName;

  const AuthenticationIdentity({
    required this.identity,
    required this.displayName,
  });
}

/// Display agent-provided strings as plain text. Mask responses unless [echoOn] is true.
class AuthenticationSession {
  final DBusObjectPath path;
  final String actionId;
  final String message;
  final String iconName;
  final String loginSessionId;
  final Map<String, String> details;
  final List<AuthenticationIdentity> identities;
  final AuthenticationState state;
  final String selectedIdentity;
  final String prompt;
  final bool echoOn;
  final int promptId;
  final String infoMessage;
  final String errorMessage;
  final int attemptsRemaining;

  const AuthenticationSession({
    required this.path,
    required this.actionId,
    required this.message,
    required this.iconName,
    required this.loginSessionId,
    required this.details,
    required this.identities,
    required this.state,
    required this.selectedIdentity,
    required this.prompt,
    required this.echoOn,
    required this.promptId,
    required this.infoMessage,
    required this.errorMessage,
    required this.attemptsRemaining,
  });

  AuthenticationSession copyWith({
    AuthenticationState? state,
    String? selectedIdentity,
    String? prompt,
    bool? echoOn,
    int? promptId,
    String? infoMessage,
    String? errorMessage,
    int? attemptsRemaining,
  }) => AuthenticationSession(
    path: path,
    actionId: actionId,
    message: message,
    iconName: iconName,
    loginSessionId: loginSessionId,
    details: details,
    identities: identities,
    state: state ?? this.state,
    selectedIdentity: selectedIdentity ?? this.selectedIdentity,
    prompt: prompt ?? this.prompt,
    echoOn: echoOn ?? this.echoOn,
    promptId: promptId ?? this.promptId,
    infoMessage: infoMessage ?? this.infoMessage,
    errorMessage: errorMessage ?? this.errorMessage,
    attemptsRemaining: attemptsRemaining ?? this.attemptsRemaining,
  );
}
