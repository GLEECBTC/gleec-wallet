/// Actual protection of a locally retained wallet credential. This is not a
/// statement about recovery, malware resistance, or the running wallet engine.
enum CredentialProtection {
  authenticationBound,
  recentDeviceAuthenticationBound,
  osAccountProtected,
  browserLocal,
  appLocal,
  passkey,
  password;

  static CredentialProtection parse(Object? value) => values.firstWhere(
    (item) => item.name == value,
    orElse: () =>
        throw const WalletAccessException(WalletAccessFailure.invalidResponse),
  );
}

enum WalletAccessFailure {
  canceled,
  unavailable,
  invalidated,
  lockedOut,
  storageFailed,
  busy,
  invalidResponse,
  missingCredential,
  staleOperation,
  incorrectPassword,
  walletUnavailable,
  prfUnavailable,

  /// The user holds no passkey this device can use for the wallet's site.
  passkeyNotFound,
  envelopeCorrupt,
  invalidName,
  nameAlreadyUsed,
  walletMustBeUnlocked,
}

/// Deliberately carries no raw platform exception or credential data.
class WalletAccessException implements Exception {
  const WalletAccessException(this.failure);
  final WalletAccessFailure failure;
  @override
  String toString() => 'WalletAccessException(${failure.name})';
}

/// How a password change that the engine accepted left this device.
enum PasswordChangeOutcome {
  /// Every credential stored on this device follows the new password.
  completed,

  /// The engine uses the new password, but the device credential could not
  /// follow it. The wallet opens with the password until device unlock is set
  /// up again.
  deviceUnlockNeedsSetup,
}

enum PasswordManagerOutcome {
  offered,
  accepted,
  unknown,
  declined,
  failed,
  unavailable,
}

/// How the device's owner check asks. `device` when it cannot say.
enum DeviceUnlockMethod { device, faceId, touchId, fingerprint, screenLock }

class CredentialCapabilities {
  const CredentialCapabilities({
    required this.available,
    required this.protection,
    this.deviceAuthentication = false,
    this.passkeyCandidate = false,
    this.existingPasskeyCandidate = false,
    this.unattendedReturn = false,
    this.passwordSave = false,
    this.unlockMethod = DeviceUnlockMethod.device,
  });
  final bool available;
  final CredentialProtection protection;
  final bool deviceAuthentication;

  /// The vault can offer a password to the platform's password manager: iOS,
  /// Android, and browsers with the Credential Management password API.
  /// Elsewhere a save can only answer unavailable, so none is attempted.
  final bool passwordSave;

  /// How the device's owner check will ask, for labelling an unlock control.
  final DeviceUnlockMethod unlockMethod;

  /// The vault has no protected tier at all (Linux), so a passkey wallet's
  /// way back is its unattended storage, authorized by the passkey. Not set
  /// where device unlock merely isn't set up yet. Never masked by a rollout
  /// flag: it is a way out.
  final bool unattendedReturn;

  /// A new passkey can be created here (browsers).
  final bool passkeyCandidate;

  /// A passkey the user already holds for the wallet's site can be bound
  /// here (native apps). Neither flag proves the provider returns PRF output.
  final bool existingPasskeyCandidate;
}

class CredentialRecordInfo {
  const CredentialRecordInfo({
    required this.protection,
    required this.enrolled,
    this.revision = 0,
  });
  final CredentialProtection protection;
  final bool enrolled;
  final int revision;
}

class WalletAccessStatus {
  const WalletAccessStatus({
    required this.entryId,
    required this.protection,
    required this.hasManagedCredential,
    required this.requiresAuthentication,
    this.generatedPassword = false,
    this.passwordManager = PasswordManagerOutcome.unavailable,
    this.lostProtection,
  });
  final String entryId;
  final CredentialProtection protection;
  final bool hasManagedCredential;
  final bool requiresAuthentication;
  final bool generatedPassword;
  final PasswordManagerOutcome passwordManager;

  /// The lock that stopped working, when that is why the wallet now opens
  /// with its password alone.
  final CredentialProtection? lostProtection;
}
