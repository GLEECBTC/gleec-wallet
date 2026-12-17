import 'package:komodo_device_vault/komodo_device_vault.dart';

import '../wallet_access_types.dart';

/// Maps a device vault failure. `interrupted` means the OS dismissed the
/// prompt (a call, an app switch, the device locking): the user declined
/// nothing, so an enrolment must fail rather than read it as "set up later".
WalletAccessFailure credentialVaultFailure(
  DeviceVaultFailure failure, {
  required bool enrolling,
}) => switch (failure) {
  DeviceVaultFailure.canceled => WalletAccessFailure.canceled,
  DeviceVaultFailure.interrupted =>
    enrolling ? WalletAccessFailure.unavailable : WalletAccessFailure.canceled,
  DeviceVaultFailure.unavailable => WalletAccessFailure.unavailable,
  DeviceVaultFailure.invalidated => WalletAccessFailure.invalidated,
  DeviceVaultFailure.lockedOut => WalletAccessFailure.lockedOut,
  DeviceVaultFailure.busy => WalletAccessFailure.busy,
  DeviceVaultFailure.storageFailed => WalletAccessFailure.storageFailed,
  DeviceVaultFailure.invalidResponse => WalletAccessFailure.invalidResponse,
};
