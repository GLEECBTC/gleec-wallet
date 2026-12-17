part of 'wallet_access_service.dart';

/// The password a protected creation generated, held for the save offer that
/// follows it. Creation has just asked for the device owner to write it, so
/// reading it back for the offer would only ask a second time.
///
/// One reference in Dart memory, for at most a minute, bound to the wallet
/// entry, the wallet and the access revision of the creation. It is dropped
/// once taken, on expiry, on lock, on sign-out, on any revision change and at
/// the start of any other access operation, which covers every write or
/// removal of the credential. When a binding no longer holds, the offer reads
/// the vault as before. Either way the save still checks the revision, the
/// foreground and the engine password, and the password manager still asks
/// the user before it keeps anything.
final class _CreatedPassword {
  _CreatedPassword(
    this.entryId,
    this.walletId,
    this.revision,
    this.expiresAt,
    this._password,
  );

  final String entryId;
  final WalletId walletId;
  final _AccessRevision revision;
  final Duration expiresAt;
  final String _password;
  Timer? _expiry;
  StreamSubscription<WalletUnlockState>? _unlockChanges;

  /// Null when [user] is not the wallet it was created for.
  String? passwordFor(KdfUser user) =>
      entryId == WalletAccessService.entryId(user) && walletId == user.walletId
      ? _password
      : null;

  void _release() {
    _expiry?.cancel();
    unawaited(_unlockChanges?.cancel());
  }
}

extension _CreatedPasswordHandoff on WalletAccessService {
  static const _lifetime = Duration(seconds: 60);

  /// Runs as a creation completes. An unprotected credential is read again
  /// without asking anyone, so only a protected creation hands one over.
  void _handOffCreatedPassword(
    WalletAccessRecord record,
    KdfUser user,
    String password,
    _AccessRevision revision,
  ) {
    _dropCreatedPassword();
    if (!record.requiresAuthentication || !_isRevisionCurrent(revision)) {
      return;
    }
    final handoff = _CreatedPassword(
      WalletAccessService.entryId(user),
      user.walletId,
      revision,
      _monotonicNow() + _lifetime,
      password,
    );
    _createdPassword = handoff;
    // Expiry is checked on the injected clock when taken; the timer only
    // makes sure an offer that never comes does not keep the password.
    handoff._expiry = Timer(_lifetime, () => _dropCreatedPassword(handoff));
    // Locks and lifecycle changes move the revision without passing through
    // this service.
    handoff._unlockChanges = unlockCoordinator.changes.listen((_) {
      if (!_isRevisionCurrent(handoff.revision)) _dropCreatedPassword(handoff);
    });
  }

  /// For the save offer: the handoff is gone afterwards whatever it returns,
  /// so a second offer reads the vault. Null once expired or stale.
  _CreatedPassword? _takeCreatedPassword() {
    final handoff = _createdPassword;
    _dropCreatedPassword();
    if (handoff == null ||
        !_isRevisionCurrent(handoff.revision) ||
        _monotonicNow() >= handoff.expiresAt) {
      return null;
    }
    return handoff;
  }

  /// Drops the handoff, or only [handoff] if that is still the one held.
  void _dropCreatedPassword([_CreatedPassword? handoff]) {
    final held = _createdPassword;
    if (held == null || (handoff != null && !identical(held, handoff))) return;
    _createdPassword = null;
    held._release();
  }
}
