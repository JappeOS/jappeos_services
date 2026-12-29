class PairedDevice {
  final String name;

  /// Device ID used for rename and forget operations.
  final String publicKey;

  /// UTC time of the last connection, or null when the daemon reports zero.
  final DateTime? lastConnected;

  const PairedDevice({
    required this.name,
    required this.publicKey,
    required this.lastConnected,
  });
}
