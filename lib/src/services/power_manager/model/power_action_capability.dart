/// A point-in-time logind authorization/support check. The subsequent action
/// can still fail if policy, sessions, or inhibitors change.
enum PowerActionCapability {
  allowed,
  authenticationRequired,
  inhibited,
  inhibitorBlocked,
  challengeInhibitorBlocked,
  denied,
  unsupported,
  unknown;

  static PowerActionCapability fromLogind(String value) => switch (value) {
    'yes' => allowed,
    'challenge' => authenticationRequired,
    'inhibited' => inhibited,
    'inhibitor-blocked' => inhibitorBlocked,
    'challenge-inhibitor-blocked' => challengeInhibitorBlocked,
    'no' => denied,
    'na' => unsupported,
    _ => unknown,
  };

  bool get shouldShowOptionAsAvailable => switch (this) {
    allowed => true,
    authenticationRequired => true,
    inhibited => true,
    _ => false,
  };

  bool get shouldShowOptionAsDisabled => switch (this) {
    inhibitorBlocked => true,
    challengeInhibitorBlocked => true,
    _ => false,
  };

  bool get shouldShowOptionAsAvailableOrDisabled
      => shouldShowOptionAsAvailable || shouldShowOptionAsDisabled;
}
