import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komodo_defi_types/komodo_defi_type_utils.dart';
import 'package:komodo_device_vault/komodo_device_vault.dart'
    show DeviceVaultFailure, deviceVaultDiagnostic, deviceVaultFailure;
import 'package:logging/logging.dart';
import 'package:web_dex/services/wallet_access/platform/credential_vault_failure.dart';
import 'package:web_dex/services/wallet_access/platform/native_credential_backend.dart';
import 'package:web_dex/services/wallet_access/wallet_access_types.dart';

const _key = 'immutable-entry.credential';
const _prompts = {
  'unlock': 'Unlock your Gleec wallet',
  'protect': 'Protect your Gleec wallet',
  'enableBiometrics': 'Enable fingerprint unlock',
  'screenLockDescription': 'Use your device screen lock to unlock your wallet',
  'usePin': 'Use device PIN',
};

Matcher _fails(WalletAccessFailure failure) => throwsA(
  isA<WalletAccessException>().having(
    (error) => error.failure,
    'failure',
    failure,
  ),
);

/// A Linux keyring that answers, so the Linux branch reports its own tier.
class _Keyring extends FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('device vault failures', () {
    test('an interrupted prompt fails enrolment and cancels anything else', () {
      expect(
        credentialVaultFailure(DeviceVaultFailure.interrupted, enrolling: true),
        WalletAccessFailure.unavailable,
      );
      expect(
        credentialVaultFailure(
          DeviceVaultFailure.interrupted,
          enrolling: false,
        ),
        WalletAccessFailure.canceled,
      );
    });

    test('the remaining failures keep their closed mapping', () {
      const expected = {
        DeviceVaultFailure.canceled: WalletAccessFailure.canceled,
        DeviceVaultFailure.unavailable: WalletAccessFailure.unavailable,
        DeviceVaultFailure.invalidated: WalletAccessFailure.invalidated,
        DeviceVaultFailure.lockedOut: WalletAccessFailure.lockedOut,
        DeviceVaultFailure.busy: WalletAccessFailure.busy,
        DeviceVaultFailure.storageFailed: WalletAccessFailure.storageFailed,
        DeviceVaultFailure.invalidResponse: WalletAccessFailure.invalidResponse,
      };
      for (final enrolling in [true, false]) {
        for (final MapEntry(key: vault, value: failure) in expected.entries) {
          expect(credentialVaultFailure(vault, enrolling: enrolling), failure);
        }
      }
    });
  });

  group('vault failure diagnostics', () {
    test('the persisted diagnostics keep the vault line whole', () {
      final line = deviceVaultDiagnostic(
        'metadata',
        deviceVaultFailure(
          PlatformException(
            code: 'unavailable',
            message: 'free text the vault must never be trusted with',
            details: {'phase': 'attributes', 'status': -25308, 'key': _key},
          ),
        ),
      );
      expect(
        line,
        'Vault operation=metadata result=unavailable '
        'phase=attributes status=-25308',
      );
      expect(DiagnosticSanitizer.sanitizeMessage(line), line);
    });

    test('a failed vault call logs that line and nothing else', () async {
      const channel = MethodChannel('test/credential-vault-diagnostics');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'unavailable',
          message: 'do not log this',
          details: {'phase': 'attributes', 'status': -25308},
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final records = <LogRecord>[];
      final subscription = Logger.root.onRecord.listen(records.add);
      addTearDown(subscription.cancel);

      await expectLater(
        NativeCredentialBackend(
          channel: channel,
          isLinux: false,
        ).metadata(_key),
        _fails(WalletAccessFailure.unavailable),
      );

      final logged = [
        for (final record in records)
          if (record.loggerName == 'DeviceVault') record,
      ];
      expect(logged.map((record) => record.message), [
        'Vault operation=metadata result=unavailable '
            'phase=attributes status=-25308',
      ]);
      expect(logged.single.level, Level.WARNING);
      expect(logged.single.error, isNull);
    });
  });

  group('native credential channel', () {
    const channel = MethodChannel('test/credential-vault');
    final calls = <MethodCall>[];
    late String code;
    late NativeCredentialBackend backend;

    setUp(() {
      calls.clear();
      code = 'interrupted';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            throw PlatformException(code: code);
          });
      backend = NativeCredentialBackend(channel: channel, isLinux: false);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    Future<String?> readback() => backend.read(
      _key,
      reason: 'Confirm wallet protection',
      purpose: 'verifyWrite',
      requireAuthentication: true,
    );

    test('interrupted protected write is unavailable, not declined', () async {
      await expectLater(
        backend.write(_key, 'value', requireAuthentication: true),
        _fails(WalletAccessFailure.unavailable),
      );
      expect(calls.single.method, 'write');
      expect(calls.single.arguments, {
        'key': _key,
        'value': 'value',
        'requireAuthentication': true,
        'prompts': _prompts,
      });
    });

    test('interrupted enrolment readback is unavailable', () async {
      await expectLater(readback(), _fails(WalletAccessFailure.unavailable));
      expect(calls.single.method, 'read');
      expect(calls.single.arguments, {
        'key': _key,
        'reason': 'Confirm wallet protection',
        'requireAuthentication': true,
        'purpose': 'verifyWrite',
        'prompts': _prompts,
      });
    });

    test('interrupted key repair is unavailable', () async {
      await expectLater(
        backend.repairInvalidated(_key, 'value'),
        _fails(WalletAccessFailure.unavailable),
      );
      expect(calls.single.method, 'repairInvalidated');
    });

    test('interrupted unlock and deletion calls stay cancellations', () async {
      final operations = <String, Future<Object?> Function()>{
        'read': () =>
            backend.read(_key, reason: 'Unlock', requireAuthentication: true),
        'read for delete': () =>
            backend.read(_key, reason: 'Delete', purpose: 'delete'),
        'unprotected write': () =>
            backend.write(_key, 'value', requireAuthentication: false),
        'prepareDelete': () => backend.prepareDelete(_key, reason: 'Delete'),
        'delete': () => backend.delete(_key),
        'metadata': () => backend.metadata(_key),
      };
      for (final MapEntry(key: name, value: operation) in operations.entries) {
        await expectLater(
          operation(),
          _fails(WalletAccessFailure.canceled),
          reason: name,
        );
      }
      expect(calls, hasLength(operations.length));
    });

    test('declining the enrolment prompt is still a cancellation', () async {
      code = 'canceled';
      await expectLater(
        backend.write(_key, 'value', requireAuthentication: true),
        _fails(WalletAccessFailure.canceled),
      );
      await expectLater(readback(), _fails(WalletAccessFailure.canceled));
    });
  });

  group('native credential answers', () {
    const channel = MethodChannel('test/credential-vault-answers');
    late Object? Function(MethodCall) reply;
    late NativeCredentialBackend backend;

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => reply(call));
      backend = NativeCredentialBackend(channel: channel, isLinux: false);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('capabilities carry the device unlock method', () async {
      reply = (_) => {
        'available': true,
        'protection': 'authenticationBound',
        'deviceAuthentication': true,
        'unlockMethod': 'faceId',
      };
      final capabilities = await backend.capabilities();
      expect(capabilities.protection, CredentialProtection.authenticationBound);
      expect(capabilities.deviceAuthentication, isTrue);
      expect(capabilities.unlockMethod, DeviceUnlockMethod.faceId);
      // The Windows vault names no method.
      reply = (_) => {'available': true, 'protection': 'osAccountProtected'};
      expect(
        (await backend.capabilities()).unlockMethod,
        DeviceUnlockMethod.device,
      );
    });

    test('a record keeps its protection, enrolment and revision', () async {
      reply = (_) => {
        'protection': 'authenticationBound',
        'enrolled': true,
        'revision': 4,
      };
      final record = (await backend.metadata(_key))!;
      expect(record.protection, CredentialProtection.authenticationBound);
      expect(record.enrolled, isTrue);
      expect(record.revision, 4);
      reply = (_) => {'protection': 'passkey', 'enrolled': true};
      await expectLater(
        backend.metadata(_key),
        _fails(WalletAccessFailure.invalidResponse),
      );
    });

    test('password manager outcomes keep their names', () async {
      for (final outcome in [
        'accepted',
        'declined',
        'unknown',
        'unavailable',
      ]) {
        reply = (_) => outcome;
        expect(
          (await backend.savePassword(
            username: 'u',
            password: 'p',
            title: 't',
          )).name,
          outcome,
        );
      }
    });
  });

  group('vault storage names', () {
    // Existing records live under the names the app's own vault used. A
    // missing setting would move the SDK vault to its defaults and hide them.
    test('iOS and macOS keep the Keychain service', () {
      for (final path in ['ios/Runner/Info.plist', 'macos/Runner/Info.plist']) {
        final plist = File(path).readAsStringSync();
        expect(
          plist,
          contains(
            '<key>DeviceVaultKeychainService</key>\n'
            '\t<string>com.gleec.wallet.credential-vault.v1</string>',
          ),
          reason: path,
        );
        expect(plist, isNot(contains('DeviceVaultKeychainGroup')));
      }
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        contains(
          '<key>DeviceVaultPasswordDomain</key>\n'
          '\t<string>dex.gleec.com</string>',
        ),
      );
    });

    test('Android keeps the preferences file and key prefix', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s+'), ' ');
      expect(
        manifest,
        contains(
          'android:name="com.komodo.devicevault.PREFERENCES" '
          'android:value="gleec_wallet_credential_vault_v1"',
        ),
      );
      expect(
        manifest,
        contains(
          'android:name="com.komodo.devicevault.KEY_PREFIX" '
          'android:value="gleec.wallet.credential.v1."',
        ),
      );
    });

    test('the prompts keep the app vault words', () {
      expect(walletVaultPrompts.toMap(), _prompts);
    });
  });

  group('one vault call at a time', () {
    const channel = MethodChannel('test/credential-vault-queue');
    final started = <String>[];
    late Completer<void> prompt;
    late NativeCredentialBackend backend;

    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    setUp(() {
      started.clear();
      prompt = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            started.add(call.method);
            switch (call.method) {
              case 'read':
                await prompt.future;
                return 'secret';
              case 'metadata':
                throw PlatformException(code: 'unavailable');
              case 'capabilities':
                return {'available': true, 'protection': 'authenticationBound'};
              default:
                return null;
            }
          });
      backend = NativeCredentialBackend(channel: channel, isLinux: false);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('a status lookup during a prompt waits instead of failing '
        'the next step as busy', () async {
      final read = backend.read(
        _key,
        reason: 'Remove this wallet from this device',
        purpose: 'delete',
      );
      final status = backend.metadata(_key);
      final prepared = backend.prepareDelete(_key, reason: 'Remove');
      await backend.capabilities();
      await backend.cancel();
      await settle();
      // Only the prompt has reached the vault, first; a cancel reaches it
      // now.
      expect(started, ['read', 'capabilities', 'cancel']);

      prompt.complete();
      expect(await read, 'secret');
      // A failed lookup still frees the vault for the next call.
      await expectLater(status, _fails(WalletAccessFailure.unavailable));
      expect(await prepared, isNull);
      expect(started, [
        'read',
        'capabilities',
        'cancel',
        'metadata',
        'prepareDelete',
      ]);
    });
  });

  group('password manager saving', () {
    const channel = MethodChannel('test/credential-vault-save');

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => {
              'available': true,
              'protection': 'authenticationBound',
              'deviceAuthentication': true,
            },
          );
    });
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('is offered only where the runner can save', () async {
      final backend = NativeCredentialBackend(channel: channel, isLinux: false);
      for (final platform in TargetPlatform.values) {
        debugDefaultTargetPlatformOverride = platform;
        expect(
          (await backend.capabilities()).passwordSave,
          platform == TargetPlatform.iOS || platform == TargetPlatform.android,
          reason: platform.name,
        );
      }
    });

    test('is not offered by the Linux keyring', () async {
      final backend = NativeCredentialBackend(
        isLinux: true,
        linuxStorage: _Keyring(),
        linuxSecretServicePresent: () async => true,
      );
      final capability = await backend.capabilities();
      expect(capability.available, isTrue);
      expect(capability.passwordSave, isFalse);
    });
  });

  group('Secret Service session-bus lookup', () {
    const owned = '''
   array [
      string "org.freedesktop.DBus"
      string "org.freedesktop.secrets"
   ]''';
    const other = '''
   array [
      string "org.freedesktop.DBus"
      string "org.freedesktop.secrets.Extra"
   ]''';
    final asked = <String>[];
    final commands = <String>[];
    setUp(() {
      asked.clear();
      commands.clear();
    });

    Future<ProcessResult> Function(String, List<String>) bus(
      Map<String, String> replies, {
      Set<String> missing = const {},
      int exitCode = 0,
    }) => (tool, arguments) async {
      final method = arguments.last.split('.').last;
      asked.add('$tool $method');
      commands.add([tool, ...arguments].join(' '));
      if (missing.contains(tool)) throw ProcessException(tool, arguments);
      return ProcessResult(1, exitCode, replies[method] ?? other, '');
    };

    test('a provider that owns the bus name is present', () async {
      expect(
        await secretServiceOnSessionBus(run: bus({'ListNames': owned})),
        isTrue,
      );
      expect(asked, ['gdbus ListNames']);
    });

    test('a provider that can be started on demand is present', () async {
      expect(
        await secretServiceOnSessionBus(
          run: bus({'ListActivatableNames': "(['org.freedesktop.secrets'],)"}),
        ),
        isTrue,
      );
      expect(asked, ['gdbus ListNames', 'gdbus ListActivatableNames']);
    });

    test('the next tool is asked when one is not installed', () async {
      expect(
        await secretServiceOnSessionBus(
          run: bus({'ListNames': owned}, missing: {'gdbus'}),
        ),
        isTrue,
      );
      expect(asked, ['gdbus ListNames', 'dbus-send ListNames']);
    });

    test('a bus without the provider, or a longer name, is absent', () async {
      expect(await secretServiceOnSessionBus(run: bus({})), isFalse);
      expect(asked, ['gdbus ListNames', 'gdbus ListActivatableNames']);
    });

    test('no reachable bus and no tool both read as absent', () async {
      expect(
        await secretServiceOnSessionBus(
          run: bus({'ListNames': owned}, exitCode: 1),
        ),
        isFalse,
      );
      expect(commands, [
        for (final method in ['ListNames', 'ListActivatableNames']) ...[
          'gdbus call --session --dest org.freedesktop.DBus '
              '--object-path /org/freedesktop/DBus '
              '--method org.freedesktop.DBus.$method',
          'dbus-send --session --print-reply --dest=org.freedesktop.DBus '
              '/org/freedesktop/DBus org.freedesktop.DBus.$method',
          'busctl --user call org.freedesktop.DBus /org/freedesktop/DBus '
              'org.freedesktop.DBus $method',
        ],
      ]);
      expect(
        await secretServiceOnSessionBus(
          run: bus(
            {'ListNames': owned},
            missing: {'gdbus', 'dbus-send', 'busctl'},
          ),
        ),
        isFalse,
      );
    });
  });
}
