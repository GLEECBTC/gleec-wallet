# Gleec Wallet v0.11.0 Release Notes

Gleec Wallet 0.11.0 makes it faster to create and reopen a wallet, updates the
Wallet and Swap screens, and adds support for holding, sending and receiving
SOL and USDC on Solana. Eligible Bitcoin and TRON assets join LI.FI swaps.

## 🚀 New Features

- **Create and unlock a wallet in fewer steps** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637)) — Create a wallet without choosing a name or password first. Protect it using device unlock or a browser passkey where supported. The wallet offers to reopen the last wallet you used, with at most one automatic prompt. You can still sign out, switch wallets or restore from your recovery phrase.
- **Solana wallet support and Devnet swaps** ([@CharlVS], [#3655](https://github.com/GLEECBTC/gleec-wallet/pull/3655), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Hold, receive and send SOL and USDC on Solana. Exact-amount sends show the SOL fee before confirmation. Turn on **Show test coins** to try manual order-book swaps with eligible Solana Devnet assets.
- **Move a wallet between phones** ([@CharlVS], [#3624](https://github.com/GLEECBTC/gleec-wallet/pull/3624), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Transfer a wallet between iOS and Android using two QR scans and the displayed check code. Configured builds can also offer encrypted passkey backup.
- **Reuse a web passkey on eligible Windows and Linux devices** ([@CharlVS], [#3622](https://github.com/GLEECBTC/gleec-wallet/pull/3622), [#3623](https://github.com/GLEECBTC/gleec-wallet/pull/3623), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Link a supported existing web passkey to unlock the local wallet, including eligible FIDO2 security keys on Linux.
- **Bitcoin and TRON routes in Swap** ([@CharlVS], [#3654](https://github.com/GLEECBTC/gleec-wallet/pull/3654)) — Compare eligible LI.FI routes for BTC, BTC SegWit, TRX and supported TRC-20 tokens. Review shows the funding requirements and tells you when the pay asset requires a wallet that signs locally.

## 🎨 UI/UX Improvements

- **A redesigned Wallet home** ([@CharlVS], [#3646](https://github.com/GLEECBTC/gleec-wallet/pull/3646), [#3648](https://github.com/GLEECBTC/gleec-wallet/pull/3648)) — Phone shortcuts put Receive, Send, Swap and Buy under the balance. Asset rows show their network. Larger screens add search, 7-day price charts and a toolbar for adding assets. Wallet, coin details, Buy and Settings share light and dark styling and consistent fiat formatting.
- **Clearer swaps from quote to receipt** ([@CharlVS], [#3639](https://github.com/GLEECBTC/gleec-wallet/pull/3639), [#3640](https://github.com/GLEECBTC/gleec-wallet/pull/3640)) — The pair picker and review make the network and costs easier to see. Swap activity and the Wallet overview show progress and actions you need to take. Completed swaps refresh the affected balances when there is receipt evidence.
- **Direct access to a single receive address** ([@CharlVS], [#3657](https://github.com/GLEECBTC/gleec-wallet/pull/3657)) — Receive takes you straight to the QR code and copy controls when there is one destination. A picker appears when there are multiple choices, including Standard and verified GasFree on TRON.

## 🔒 Security and Recovery

- **Stronger encrypted wallet files** ([@CharlVS], [#3625](https://github.com/GLEECBTC/gleec-wallet/pull/3625), [#3645](https://github.com/GLEECBTC/gleec-wallet/pull/3645)) — New exports use Argon2id and AES-256-GCM and preserve the wallet's address derivation on restore. This version still reads older exports. To restore a new-format file, use 0.11.0 or later.
- **Clearer recovery after a device restore** ([@CharlVS], [#3630](https://github.com/GLEECBTC/gleec-wallet/pull/3630), [#3636](https://github.com/GLEECBTC/gleec-wallet/pull/3636)) — The app explains when this device cannot unlock a restored wallet and offers the appropriate recovery options. Interrupted credential setup keeps the previous access path available.
- **iOS backups exclude wallet secrets** ([@CharlVS], [#3626](https://github.com/GLEECBTC/gleec-wallet/pull/3626), [SDK#456](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/456)) — An iCloud or computer restore no longer brings back the wallet's encrypted recovery phrase. On a new or restored iPhone, use the recovery phrase or an independently saved encrypted wallet file and its password. The app removes old export copies left inside its own storage. Copies you saved or shared elsewhere stay available.
- **Windows and Linux wallet data move out of Documents** ([@CharlVS], [#3631](https://github.com/GLEECBTC/gleec-wallet/pull/3631), [SDK#458](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/458)) — On first launch the app verifies the copy into `%LOCALAPPDATA%\Gleec\kdf` on Windows or `$XDG_DATA_HOME/com.gleec.GleecDEX/kdf` on Linux (`~/.local/share` by default). If the copy fails it retries on a later launch. After the wallet opens from the new location and seven days have passed, the app can clean up unchanged files in the old copy. Use the new location for local backups.

## 🐛 Bug Fixes

- **Swap quotes and Max** ([@CharlVS], [#3638](https://github.com/GLEECBTC/gleec-wallet/pull/3638), [#3652](https://github.com/GLEECBTC/gleec-wallet/pull/3652)) — Quotes and swap starts stay with the wallet that requested them. A LI.FI Max can still be offered if the order book times out. Where a completed order-book receipt has the accepted quote, it shows the amount received after fees.
- **Portfolio valuation and price history** ([@CharlVS], [#3607](https://github.com/GLEECBTC/gleec-wallet/pull/3607), [#3634](https://github.com/GLEECBTC/gleec-wallet/pull/3634), [SDK#443](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/443)) — Wallet balances and valuations remain available when the price history is incomplete. Profit and loss appears when the data supports the calculation. Historical price requests use cached dates and retry with backoff.
- **Wallet transfers and update prompts** ([@CharlVS], [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635)) — An uncertain send retains the information needed to check its outcome. Dismissing an optional update keeps it dismissed for the current session.
- **Reduced motion and support links** ([@CharlVS], [#3629](https://github.com/GLEECBTC/gleec-wallet/pull/3629), [#3651](https://github.com/GLEECBTC/gleec-wallet/pull/3651)) — Desktop honors the system's reduced-motion preference from the first frame. Server errors point users to Gleec support.

## 🔧 SDK Updates

- **Faster native Electrum connections** and a higher open-file limit improve asset activation, balance loading and UTXO history. Native builds can use compatible secure WebSocket servers with a fallback to SSL. [SDK#459](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/459) · [SDK#460](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/460)
- **Asset activation retries back off** after three matching failures. Enabling the asset manually tries again immediately, and switching wallets clears the backoff. [#3647](https://github.com/GLEECBTC/gleec-wallet/pull/3647) · [SDK#461](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/461)

## Compatibility and Known Limits

- Solana supports wallet operations for classic assets. Mainnet trading, mixed-network Solana trading, Solana market-maker automation, SPL Send Max, Token-2022 and Trezor support remain unavailable. Recent Solana history can be incomplete when the engine reaches a transaction format it cannot read.
- Order-book Activity and History can show the gross received amount while the receipt shows the amount after fees. [#3656](https://github.com/GLEECBTC/gleec-wallet/issues/3656)

[Full changelog](https://github.com/GLEECBTC/gleec-wallet/compare/0.10.0...0.11.0)
