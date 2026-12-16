import 'package:flutter/services.dart';

import '../wallet_access_types.dart';

/// Maps a native channel error code. `interrupted` means the OS dismissed the
/// prompt (a call, an app switch, the device locking): the user declined
/// nothing, so an enrolment must fail rather than read it as "set up later".
WalletAccessFailure credentialChannelFailure(
  String code, {
  required bool enrolling,
}) => switch (code) {
  'canceled' || 'cancelled' => WalletAccessFailure.canceled,
  'interrupted' =>
    enrolling ? WalletAccessFailure.unavailable : WalletAccessFailure.canceled,
  'unavailable' => WalletAccessFailure.unavailable,
  'invalidated' => WalletAccessFailure.invalidated,
  'lockedOut' => WalletAccessFailure.lockedOut,
  'busy' => WalletAccessFailure.busy,
  _ => WalletAccessFailure.storageFailed,
};

/// Steps the Apple vault names in a failure's details.
const _vaultPhases = {
  'preflight',
  'authorize',
  'accessControl',
  'attributes',
  'read',
  'add',
  'update',
  'commit',
  'verifyWrite',
  'delete',
  'confirm',
};

/// One diagnostic line for a failed vault call: the method, the failure it
/// maps to, and only a known step and a numeric platform status. Messages,
/// arguments and keys never leave the channel.
String credentialChannelDiagnostic(
  String method,
  PlatformException error, {
  required bool enrolling,
}) {
  final failure = credentialChannelFailure(error.code, enrolling: enrolling);
  final result = error.code == 'interrupted' ? 'interrupted' : failure.name;
  final details = error.details;
  final phase = details is Map ? details['phase'] : null;
  final status = details is Map ? details['status'] : null;
  return 'Vault operation=$method result=$result'
      '${phase is String && _vaultPhases.contains(phase) ? ' phase=$phase' : ''}'
      '${status is int && status.abs() < 1000000 ? ' status=$status' : ''}';
}
