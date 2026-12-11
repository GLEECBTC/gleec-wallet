# Gleec Wallet v0.11.0 Release Notes

Gleec Wallet 0.11.0 makes it faster to create and reopen a wallet, adds device
unlock and passkeys, and locks the wallet when you leave the app. It updates the
Wallet and Swap screens and adds support for holding, sending and receiving SOL
and USDC on Solana. Eligible Bitcoin and TRON assets join LI.FI swaps. Wallet
secrets no longer go into iPhone backups or the Windows Documents folder, and
encrypted wallet files use stronger protection.

## 🚀 New Features

- **Create a wallet in one step** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637)) — "Create a new wallet" creates the wallet straight away, without asking for a name or password. The app names it "Gleec Wallet" ("Gleec Wallet 2", and so on) and generates a strong password, which you can replace in Settings > Security. You can also rename the wallet there.
  - Where the device supports device unlock, creating the wallet turns it on with one system prompt. If you cancel that prompt, the wallet is created without a lock.
  - A "Finish setting up your wallet" card leads you to turn on a wallet lock and back up your recovery phrase. Until a lock is on, anyone who can open this device or browser profile can open the wallet.
  - Where the browser or phone supports it, the app asks your password manager to save the generated password. A saved password helps you unlock this wallet. Keep a separate recovery method, such as the recovery phrase or an encrypted wallet file and its password.
  - If a generated password wasn't saved to a password manager, the app asks you to choose your own before downloading an encrypted wallet file, so you know the password that opens it.
  - When you're signed out, the Wallet tab opens on wallet setup: your saved wallets, Create and Import. Explore prices lets you look around first.
- **Device unlock, passkeys and automatic lock** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3636](https://github.com/GLEECBTC/gleec-wallet/pull/3636), [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637), [#3642](https://github.com/GLEECBTC/gleec-wallet/pull/3642)) — Unlock a wallet with your device's biometrics or screen lock (Windows Hello on Windows), or with a passkey in the web app. Opening the app takes you straight to unlocking the wallet you last used, unless you signed out, with at most one automatic prompt.
  - **Wallets with a password, device unlock or a passkey now lock when you leave the app.** This includes existing password wallets. The default is after 30 seconds. You can choose Immediately, 5 minutes or 15 minutes in Settings > Security. Hardware wallets, and wallets created in one step without a lock, don't lock.
  - When you leave, the app covers wallet content and closes recovery phrase and private key screens, whatever the wallet type. It doesn't start new transactions until you return. On phones and tablets this happens as you switch apps. On desktop and web it happens once the window or tab is hidden.
  - Existing wallets keep their password. Switch them to device unlock or a passkey in Settings > Security. Sensitive actions such as revealing the recovery phrase can then be confirmed the same way.
  - Linux has no device unlock. There, a wallet created in one step keeps its generated password in the system keyring, or in the app's own storage when no keyring is running.
  - Passkey unlock in the browser also works with Android passkey managers that open full screen, such as KeePassDX.
  - Device unlock and passkey unlock protect access to your wallet. Create a separate backup for recovery.
- **Reuse a web passkey in the apps** ([@CharlVS], [#3622](https://github.com/GLEECBTC/gleec-wallet/pull/3622), [#3623](https://github.com/GLEECBTC/gleec-wallet/pull/3623), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Link a supported existing web passkey to unlock the wallet on eligible Android, iPhone, iPad, Mac, Windows and Linux devices. iPhone and iPad need iOS 18 or later, and a Mac needs macOS 15 or later. Linux requires a compatible USB FIDO2 security key.
- **Move a wallet between phones** ([@CharlVS], [#3624](https://github.com/GLEECBTC/gleec-wallet/pull/3624), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Transfer a wallet between iOS and Android using two QR scans and the displayed check code. Configured builds can also create and restore encrypted passkey backups.
- **Solana wallet support and Devnet swaps** ([@CharlVS], [#3611](https://github.com/GLEECBTC/gleec-wallet/pull/3611), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635), [#3655](https://github.com/GLEECBTC/gleec-wallet/pull/3655), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Hold, receive and send SOL and USDC on Solana (USDC-SOL). Each wallet has one Solana address, and network fees are set automatically. The app bundles the updatable catalog with mainnet and Devnet assets ([SDK#463](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/463)).
  - Sends show the network fee separately from any SOL deposit needed to create the recipient's token account. They accept an optional memo of up to 256 bytes, and either a wallet address or a token account for that token.
  - A send is checked again just before you confirm. If anything changed, you review the new details first.
  - If the app can't tell whether a send reached the network, it keeps the send pending and shows its signature with an explorer link. It never resends on its own.
  - In a multi-address (HD) wallet, the Solana address matches the first account Phantom shows for the same recovery phrase. Private-key export includes it.
  - To try manual order-book swaps with eligible Solana Devnet assets, turn on **Show test coins** in Settings. Mainnet SOL and USDC-SOL remain wallet-only.
- **Bitcoin and TRON routes in Swap** ([@CharlVS], [#3654](https://github.com/GLEECBTC/gleec-wallet/pull/3654)) — LI.FI routes now include BTC, BTC SegWit, TRX and TRC-20 tokens, as pay or receive assets. The engine sets which pairs qualify, the Max amount and the funding needed. Review names the Bitcoin and TRON steps of a route.
  - Paying with Bitcoin or TRON needs a wallet that signs on this device. Review explains this to hardware-wallet users and suggests another pay asset.
  - A TRON transfer that fails on-chain shows as reverted. A Bitcoin payment that hasn't confirmed yet shows as "may still confirm", and asks you to wait.

## 🎨 UI/UX Improvements

- **A redesigned Wallet home** ([@CharlVS], [#3646](https://github.com/GLEECBTC/gleec-wallet/pull/3646), [#3648](https://github.com/GLEECBTC/gleec-wallet/pull/3648)) — On phones, Receive, Send, Swap and Buy sit under the balance. Send and Receive ask for the asset, then open its page with the action started, so the backup and activation checks still apply.
  - Each asset row shows its network (for example ERC-20 or TRC-20), so the same token on two networks can be told apart. Long-press a row (right-click on desktop) for Send, Receive, Swap, details or Disable.
  - Every price and amount uses one number format, whatever your device's region, such as `$60,251.14`, never `$60 251,14`. Very small prices collapse their zeros, as in `$0.0₅5123`.
  - An empty wallet explains how to add crypto and highlights Receive. Hiding zero balances tells you how many assets are hidden.
  - Add assets moved to the end of the list, and feedback moved to the header. Neither floats over your balances any more. Navigation labels shrink to fit instead of being cut off.
  - Tablets and desktop get the same wallet home, with a search field, a 7-day price chart per asset and Add assets in the toolbar. It replaces the statistics cards and table.
  - The wallet, coin details, Buy and Settings screens now share Swap's light and dark styling.
- **Clearer wallet screens** ([@CharlVS], [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637), [#3645](https://github.com/GLEECBTC/gleec-wallet/pull/3645)) — The sign-in, lock, recovery and Security settings screens were redesigned. The app now says "recovery phrase" instead of "seed phrase", and "Sign out" instead of "Log out".
  - Removing a wallet moved into each wallet's options menu and Settings > Security. If the recovery phrase isn't backed up, removal offers the backup first. It stays disabled until you confirm the wallet can't be recovered without the phrase.
  - Switching or recovering a wallet from the lock screen asks before signing you out.
  - Wallets that an earlier version marked as backed up ask you to confirm the recovery phrase once. An exported wallet file alone doesn't count as a backup.
  - Sign-in no longer shows the multi-address switch. Each wallet opens with the type it was last opened with, so its addresses stay the same. "Can't find your coins?" advises choosing the same type when you import.
- **Swap form, picker and review** ([@CharlVS], [#3639](https://github.com/GLEECBTC/gleec-wallet/pull/3639), [#3611](https://github.com/GLEECBTC/gleec-wallet/pull/3611), [#3661](https://github.com/GLEECBTC/gleec-wallet/pull/3661)) — The asset picker can filter by network. The form says what it's checking while an estimate loads. It follows the best-ranked quote as options arrive and keeps a manual choice while that offer is available.
  - Review lists each figure that changed since you last saw it, old and new. The final button reads "Confirm swap", or "Approve exactly … and swap" when a token approval is needed.
  - Peer-to-peer swap reviews show how much of each fee currency to keep in the wallet on top of the amount you swap. They also remind you to keep Gleec open until the swap finishes.
- **Swap progress and recent swaps** ([@CharlVS], [#3640](https://github.com/GLEECBTC/gleec-wallet/pull/3640)) — Waiting, action-required, completed and failed swaps look the same in Activity and on the Wallet home. The Wallet home lists swaps in progress and completed or attention-needed swaps you haven't opened yet. A completed swap with a receipt refreshes the affected balances and links to the asset you received.
- **Direct access to a single receive address** ([@CharlVS], [#3657](https://github.com/GLEECBTC/gleec-wallet/pull/3657)) — With one receive address, Receive goes straight to the QR code and copy controls. A picker appears when there are several choices, such as Standard and verified GasFree on TRON. The backup reminder still appears before an address is shown.

## 🔒 Security and Recovery

- **Stronger encrypted wallet files** ([@CharlVS], [#3625](https://github.com/GLEECBTC/gleec-wallet/pull/3625), [#3645](https://github.com/GLEECBTC/gleec-wallet/pull/3645)) — "Download as file" now protects the file with Argon2id and AES-256-GCM. The password is much slower to guess, and any change to the file is detected. The file records the wallet type, so importing it restores the same addresses without asking.
  - Files from earlier versions still import. They don't record the type, so you choose it. The app then suggests downloading a new file and deleting the old one.
  - A damaged or cut-off file, or one made by a newer version, is explained before you type a password.
  - Protecting or opening a file can take a few seconds on slower devices. The buttons show progress meanwhile.
  - Restoring a new-format file needs 0.11.0 or later.
  - Changing the wallet password doesn't change the password of files you've already downloaded.
- **Clearer recovery after a device restore** ([@CharlVS], [#3630](https://github.com/GLEECBTC/gleec-wallet/pull/3630), [#3636](https://github.com/GLEECBTC/gleec-wallet/pull/3636)) — A backup restore or move to a new device brings back the wallet's files but not this device's unlock. Sign-in now explains that instead of showing a bare password field.
  - For a wallet whose password was generated for it, sign-in leads with the recovery phrase. It also offers the saved password if a password manager may hold it. A password you chose yourself is still asked for.
  - A failed unlock never suggests a password you never saw.
  - A password change or new unlock method that is interrupted (storage failure, app suspended, repeated requests) keeps the previous unlock working.
- **iOS backups exclude wallet secrets** ([@CharlVS], [#3626](https://github.com/GLEECBTC/gleec-wallet/pull/3626), [SDK#456](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/456)) — iCloud and computer backups of an iPhone no longer include the wallet's encrypted recovery phrase, as on Android. A new or restored iPhone starts without the wallet. Restore it with the recovery phrase, or with an encrypted wallet file you saved and its password.
  - At start-up, the app deletes copies that earlier exports left inside its own storage. These include "Download all keys" files from 0.9.5 and 0.9.6, which held private keys unencrypted, and "Download as file" wallet files. Copies you shared or saved elsewhere are not affected.
  - macOS is unchanged: Time Machine backups stay on disks you control.
- **Windows and Linux wallet data move out of Documents** ([@CharlVS], [#3631](https://github.com/GLEECBTC/gleec-wallet/pull/3631), [SDK#458](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/458)) — The encrypted recovery phrase and swap data move from `Documents\.kdf` to `%LOCALAPPDATA%\Gleec\kdf` on Windows, or `$XDG_DATA_HOME/com.gleec.GleecDEX/kdf` on Linux (`~/.local/share` by default, owner-only). Windows often backs Documents up to OneDrive, which uploaded this data and synced its databases while they were being written.
  - On the first start, the app sets the old folder aside as `.kdf.moved`, copies the data and checks every file. It leaves a `README.txt` in `Documents\.kdf` that says where the data went. If the copy can't finish, for example because OneDrive is offline, the old folder goes back. The wallet keeps working from Documents, and the next start tries again.
  - Seven days after the wallet first opens from the new folder, the app removes unchanged files from `.kdf.moved`.
  - If you back up `Documents\.kdf` yourself, back up the new folder or your recovery phrase instead. Computers that share one wallet through OneDrive should all be updated within that week.
- **Web app runs only its own scripts** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612)) — The web app now tells the browser to run only its own scripts, which limits what injected code could do.

## 🐛 Bug Fixes

- **Typed recovery phrases keep their wallet type** ([@CharlVS], [#3645](https://github.com/GLEECBTC/gleec-wallet/pull/3645)) — In 0.10.0, typing a recovery phrase into Import could switch the wallet type to Legacy while the last word was still incomplete. It stayed there, which restored different addresses. The type now stays multi-address (HD) once the phrase is valid, unless you choose Legacy. Wallets that already open as Legacy keep doing so.
  - When recovering a known wallet, the app preselects its wallet type. If a restore stops partway through, retry with the same wallet name, recovery phrase, password and type.
  - After a recovery-phrase restore in a supported browser, you can set up passkey unlock or keep using your password.
- **Swap quotes and Max** ([@CharlVS], [#3638](https://github.com/GLEECBTC/gleec-wallet/pull/3638), [#3652](https://github.com/GLEECBTC/gleec-wallet/pull/3652)) — Quotes, amounts and swap starts stay with the wallet that requested them. A pair or amount isn't carried over to another wallet. Estimates from each source appear as they arrive instead of waiting for the slowest.
  - Max no longer fails while it waits on an order book that doesn't answer. It uses the LI.FI amount instead, and a failed Max gives every source's reason.
  - Screen readers announce an applied Max once, not again on every price refresh.
  - When a completed order-book swap's receipt has the accepted quote, it shows what arrived after fees, not the gross amount.
- **Swap details progress** ([@CharlVS], [#3615](https://github.com/GLEECBTC/gleec-wallet/pull/3615)) — A peer-to-peer swap's details page no longer shows success before the swap has finished, or after a late failure. Progress stays below 100% until the swap completes, and the elapsed time stops when it ends.
- **Portfolio valuation and price history** ([@CharlVS], [#3607](https://github.com/GLEECBTC/gleec-wallet/pull/3607), [#3634](https://github.com/GLEECBTC/gleec-wallet/pull/3634), [SDK#448](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/448)) — Portfolio value and profit/loss stay available when some price history is missing. They say how many assets they leave out ("Excludes 2 assets that couldn't be valued"). When nothing can be valued, they show "Not available right now" instead of zero.
  - Profit/loss is no longer calculated from an invented historical cost when a purchase or sale price is missing.
  - Coins priced only by CoinPaprika, such as BTCZ, LCC and DINGO, no longer request a year of price history every minute. Past days' prices stay cached, and a failing coin is retried after 1, 1, 2, 2, 4… minutes, up to hourly.
  - Totals no longer mix data from a wallet you've switched away from.
- **Update prompts** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635)) — "Remind me later" hides only that version for the rest of the session, even as you move between screens. The app keeps checking, so a newer or required update is still offered. Closing the prompt with the back gesture counts as "Remind me later", and a prompt that couldn't be shown no longer blocks later ones.
- **Buy Crypto when the provider struggles** ([@CharlVS], [#3611](https://github.com/GLEECBTC/gleec-wallet/pull/3611), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635)) — Payment methods whose quotes load stay available when another method's quote fails. An unreachable provider reads "Buying crypto is temporarily unavailable", while a provider's own refusal shows its reason. A brief outage while a payment is checked no longer marks it as failed.
- **Reduced motion on macOS and Windows** ([@CharlVS], [#3629](https://github.com/GLEECBTC/gleec-wallet/pull/3629)) — The app reads the system's reduce-motion setting before it draws its first screen, instead of shortly after start-up.
- **TRON send fees** ([@CharlVS], [SDK#457](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/457)) — The engine now prices TRX and TRC-20 transfers correctly when the free daily bandwidth doesn't cover the whole transaction. A TRX Max send is no longer refused for leaving too little for its fee.
- **Server-connection error** ([@CharlVS], [#3651](https://github.com/GLEECBTC/gleec-wallet/pull/3651)) — The message no longer sends you to the Komodo Platform Discord. It suggests trying again later, or contacting support if the problem continues.
- **Closing the app on Windows** ([@CharlVS], [#3674](https://github.com/GLEECBTC/gleec-wallet/pull/3674), [SDK#472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472)) — The app now finishes shutting the wallet down before it closes the window and the in-app browser, and closing it leaves no wallet engine process running.
- **Bundled coin list in Settings** ([@CharlVS], [#3670](https://github.com/GLEECBTC/gleec-wallet/pull/3670)) — Settings > Coin Assets labelled the coin list in use "Bundled", even after an update had replaced it. Bundled now shows the commit built into the app, and a new Active row shows the one in use.

## 🔧 SDK Updates

- **Faster native Electrum connections** ([@CharlVS], [SDK#459](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/459), [SDK#460](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/460)) — The native apps reach Electrum servers over secure WebSocket through a local bridge, falling back to SSL. On iOS, macOS, Linux and 64-bit Android they also raise the open-file limit before the engine starts. Asset activation, first balances and UTXO history load faster.
- **Asset activation retries back off** ([@CharlVS], [#3647](https://github.com/GLEECBTC/gleec-wallet/pull/3647), [SDK#461](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/461)) — A coin whose activation keeps failing, such as CLC, which has no servers configured, is no longer retried several times a minute for the whole session. After three identical failures the wallet waits 1 minute, then 2, 4 and so on up to 30. Enabling the coin yourself tries again at once, and switching wallets starts over.
- **The desktop wallet engine no longer gets credentials on its command line** ([@CharlVS], [SDK#448](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/448), [SDK#472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472), [#3674](https://github.com/GLEECBTC/gleec-wallet/pull/3674)) — Earlier versions started the engine as a separate helper program and gave it its startup settings, including credentials, on its command line.
  - On macOS and Linux the app now loads the engine as a library. If the engine library is missing, the app says "The bundled wallet engine could not be loaded. Reinstall or update the app."
  - On Windows the app starts its own bundled `kdf.exe` and hands it the startup settings through a pipe that only the current user can open. The app owns that process and stops it when it closes.
- **Price lookups recover from a stalled feed** ([@CharlVS], [SDK#450](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/450)) — A request to the price feed now times out after 30 seconds. Prices recover without restarting the app.

## 💻 Platform and Build Changes

- **Flutter 3.50 and Dart 3.14** ([@CharlVS], [#3615](https://github.com/GLEECBTC/gleec-wallet/pull/3615), [#3628](https://github.com/GLEECBTC/gleec-wallet/pull/3628)) — The app and its bundled SDK build with Flutter 3.50.0 and Dart 3.14.0. Android builds use AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20 and JDK 21. Docker builds install the Flutter version pinned for the project.
- **Linux builds need libfido2 headers** ([@CharlVS], [#3623](https://github.com/GLEECBTC/gleec-wallet/pull/3623)) — Install `libfido2-dev` before `flutter build linux`. The bundle loads libfido2 only when it's used and gains no new runtime dependency. The release check refuses a bundle built without the headers.
- **Swift Package Manager for Apple builds** — iOS and macOS package the wallet engine using checksum-verified XCFrameworks. CocoaPods still handles plugins that require it. [@CharlVS] · [#3666](https://github.com/GLEECBTC/gleec-wallet/pull/3666) · [SDK#469](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/469)

## Compatibility and Known Limits

- **Going back to 0.10.0.** Earlier versions can't open the new encrypted wallet files. A wallet created in one step opens there only with its password, which you may never have seen; otherwise restore it with its recovery phrase. On Windows and Linux, earlier versions look in the old Documents folder and won't find wallets that 0.11.0 has moved.
- **Solana.** Manual order-book swaps are limited to eligible Devnet assets. Mixed-network trading, Solana market maker automation, Max for USDC and other SPL tokens, Token-2022 tokens and hardware wallets remain unavailable.
  - History stops at the first transaction in Solana's newer version 1 format, so later transactions, including many recent USDC transfers, may be missing. Balances are not affected.
  - In the web app, Solana history shows only recent transactions. The public node that browsers can use doesn't keep older ones.
- **Bitcoin and TRON swaps.** Selling a TRC-20 token with no TRX in the wallet is refused before quoting, even when staked energy would cover the fee.
- **ZEC and ARRR can't be sent.** After recent upgrades, the Zcash (NU7) and Pirate Chain networks accept only newer transaction formats than this engine builds. The app refuses those sends instead of broadcasting transactions the network would reject. Balances keep working, and both coins are wallet-only.
- **Order-book swap amounts.** Activity and History can show the gross received amount while the receipt shows the amount after fees. [#3656](https://github.com/GLEECBTC/gleec-wallet/issues/3656)
- **Windows device unlock after a restore.** Device unlock can't be turned back on for wallet data restored onto another Windows computer. The wallet opens with its password or recovery phrase.
- **Buy Crypto.** Purchases depend on the payment provider's service. While it refuses the wallet's requests, Buy shows that buying is temporarily unavailable. [#3559](https://github.com/GLEECBTC/gleec-wallet/issues/3559)

[Full changelog](https://github.com/GLEECBTC/gleec-wallet/compare/0.10.0...0.11.0)
