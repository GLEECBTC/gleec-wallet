import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pins the checkout wrapper page that already-shipped desktop and mobile
/// builds load from production for their Banxa and Ramp checkouts, and the
/// hosting config that serves it. Current builds no longer use the page.
const String _widgetAssetPath = 'assets/web_pages/fiat_widget.html';
const String _widgetScriptPath = 'assets/web_pages/fiat_widget.js';

void main() {
  group('fiat_widget.html:', () {
    late String widgetSource;

    setUpAll(() {
      final file = File(_widgetAssetPath);
      expect(
        file.existsSync(),
        isTrue,
        reason: 'run this suite from the repository root',
      );
      widgetSource =
          '${file.readAsStringSync()}\n'
          '${File(_widgetScriptPath).readAsStringSync()}';
    });

    test('loads its validation from a bundled script under the wallet CSP', () {
      final html = File(_widgetAssetPath).readAsStringSync();
      expect(html, contains('<script src="fiat_widget.js"></script>'));
      expect(html, isNot(contains('<script>')));
      final redirect = File('assets/web_pages/checkout_status_redirect.html')
          .readAsStringSync();
      expect(
        redirect,
        contains('<script src="checkout_status_redirect.js"></script>'),
      );
      expect(redirect, isNot(contains('<script>')));
    });

    test('frames only Banxa and Ramp checkouts', () {
      expect(
        _jsStringArray(widgetSource, 'KOMODO_ALLOWED_CHECKOUT_HOSTS'),
        const [
          'komodo.banxa.com',
          'komodo.banxa-sandbox.com',
          'app.ramp.network',
          'app.demo.ramp.network',
        ],
        reason:
            'the deployed asset defends already-shipped clients on its '
            'own, so its host list must not widen',
      );
      expect(
        _jsStringArray(widgetSource, 'KOMODO_ALLOWED_CHECKOUT_DOMAINS'),
        const ['banxa.com', 'banxa-sandbox.com', 'ramp.network'],
      );
    });

    test('validates the decoded URL before it becomes an iframe src', () {
      // Guards against the check being edited out of the shipped asset, which
      // Dart-side tests would otherwise never notice.
      expect(widgetSource, contains("parsed.protocol !== 'https:'"));
      expect(widgetSource, contains('_komodoIsAllowedCheckoutHost'));
      expect(widgetSource, contains('parsed.username || parsed.password'));
      expect(
        widgetSource,
        contains(
          "document.getElementById('fiat-onramp-iframe').src = approvedUrl;",
        ),
      );
      // No base argument: a relative URL must fail rather than resolve against
      // the wallet's own origin.
      expect(widgetSource, contains('parsed = new URL(rawUrl);'));
    });

    test('does not let the framed page navigate the top window on its own', () {
      final sandbox = RegExp('sandbox="([^"]*)"').firstMatch(widgetSource);
      expect(sandbox, isNotNull);

      final tokens = sandbox!.group(1)!.split(RegExp(r'\s+'));
      expect(tokens, isNot(contains('allow-top-navigation')));
      // `-by-user-action` is not a sandbox flag; browsers reject the whole
      // token and silently drop it. The spelling below is the one that works.
      expect(tokens, contains('allow-top-navigation-by-user-activation'));
    });

    test('does not broadcast provider messages with a wildcard origin', () {
      // Quote-agnostic on purpose: the realistic regression is someone
      // debugging a broken relay and reaching for `'*'`, which a check pinned
      // to the pre-fix file's double-quoted spelling would not see.
      expect(
        _wildcardPostMessage.hasMatch(widgetSource),
        isFalse,
        reason:
            'a wildcard target origin hands the provider payload to '
            'whatever origin is listening',
      );
      expect(widgetSource, contains('_komodoIsAllowedMessageOrigin'));
    });
  });

  test('no changed web page broadcasts with a wildcard target origin', () {
    // The other two pages this change touched have no tests of their own.
    for (final path in const <String>[
      'assets/web_pages/checkout_status_redirect.js',
      'assets/web_pages/bitrefill_widget.js',
    ]) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'run from the repository root');
      expect(
        _wildcardPostMessage.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: '$path must pin its postMessage target origin',
      );
    }
  });
  group('hosting config:', () {
    // One config reaches both the RC site and production, so the headers
    // cannot drift. What can still break is the .firebaserc mapping that makes
    // production reachable at all.
    late Map<String, dynamic> hostingConfig;
    late Map<String, dynamic> deployTargets;

    setUpAll(() {
      hostingConfig =
          _readJson('firebase.json')['hosting'] as Map<String, dynamic>;
      deployTargets =
          _readJson('.firebaserc')['targets'] as Map<String, dynamic>;
    });

    test('allows the wallet origin to use its Trezor WebUSB transport', () {
      final policy = _headerValue(hostingConfig, '**', 'Permissions-Policy')!;
      expect(
        policy.split(',').map((directive) => directive.trim()),
        contains('usb=(self)'),
        reason:
            'KDF calls navigator.usb for Trezor; usb=() disables it '
            'even after the user has granted device access',
      );
    });

    test('selects its site by deploy target rather than pinning one', () {
      expect(
        hostingConfig['target'],
        isNotNull,
        reason:
            'a `site` key pins this config to one site, which is what '
            'stops the same headers reaching production and the local '
            'preview project',
      );
      expect(
        hostingConfig.containsKey('site'),
        isFalse,
        reason:
            'firebase-tools rejects a config carrying both `site` and '
            '`target`',
      );
    });

    test('maps that target for production as well as the release candidate', () {
      final target = hostingConfig['target'] as String;

      for (final entry in <String, String>{
        'komodo-wallet-official': 'walletrc',
        'gleec-wallet-official': 'gleec-wallet-official',
      }.entries) {
        final hosting =
            (deployTargets[entry.key] as Map<String, dynamic>?)?['hosting']
                as Map<String, dynamic>?;
        expect(
          (hosting?[target] as List<dynamic>?)?.cast<String>(),
          <String>[entry.value],
          reason:
              'without this mapping `firebase deploy --only '
              'hosting:$target --project ${entry.key}` cannot resolve a site, '
              'so ${entry.value} cannot be deployed from this config at all',
        );
      }
    });

    test('keeps the caching rules the RC site already relied on', () {
      // Not this PR's header, but this PR restructured the file it lives in.
      // Nothing else asserts it, so a future merge could drop it silently.
      expect(
        _headerValue(
          hostingConfig,
          '/assets/packages/komodo_defi_framework/assets/coin_icons/**',
          'Cache-Control',
        ),
        contains('max-age=2592000'),
        reason: 'coin icons are re-validated on every visit without this',
      );
    });

    test('sets the header values the deploy verifier checks for', () {
      // Values, not just keys: `frame-ancestors *` and `X-Frame-Options:
      // ALLOWALL` keep every key in place while removing the protection, and
      // a key-only assertion would call that green.
      expect(
        _headerValue(hostingConfig, '**', 'Content-Security-Policy'),
        contains("frame-ancestors 'self'"),
        reason: 'the wallet must not allow itself to be framed cross-origin',
      );
      expect(
        _headerValue(hostingConfig, '**', 'X-Frame-Options'),
        'SAMEORIGIN',
      );
      expect(
        _headerValue(hostingConfig, '**', 'X-Content-Type-Options'),
        'nosniff',
      );
      expect(
        _headerValue(hostingConfig, '**', 'Referrer-Policy'),
        'strict-origin-when-cross-origin',
      );
      expect(
        _headerValue(hostingConfig, '**', 'Permissions-Policy'),
        isNotNull,
        reason: 'the wallet must send a Permissions-Policy',
      );
      expect(
        _headerValue(
          hostingConfig,
          '/assets/assets/web_pages/**',
          'Cache-Control',
        ),
        contains('must-revalidate'),
        reason:
            'desktop and mobile fetch the wrapper page at runtime, so a '
            'cached copy outlives a fix to it',
      );
    });
  });
}

final RegExp _wildcardPostMessage = RegExp(
  '''postMessage\\([^)]*,\\s*['"]\\*['"]''',
);

/// Reads a `var <name> = ['a', 'b'];` array out of the widget's bundled script.
///
/// Strict on purpose. This helper exists to notice when the deployed asset's
/// allowlist changes, so every way of writing an entry
/// that it cannot read has to be an error rather than a quietly shorter list:
/// a second declaration, a commented-out entry, a double-quoted entry, or an
/// element that is not a string literal at all.
List<String> _jsStringArray(String source, String name) {
  final declarations = RegExp('$name\\s*=\\s*\\[([^\\]]*)\\]')
      .allMatches(source)
      .toList();
  expect(
    declarations,
    hasLength(1),
    reason: '$name must be assigned exactly once in $_widgetAssetPath',
  );
  expect(
    RegExp('$name\\s*=(?!=)').allMatches(source),
    hasLength(1),
    reason: '$name must be assigned exactly once in $_widgetAssetPath',
  );
  expect(
    RegExp(
      '$name\\s*\\.\\s*'
      '(push|pop|shift|unshift|splice|sort|reverse|fill|copyWithin)\\b',
    ).hasMatch(source),
    isFalse,
    reason: '$name must not be mutated after it is declared',
  );

  // A `//` comment inside the array would otherwise leave a dropped entry
  // still visible to the literal match below.
  final body = declarations.single
      .group(1)!
      .split('\n')
      .map((line) {
        final comment = line.indexOf('//');
        return comment == -1 ? line : line.substring(0, comment);
      })
      .join('\n');

  final literal = RegExp('''['"]([^'"]*)['"]''');
  expect(
    body.replaceAll(literal, '').replaceAll(RegExp(r'[\s,]'), ''),
    isEmpty,
    reason: '$name must hold nothing but quoted string literals',
  );

  return literal.allMatches(body).map((match) => match.group(1)!).toList();
}

/// The value of [key] in the `headers` entry matching [source], or null.
String? _headerValue(
  Map<String, dynamic> hostingConfig,
  String source,
  String key,
) {
  final entry = (hostingConfig['headers'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .firstWhere(
        (entry) => entry['source'] == source,
        orElse: () => <String, dynamic>{'headers': <dynamic>[]},
      );

  for (final header
      in (entry['headers'] as List<dynamic>).cast<Map<String, dynamic>>()) {
    if (header['key'] == key) return header['value'] as String?;
  }
  return null;
}

/// Reads a strict JSON file from the repository root.
Map<String, dynamic> _readJson(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: 'run from the repository root');

  try {
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  } on FormatException catch (error) {
    fail(
      '$path did not parse as strict JSON, so these tests '
      'could not run: $error',
    );
  }
}
