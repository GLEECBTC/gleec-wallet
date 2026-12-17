import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:web_dex/bloc/fiat/fiat_checkout_url_allowlist.dart';
import 'package:web_dex/bloc/fiat/fiat_order_status.dart';
import 'package:web_dex/bloc/fiat/models/models.dart';
import 'package:web_dex/model/coin_type.dart';
import 'package:web_dex/shared/utils/utils.dart' show assertInt;
import 'package:web_dex/shared/utils/window/window.dart';

const String domain = 'https://fiat-ramps.gleec.com';

/// An unusable transport or provider response. Never retains raw HTML or URLs.
class FiatProviderUnavailable implements Exception {
  const FiatProviderUnavailable({
    this.statusCode,
    this.credentialsRejected = false,
    this.providerCode,
  });

  final int? statusCode;

  /// The provider refused the credentials the fiat-ramps proxy sends, so
  /// every user's request fails until the proxy gets working keys. The
  /// provider's own wording ("You are not authorized to access this
  /// resource.") is about that integration, not the user, so it is never
  /// shown to them.
  final bool credentialsRejected;

  /// The provider's own code for the refusal, such as Banxa's `40104` or
  /// Ramp's `AUTH.ACCESS.INVALID_HOST_API_KEY`, for logs and the live check.
  final String? providerCode;

  @override
  String toString() => credentialsRejected
      ? 'Fiat provider is temporarily unavailable: it refused the proxy '
            'credentials'
      : 'Fiat provider is temporarily unavailable';
}

/// The provider's code when [body] refuses the fiat-ramps proxy's
/// credentials, or null when it is anything else.
///
/// The proxy relays provider errors inside HTTP 200 replies, so the refusal
/// is read from the body. Banxa puts the HTTP status in `code` and a detail
/// in `status` (`{"errors": {"code": 401, "status": 40104, ...}}`); Ramp
/// answers `{"code": "AUTH.ACCESS.INVALID_HOST_API_KEY", "statusCode": 403}`.
/// A Banxa 403 or 422 refuses the user's request, not the proxy, and is not
/// matched. Only codes made of letters, digits, `.` and `_` are returned,
/// because Ramp's refusal also echoes the host key it rejected.
String? fiatCredentialRejectionCode(Map<String, dynamic> body) {
  bool isUnauthorized(Object? value) {
    final status = assertInt(value);
    return status != null && (status == 401 || status ~/ 100 == 401);
  }

  if (body['errors'] case final Map<String, dynamic> errors) {
    // Banxa's detail (`40104`) says more than its HTTP status, so it wins.
    for (final value in [errors['status'], errors['code']]) {
      if (isUnauthorized(value)) return _safeProviderCode(value) ?? '401';
    }
  }
  final code = body['code'];
  if (code is String && code.startsWith('AUTH.')) {
    return _safeProviderCode(code) ?? 'AUTH';
  }
  if (isUnauthorized(body['statusCode'])) return '401';
  return null;
}

String? _safeProviderCode(Object? value) {
  final text = value?.toString();
  if (text == null || !RegExp(r'^[A-Za-z0-9_.]{1,64}$').hasMatch(text)) {
    return null;
  }
  return text;
}

/// A structured provider rejection, kept separate from availability failures.
class FiatProviderRejected implements Exception {
  const FiatProviderRejected(this.error);

  final FiatBuyOrderError error;

  @override
  String toString() => 'Fiat provider rejected the request';
}

abstract class BaseFiatProvider {
  BaseFiatProvider({http.Client? client, bool? testMode})
    : _client = client,
      _testMode = testMode ?? kDebugMode;

  // Injected clients belong to the caller. Default top-level HTTP operations
  // retain their existing per-request client lifecycle.
  final http.Client? _client;

  /// Whether requests ask the proxy for the providers' sandboxes. Debug
  /// builds do by default; the live provider check passes `false` to probe
  /// what release builds use.
  final bool _testMode;

  String getProviderId();

  String get providerIconPath;

  Stream<FiatOrderStatus> watchOrderStatus(String orderId);

  Future<List<FiatCurrency>> getFiatList();

  Future<List<CryptoCurrency>> getCoinList();

  Future<List<FiatPaymentMethod>> getPaymentMethodsList(
    String source,
    ICurrency target,
    String sourceAmount,
  );

  Future<FiatPriceInfo> getPaymentMethodPrice(
    String source,
    ICurrency target,
    String sourceAmount,
    FiatPaymentMethod paymentMethod,
  );

  Future<FiatBuyOrderInfo> buyCoin(
    String accountReference,
    String source,
    ICurrency target,
    String walletAddress,
    String paymentMethodId,
    String sourceAmount,
    String returnUrlOnSuccess,
  );

  static final _log = Logger('BaseFiatProvider');

  /// Makes an API request to the fiat provider, in the providers' test mode
  /// when [_testMode] is set (debug builds, by default).
  @protected
  Future<dynamic> apiRequest(
    String method,
    String endpoint, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
  }) async {
    final domainUri = Uri.parse(domain);
    Uri url;

    final passedQueryParams = <String, dynamic>{}
      ..addAll(queryParams ?? {})
      ..addAll({'is_test_mode': _testMode ? 'true' : 'false'});

    url = Uri(
      scheme: domainUri.scheme,
      host: domainUri.host,
      // Remove the leading '/' if it exists in /api/fiats kind of an endpoint
      path: endpoint.startsWith('/') ? endpoint.substring(1) : endpoint,
      query: Uri(queryParameters: passedQueryParams).query,
    );

    final headers = {'Content-Type': 'application/json'};

    final http.Response response;
    try {
      if (method == 'GET') {
        response =
            await (_client?.get(url, headers: headers) ??
                    http.get(url, headers: headers))
                .timeout(const Duration(seconds: 30));
      } else {
        response =
            await (_client?.post(
                      url,
                      headers: headers,
                      body: json.encode(body),
                    ) ??
                    http.post(url, headers: headers, body: json.encode(body)))
                .timeout(const Duration(seconds: 30));
      }
    } on Exception {
      _log.warning('Fiat provider transport unavailable');
      throw const FiatProviderUnavailable();
    }

    final Object? decoded;
    try {
      decoded = json.decode(response.body);
    } on FormatException {
      throw FiatProviderUnavailable(statusCode: response.statusCode);
    }
    if (decoded is! Map<String, dynamic>) {
      // Some proxies return a JSON string containing an HTML block page with
      // HTTP 200. Neither that nor raw HTML is a provider API response.
      throw FiatProviderUnavailable(statusCode: response.statusCode);
    }
    final credentialCode = response.statusCode == 401
        ? fiatCredentialRejectionCode(decoded) ?? '401'
        : fiatCredentialRejectionCode(decoded);
    if (credentialCode != null) {
      _log.severe(
        '${getProviderId()} refused the fiat proxy credentials '
        '(HTTP ${response.statusCode}, provider code $credentialCode). '
        'Buying is down for every user until the proxy has working keys.',
      );
      throw FiatProviderUnavailable(
        statusCode: response.statusCode,
        credentialsRejected: true,
        providerCode: credentialCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (decoded['errors'] case final Map<String, dynamic> errors) {
        try {
          final error = FiatBuyOrderError.fromJson(errors);
          if (!error.isNone) throw FiatProviderRejected(error);
        } on TypeError {
          throw FiatProviderUnavailable(statusCode: response.statusCode);
        }
      }
      throw FiatProviderUnavailable(statusCode: response.statusCode);
    }
    return decoded;
  }

  String? getCoinChainId(CryptoCurrency currency) {
    switch (currency.chainType) {
      // These exist in the current fiat provider coin lists:
      case CoinType.utxo:
        // BTC, BCH, DOGE, LTC
        return currency.configSymbol;
      case CoinType.trx:
      case CoinType.trc20:
        return 'TRON';
      case CoinType.erc20:
        return 'ETH';
      case CoinType.bep20:
        return 'BSC'; // It is BNB for some providers like Banxa
      case CoinType.tendermint:
        return 'ATOM';
      case CoinType.avx20:
        return 'AVAX';
      case CoinType.etc:
        return 'ETC';
      case CoinType.ftm20:
        return 'FTM';
      case CoinType.arb20:
        return 'ARB';
      case CoinType.base20:
        return 'BASE';
      case CoinType.hrc20:
        return 'HARMONY';
      case CoinType.plg20:
        // Banxa (`blockchains[].code`) and Ramp (`chain`) both still name the
        // Polygon network MATIC even though the coin itself is now POL.
        return 'MATIC';
      case CoinType.mvr20:
        return 'MOVR';
      default:
        return null;
    }

    // These are not offered yet by the providers:
    /*
    case CoinType.qrc20:
      return 'QRC-20';
    case CoinType.smartChain:
      return 'Smart Chain';
    case CoinType.hco20:
      return 'HCO-20';
    case CoinType.sbch:
      return 'SmartBCH';
    case CoinType.ubiq:
      return 'Ubiq';
    case CoinType.krc20:
      return 'KRC-20';
    case CoinType.iris:
      return 'Iris';
    case CoinType.slp:
      return 'SLP';
      */

    // These exist in coin config but not in CoinType structure yet:
    // ARBITRUM

    // These chain IDs are not supported yet by Gleec Wallet:
    // ADA / CARDANO
    // AVAX-X
    // ALGO
    // ARWEAVE
    // ASTR
    // BAJU
    // BNC
    // BOBA
    // BSV
    // BSX
    // CELO
    // CRO
    // DINGO
    // DOT
    // EGLD
    // ELROND
    // EOS
    // FIL
    // FLOW
    // FLR
    // GOERLI
    // GLMR
    // HBAR
    // KDA
    // KINT
    // KSM
    // KUSAMA
    // LOOPRING
    // MCK
    // METIS
    // MOB
    // NEAR
    // POLKADOT
    // RON
    // SEPOLIA
    // SOL
    // SOLANA
    // STARKNET
    // TERNOA
    // TERRA
    // TEZOS
    // WAX
    // XCH
    // XDAI
    // XLM
    // XPRT
    // XRP
    // XTZ
    // ZILLIQA
  }

  // TODO: migrate to SDK [CoinSubClass] ticker/formatted getters
  CoinType? getCoinType(String chain, {String? coinSymbol}) {
    switch (chain) {
      case 'BTC':
      case 'BCH':
      case 'DOGE':
      case 'LTC':
        return CoinType.utxo;
      case 'TRX':
      case 'TRON':
        if (coinSymbol == null || coinSymbol == 'TRX') {
          return CoinType.trx;
        }
        return CoinType.trc20;
      case 'ETH':
        return CoinType.erc20;
      case 'BSC':
      case 'BNB':
        return CoinType.bep20;
      case 'ATOM':
        return CoinType.tendermint;
      case 'AVAX':
        return CoinType.avx20;
      case 'ETC':
        return CoinType.etc;
      case 'FTM':
        return CoinType.ftm20;
      case 'ARBITRUM':
      case 'ARB':
        return CoinType.arb20;
      case 'BASE':
        return CoinType.base20;
      case 'HARMONY':
        return CoinType.hrc20;
      case 'MATIC':
      case 'POL':
        return CoinType.plg20;
      case 'MOVR':
        return CoinType.mvr20;
      default:
        return null;
    }
  }

  /// Provides the base URL to the intermediate html page that is used to
  /// bypass CORS restrictions so that console.log and postMessage events
  /// can be received and handled.
  ///
  /// [providerUrl] becomes an iframe `src` inside the wallet's own origin, so
  /// it has to belong to an approved provider. Callers are expected to have
  /// checked it with [isAllowedFiatCheckoutUrl] already and to report a
  /// failure to the user; the throw here is the backstop for the ones that
  /// forget.
  static String fiatWrapperPageUrl(String providerUrl) {
    if (!isAllowedFiatCheckoutUrl(providerUrl)) {
      throw ArgumentError.value(
        providerUrl,
        'providerUrl',
        'not an approved fiat provider checkout URL',
      );
    }

    // Standard base64, percent-encoded. The `+` it can produce is decoded as
    // a space by the wrapper page's URLSearchParams and silently corrupts the
    // payload, so it has to be escaped -- but the encoding itself must stay
    // standard base64, because the wrapper page these builds actually talk to
    // is the one deployed at getOriginUrl(), which lags this code by however
    // long it takes someone to deploy production by hand. That deployed page
    // calls `atob` directly, and `atob` rejects base64url's `-` and `_`.
    // Percent-encoded standard base64 is understood by both the old page and
    // the new one; base64url is understood only by the new one.
    final encodedUrl = Uri.encodeComponent(
      base64Encode(utf8.encode(providerUrl)),
    );

    return '${getOriginUrl()}/assets/assets/'
        'web_pages/fiat_widget.html?fiatUrl=$encodedUrl';
  }

  /// Provides the URL to the checkout handler HTML page that posts the payment
  /// status received from the fiat provider to the Gleec Wallet app. The
  /// `window.opener.postMessage` function is used for this purpose, and should
  /// be handled by the Gleec Wallet app.
  static String checkoutCallbackUrl() {
    const pagePath = 'assets/assets/web_pages/checkout_status_redirect.html';
    return '${getOriginUrl()}/$pagePath';
  }

  /// Provides the URL to the checkout handler HTML page that posts the payment
  /// status received from the fiat provider to the Gleec Wallet app.
  static String successUrl(String accountReference) {
    final baseUrl = checkoutCallbackUrl();

    final queryString =
        {'account_reference': accountReference, 'status': 'success'}.entries
            .map<String>((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
            .join('&');

    return '$baseUrl?$queryString';
  }
}
