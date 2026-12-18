import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_dex/bloc/fiat/fiat_onramp_config.dart';

void main() {
  group('The fiat on-ramp proxy', () {
    test('is Gleec’s proxy when nothing overrides it', () {
      expect(
        fiatRampsBaseUrl(override: '', isRelease: false),
        Uri.parse(fiatRampsUrl),
      );
    });

    test('follows an override in debug and profile builds', () {
      expect(
        fiatRampsBaseUrl(override: 'http://localhost:8787', isRelease: false),
        Uri.parse('http://localhost:8787'),
      );
    });

    test('ignores an override in release builds', () {
      expect(
        fiatRampsBaseUrl(override: 'http://localhost:8787', isRelease: true),
        Uri.parse(fiatRampsUrl),
      );
    });
  });

  group('The referrer domain', () {
    test('is the page’s host on the web', () {
      expect(
        fiatReferrerDomain(
          isWeb: true,
          platform: TargetPlatform.macOS,
          pageHost: 'walletrc.web.app',
          packageName: 'com.gleec.gleecdex',
        ),
        'walletrc.web.app',
      );
    });

    test('is the package name on iOS and Android', () {
      expect(
        fiatReferrerDomain(
          isWeb: false,
          platform: TargetPlatform.iOS,
          packageName: 'com.GleecDEX.wallet',
        ),
        'com.GleecDEX.wallet',
      );
      expect(
        fiatReferrerDomain(
          isWeb: false,
          platform: TargetPlatform.android,
          packageName: 'com.gleec.gleecdex',
        ),
        'com.gleec.gleecdex',
      );
    });

    test('is Gleec’s web domain on desktop', () {
      for (final platform in [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        expect(
          fiatReferrerDomain(
            isWeb: false,
            platform: platform,
            packageName: 'com.gleec.gleecdex',
          ),
          'dex.gleec.com',
          reason: '$platform',
        );
      }
    });

    test('is Gleec’s web domain when the platform gives no name', () {
      expect(
        fiatReferrerDomain(
          isWeb: true,
          platform: TargetPlatform.android,
          pageHost: '',
        ),
        'dex.gleec.com',
      );
      expect(
        fiatReferrerDomain(isWeb: false, platform: TargetPlatform.iOS),
        'dex.gleec.com',
      );
    });
  });
}
