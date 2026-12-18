# Gleec Wallet v0.11.0 Release Notes

Gleec Wallet 0.11.0 makes it faster to create and reopen a wallet, adds device
unlock and passkeys, and locks the wallet when you leave the app. It updates the
Wallet and Swap screens and adds support for holding, sending and receiving SOL
and USDC on Solana. Eligible Bitcoin and TRON assets join LI.FI swaps. Wallet
secrets no longer go into iPhone backups or the Windows Documents folder, and
encrypted wallet files use stronger protection.

## 🚀 New Features

- **Create a wallet in one step** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637), [#3702](https://github.com/GLEECBTC/gleec-wallet/pull/3702), [#3731](https://github.com/GLEECBTC/gleec-wallet/pull/3731)) — "Create a new wallet" creates the wallet straight away, without asking for a name or password. The app names it "Gleec Wallet" ("Gleec Wallet 2", and so on) and generates a strong password, which you can replace in Settings > Security. You can also rename the wallet there.
  - Where the device supports device unlock, creating the wallet turns it on: one system prompt on iPhone, iPad and Mac, and two on Android and Windows, where the second checks that the password was stored. If you cancel a prompt, the wallet is created without a lock.
  - A "Finish setting up your wallet" card leads you to turn on a wallet lock and back up your recovery phrase. Until a lock is on, anyone who can open this device or browser profile can open the wallet.
  - Where the browser or phone supports it, the app asks your password manager to save the generated password. A saved password helps you unlock this wallet. Keep a separate recovery method, such as the recovery phrase or an encrypted wallet file and its password.
  - If a generated password wasn't saved to a password manager, the app asks you to choose your own before downloading an encrypted wallet file, so you know the password that opens it.
  - When you're signed out, the Wallet tab opens on wallet setup: your saved wallets, Create and Import. Explore prices lets you look around first.
- **Device unlock, passkeys and automatic lock** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3636](https://github.com/GLEECBTC/gleec-wallet/pull/3636), [#3637](https://github.com/GLEECBTC/gleec-wallet/pull/3637), [#3642](https://github.com/GLEECBTC/gleec-wallet/pull/3642), [#3664](https://github.com/GLEECBTC/gleec-wallet/pull/3664), [#3701](https://github.com/GLEECBTC/gleec-wallet/pull/3701), [#3727](https://github.com/GLEECBTC/gleec-wallet/pull/3727)) — Unlock a wallet with your device's biometrics or screen lock (Windows Hello on Windows), or with a passkey in the web app. Opening the app takes you straight to unlocking the wallet you last used, unless you signed out, with at most one automatic prompt.
  - This replaces the Quick Login switch: every wallet now opens this way, so sign-in no longer shows the switch.
  - **Wallets with a password, device unlock or a passkey now lock when you leave the app.** This includes existing password wallets. The default is after 30 seconds. You can choose Immediately, 5 minutes or 15 minutes in Settings > Security. Hardware wallets, and wallets created in one step without a lock, don't lock.
  - When you leave, the app covers wallet content and closes recovery phrase and private key screens, whatever the wallet type. It doesn't start new transactions until you return. On phones and tablets this happens as you switch apps. On desktop and web it happens once the window or tab is hidden. It also holds if you leave right after entering your password to show the recovery phrase.
  - Existing wallets keep their password. Switch them to device unlock or a passkey in Settings > Security. Sensitive actions such as revealing the recovery phrase can then be confirmed the same way.
  - Linux has no device unlock. There, a wallet created in one step keeps its generated password in the system keyring, or in the app's own storage when no keyring is running.
  - Passkey unlock in the browser also works with Android passkey managers that open full screen, such as KeePassDX.
  - Device unlock and passkey unlock protect access to your wallet. Create a separate backup for recovery.
- **Reuse a web passkey in the apps** ([@CharlVS], [#3622](https://github.com/GLEECBTC/gleec-wallet/pull/3622), [#3623](https://github.com/GLEECBTC/gleec-wallet/pull/3623), [#3643](https://github.com/GLEECBTC/gleec-wallet/pull/3643), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660), [#3678](https://github.com/GLEECBTC/gleec-wallet/pull/3678)) — Link a supported existing web passkey to unlock the wallet on eligible Android, iPhone, iPad, Mac, Windows and Linux devices. iPhone and iPad need iOS 18 or later, and a Mac needs macOS 15 or later. Linux requires a compatible USB FIDO2 security key.
  - If the passkey manager reports an error or setup is interrupted, the app says so and lets you try again. Your password keeps working.
- **Move a wallet between phones** ([@CharlVS], [#3624](https://github.com/GLEECBTC/gleec-wallet/pull/3624), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Transfer a wallet between iOS and Android using two QR scans and the displayed check code. Configured builds can also create and restore encrypted passkey backups.
- **Solana wallet support and Devnet swaps** ([@CharlVS], [#3611](https://github.com/GLEECBTC/gleec-wallet/pull/3611), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635), [#3655](https://github.com/GLEECBTC/gleec-wallet/pull/3655), [#3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)) — Hold, receive and send SOL and USDC on Solana (USDC-SOL). Each wallet has one Solana address, and network fees are set automatically. The app bundles the updatable catalog with mainnet and Devnet assets ([SDK#463](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/463)).
  - Sends show the network fee separately from any SOL deposit needed to create the recipient's token account. They accept an optional memo of up to 256 bytes, and either a wallet address or a token account for that token.
  - A send is checked again just before you confirm. If anything changed, you review the new details first.
  - If the app can't tell whether a send reached the network, it keeps the send pending and shows its signature with an explorer link. It never resends on its own.
  - In a multi-address (HD) wallet, the Solana address matches the first account Phantom shows for the same recovery phrase. Private-key export includes it.
  - To try manual order-book swaps with eligible Solana Devnet assets, turn on **Show test coins** in Settings. Mainnet SOL and USDC-SOL remain wallet-only.
- **Bitcoin and TRON routes in Swap** ([@CharlVS], [#3654](https://github.com/GLEECBTC/gleec-wallet/pull/3654), [#3683](https://github.com/GLEECBTC/gleec-wallet/pull/3683), [#3730](https://github.com/GLEECBTC/gleec-wallet/pull/3730)) — LI.FI routes now include BTC, BTC SegWit, TRX and TRC-20 tokens, as pay or receive assets. The engine sets which pairs qualify, the Max amount and the funding needed. Review names the Bitcoin and TRON steps of a route.
  - Coin pages and the Wallet home's long-press menu offer Swap for TRX, TRC-20 tokens and other wallet-only assets that a route accepts. Hardware wallets still don't get Swap there.
  - Paying with Bitcoin or TRON needs a wallet that signs on this device. Review explains this to hardware-wallet users and suggests another pay asset.
  - Selling a TRC-20 token, such as USDT on TRON, shows an estimated LI.FI price before the wallet holds TRX for network fees. Until TRX arrives the button reads "Not enough TRX" and Review stays closed; the swap then gets a firm price, which may differ.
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
- **Swap progress and recent swaps** ([@CharlVS], [#3640](https://github.com/GLEECBTC/gleec-wallet/pull/3640), [#3690](https://github.com/GLEECBTC/gleec-wallet/pull/3690)) — Waiting, action-required, completed and failed swaps look the same in Activity and on the Wallet home. The Wallet home lists swaps in progress and completed or attention-needed swaps you haven't opened yet. A completed swap with a receipt refreshes the affected balances and links to the asset you received.
  - When a LI.FI swap reverts on chain, the message says the price most likely moved past your slippage limit and suggests raising slippage before you try again. The asset you were selling stays in the wallet; only the network fee is spent.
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
- **Copied recovery phrases and private keys leave the clipboard** ([@CharlVS], [#3713](https://github.com/GLEECBTC/gleec-wallet/pull/3713), [#3729](https://github.com/GLEECBTC/gleec-wallet/pull/3729)) — Copying a recovery phrase or private key marks the copy as sensitive and clears it from the clipboard about a minute later, unless something else was copied since. The confirmation asks you to paste within a minute.
  - Android 13 and later hide the copy in the clipboard preview. On Android the copy is cleared once the wallet is back in front, because Android lets only the app in front check the clipboard.
  - iPhone and iPad keep the copy off your other Apple devices, and it expires after a minute even if the wallet is closed. Macs also keep it off your other devices and ask clipboard managers not to show or keep it.
  - Windows keeps the copy out of clipboard history and off cloud clipboard, and clears it after a minute. On the web and Linux, copying works as before.
  - Copying the phrase still doesn't count as backing it up.
- **Recovery phrases and private keys stay out of screen captures** ([@CharlVS], [#3710](https://github.com/GLEECBTC/gleec-wallet/pull/3710), [#3728](https://github.com/GLEECBTC/gleec-wallet/pull/3728)) — While the recovery phrase, its confirmation step or a private key is on screen, the wallet keeps it out of screenshots, recordings and screen shares as far as the system allows.
  - Android blocks screenshots and recordings of these screens.
  - iPhone and iPad can't block them, so the secret is hidden while the screen is recorded or shared, and after a screenshot the wallet asks you to delete it.
  - Macs ask the system to leave the window out of captures, but on macOS 15 and later some capture apps can still include it.
  - Windows leaves the window out of screenshots, recordings and screen shares. Windows 10 before version 2004 shows it black in them instead.
  - Linux can't do this: neither X11 nor Wayland lets an app keep its window out of a capture.
- **Web app runs only its own scripts** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612)) — The web app now tells the browser to run only its own scripts, which limits what injected code could do.

## 🐛 Bug Fixes

- **Typed recovery phrases keep their wallet type** ([@CharlVS], [#3645](https://github.com/GLEECBTC/gleec-wallet/pull/3645), [#3664](https://github.com/GLEECBTC/gleec-wallet/pull/3664)) — In 0.10.0, typing a recovery phrase into Import could switch the wallet type to Legacy while the last word was still incomplete. It stayed there, which restored different addresses. The type now stays multi-address (HD) once the phrase is valid, unless you choose Legacy. Wallets that already open as Legacy keep doing so.
  - When recovering a known wallet, the app preselects its wallet type. If a restore stops partway through, retry with the same wallet name, recovery phrase, password and type.
  - After a recovery-phrase restore in a supported browser, you can set up passkey unlock or keep using your password.
- **Swap quotes and Max** ([@CharlVS], [#3638](https://github.com/GLEECBTC/gleec-wallet/pull/3638), [#3652](https://github.com/GLEECBTC/gleec-wallet/pull/3652)) — Quotes, amounts and swap starts stay with the wallet that requested them. A pair or amount isn't carried over to another wallet. Estimates from each source appear as they arrive instead of waiting for the slowest.
  - Max no longer fails while it waits on an order book that doesn't answer. It uses the LI.FI amount instead, and a failed Max gives every source's reason.
  - Screen readers announce an applied Max once, not again on every price refresh.
  - When a completed order-book swap's receipt has the accepted quote, it shows what arrived after fees, not the gross amount.
- **Swap details progress** ([@CharlVS], [#3615](https://github.com/GLEECBTC/gleec-wallet/pull/3615)) — A peer-to-peer swap's details page no longer shows success before the swap has finished, or after a late failure. Progress stays below 100% until the swap completes, and the elapsed time stops when it ends.
- **Portfolio valuation and price history** ([@CharlVS], [#3607](https://github.com/GLEECBTC/gleec-wallet/pull/3607), [#3634](https://github.com/GLEECBTC/gleec-wallet/pull/3634), [SDK#448](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/448), [SDK#490](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/490), [SDK#491](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/491)) — Portfolio value and profit/loss stay available when some price history is missing. They say how many assets they leave out ("Excludes 2 assets that couldn't be valued"). When nothing can be valued, they show "Not available right now" instead of zero.
  - Profit/loss is no longer calculated from an invented historical cost when a purchase or sale price is missing.
  - Coins priced only by CoinPaprika, such as BTCZ, LCC and DINGO, no longer request a year of price history every minute. Past days' prices stay cached, and a failing coin is retried after 1, 1, 2, 2, 4… minutes, up to hourly.
  - Coins whose Binance trading has stopped, such as KMD, show a price and 24-hour change again, taken from the other price sources. A coin CoinGecko no longer updates, such as MCL, shows no price instead of one from months ago.
  - Totals no longer mix data from a wallet you've switched away from.
- **Update prompts** ([@CharlVS], [#3612](https://github.com/GLEECBTC/gleec-wallet/pull/3612), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635), [#3707](https://github.com/GLEECBTC/gleec-wallet/pull/3707)) — "Remind me later" hides only that version for the rest of the session, even as you move between screens. The app keeps checking, so a newer or required update is still offered. Closing the prompt with the back gesture counts as "Remind me later", and a prompt that couldn't be shown no longer blocks later ones. On the web, the reload after you confirm an update no longer asks "Reload site?" first.
- **Buy Crypto when the provider struggles** ([@CharlVS], [#3611](https://github.com/GLEECBTC/gleec-wallet/pull/3611), [#3635](https://github.com/GLEECBTC/gleec-wallet/pull/3635), [#3700](https://github.com/GLEECBTC/gleec-wallet/pull/3700)) — Payment methods whose quotes load stay available when another method's quote fails. An unreachable provider, or one that refuses all of the wallet's requests, reads "Buying crypto is temporarily unavailable", while a provider's refusal of a particular request shows its reason. A brief outage while a payment is checked no longer marks it as failed.
- **Reduced motion on macOS and Windows** ([@CharlVS], [#3629](https://github.com/GLEECBTC/gleec-wallet/pull/3629)) — The app reads the system's reduce-motion setting before it draws its first screen, instead of shortly after start-up.
- **TRON send fees** ([@CharlVS], [SDK#457](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/457)) — The engine now prices TRX and TRC-20 transfers correctly when the free daily bandwidth doesn't cover the whole transaction. A TRX Max send is no longer refused for leaving too little for its fee.
- **Server-connection error** ([@CharlVS], [#3651](https://github.com/GLEECBTC/gleec-wallet/pull/3651)) — The message no longer sends you to the Komodo Platform Discord. It suggests trying again later, or contacting support if the problem continues.
- **When the wallet can't start** ([@CharlVS], [#3707](https://github.com/GLEECBTC/gleec-wallet/pull/3707)) — If the wallet engine or the app fails to start, a screen says so and what to do next, instead of the launch screen staying up. It warns against uninstalling the app, or on the web clearing the site's data, without your recovery phrases, since that deletes the wallets stored there. Contact support opens an email with the error and the app's version. On the web, Try again reloads the page; the installed apps ask you to close and reopen them.
- **Closing the app on Windows** ([@CharlVS], [#3674](https://github.com/GLEECBTC/gleec-wallet/pull/3674), [SDK#472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472)) — The app now finishes shutting the wallet down before it closes the window and the in-app browser, and closing it leaves no wallet engine process running.
- **Starting with a C system locale** ([@DeckerSU], [#3686](https://github.com/GLEECBTC/gleec-wallet/pull/3686), [#3689](https://github.com/GLEECBTC/gleec-wallet/pull/3689)) — The app no longer fails to start when the system locale is `C`, as with `LC_ALL=C.UTF-8` on Linux. Feedback reports now use the app's language.
- **Settings and Send on short screens** ([@CharlVS], [#3704](https://github.com/GLEECBTC/gleec-wallet/pull/3704), [#3711](https://github.com/GLEECBTC/gleec-wallet/pull/3711)) — Settings scrolls when the screen is too short for its menu, so the version at the bottom stays reachable. Send's asset list ends above the navigation bar and the keyboard, so its last asset can be scrolled into view.
- **Bundled coin list in Settings** ([@CharlVS], [#3670](https://github.com/GLEECBTC/gleec-wallet/pull/3670)) — Settings > Coin Assets labelled the coin list in use "Bundled", even after an update had replaced it. Bundled now shows the commit built into the app, and a new Active row shows the one in use.

## 🔧 SDK Updates

- **Faster native Electrum connections** ([@CharlVS], [SDK#459](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/459), [SDK#460](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/460)) — The native apps reach Electrum servers over secure WebSocket through a local bridge, falling back to SSL. On iOS, macOS, Linux and 64-bit Android they also raise the open-file limit before the engine starts. Asset activation, first balances and UTXO history load faster.
- **Asset activation retries back off** ([@CharlVS], [#3647](https://github.com/GLEECBTC/gleec-wallet/pull/3647), [SDK#461](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/461)) — A coin whose activation keeps failing, such as CLC, which has no servers configured, is no longer retried several times a minute for the whole session. After three identical failures the wallet waits 1 minute, then 2, 4 and so on up to 30. Enabling the coin yourself tries again at once, and switching wallets starts over.
- **The desktop wallet engine no longer gets credentials on its command line** ([@CharlVS], [SDK#448](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/448), [SDK#472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472), [#3674](https://github.com/GLEECBTC/gleec-wallet/pull/3674)) — Earlier versions started the engine as a separate helper program and gave it its startup settings, including credentials, on its command line.
  - On macOS and Linux the app now loads the engine as a library. If the engine library is missing, the app says "The bundled wallet engine could not be loaded. Reinstall or update the app."
  - On Windows the app starts its own bundled `kdf.exe` and hands it the startup settings through a pipe that only the current user can open. The app owns that process and stops it when it closes.
- **Faster engine starts** ([@CharlVS], [SDK#487](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/487), [SDK#488](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/488)) — On Android, iOS, macOS and Linux the app checks whether the wallet engine is ready as soon as it starts it, then every 50 ms, instead of waiting half a second before each check. Signing in no longer stops the running engine twice, which cost at least half a second.
- **Price lookups recover from a stalled feed** ([@CharlVS], [SDK#450](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/450)) — A request to the price feed now times out after 30 seconds. Prices recover without restarting the app.
- **Device unlock runs on the SDK's device vault** ([@CharlVS], [#3722](https://github.com/GLEECBTC/gleec-wallet/pull/3722), [SDK#485](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/485)) — On iOS, macOS and Android, the SDK's `komodo_device_vault` plugin keeps the wallet password for device unlock: on iPhone, iPad and Mac as a Keychain item for this device only that never syncs, and on Android encrypted with a Keystore key that works only after the device's biometric or screen-lock check. Windows uses the app's own vault.

## 💻 Platform and Build Changes

- **Flutter 3.50 and Dart 3.14** ([@CharlVS], [#3615](https://github.com/GLEECBTC/gleec-wallet/pull/3615), [#3628](https://github.com/GLEECBTC/gleec-wallet/pull/3628)) — The app and its bundled SDK build with Flutter 3.50.0 and Dart 3.14.0. Android builds use AGP 9.3.2, Gradle 9.5.0, Kotlin 2.4.20 and JDK 21. Docker builds install the Flutter version pinned for the project.
- **Linux builds need libfido2 headers** ([@CharlVS], [#3623](https://github.com/GLEECBTC/gleec-wallet/pull/3623), [#3677](https://github.com/GLEECBTC/gleec-wallet/pull/3677)) — Install `libfido2-dev` before `flutter build linux`. The bundle loads libfido2 only when it's used and gains no new runtime dependency. The release check refuses a bundle built without the headers. Docker builds install the headers and run the same check.
- **Wallet engine KDF v3.3.0-beta** ([@CharlVS], [#3697](https://github.com/GLEECBTC/gleec-wallet/pull/3697), [#3698](https://github.com/GLEECBTC/gleec-wallet/pull/3698), [SDK#480](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/480), [SDK#481](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/481)) — The app ships KDF v3.3.0-beta (`bbe81f8`) through SDK 0.10.0. The coin list built into the app moves to the 14 December catalog (`43c696e9`). As before, the app switches to a newer coin list when one is published.
- **Swift Package Manager for Apple builds** ([@CharlVS], [#3666](https://github.com/GLEECBTC/gleec-wallet/pull/3666), [#3699](https://github.com/GLEECBTC/gleec-wallet/pull/3699), [SDK#469](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/469), [SDK#482](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/482)) — iOS and macOS package the wallet engine using checksum-verified XCFrameworks. CocoaPods still handles plugins that require it. On iOS the engine links into its own dynamic framework, so archived builds keep its exports.
- **Web view and file picker on iOS and macOS** ([@CharlVS], [#3715](https://github.com/GLEECBTC/gleec-wallet/pull/3715), [#3723](https://github.com/GLEECBTC/gleec-wallet/pull/3723)) — flutter_inappwebview 6.2.0-beta.3 builds as a Swift package on iOS and macOS, and file_picker 10.3.10 comes from a GLEECBTC fork whose iOS package holds only the document picker. The iOS app therefore contains neither the `PGHostedWindow` string (Guideline 2.5.1, non-public API) nor the media picker's location request (ITMS-90683). Building the macOS app needs Xcode 27.

## Compatibility and Known Limits

- **Going back to 0.10.0.** Earlier versions can't open the new encrypted wallet files. A wallet created in one step opens there only with its password, which you may never have seen; otherwise restore it with its recovery phrase. On Windows and Linux, earlier versions look in the old Documents folder and won't find wallets that 0.11.0 has moved.
- **Solana.** Manual order-book swaps are limited to eligible Devnet assets. Mixed-network trading, Solana market maker automation, Max for USDC and other SPL tokens, Token-2022 tokens and hardware wallets remain unavailable.
  - History stops at the first transaction in Solana's newer version 1 format, so later transactions, including many recent USDC transfers, may be missing. Balances are not affected.
  - In the web app, Solana history shows only recent transactions. The public node that browsers can use doesn't keep older ones.
- **Bitcoin and TRON swaps.** Selling a TRC-20 token with no TRX in the wallet shows only an estimated price, and Review stays closed until TRX arrives, even when staked energy would cover the fee.
- **ZEC and ARRR can't be sent.** After recent upgrades, the Zcash (NU7) and Pirate Chain networks accept only newer transaction formats than this engine builds. The app refuses those sends instead of broadcasting transactions the network would reject. Balances keep working, and both coins are wallet-only.
- **Order-book swap amounts.** Activity and History can show the gross received amount while the receipt shows the amount after fees. [#3656](https://github.com/GLEECBTC/gleec-wallet/issues/3656)
- **Windows device unlock after a restore.** Device unlock can't be turned back on for wallet data restored onto another Windows computer. The wallet opens with its password or recovery phrase.
- **Buy Crypto.** Purchases depend on the payment provider's service. While it refuses the wallet's requests, Buy shows that buying is temporarily unavailable. [#3559](https://github.com/GLEECBTC/gleec-wallet/issues/3559)

[Full changelog](https://github.com/GLEECBTC/gleec-wallet/compare/0.10.0...0.11.0)

# Gleec Wallet v0.10.0 Release Notes

Gleec Wallet 0.10.0 brings Swap, Activity and Advanced trading into one surface,
with atomic order-book and KDF-executed routed quotes compared after costs.
It adds durable swap recovery, clearer review/funding evidence and native-Max
gas headroom, integrates SDK 0.9.0, and includes the macOS startup, market-data
and phone-balance fixes prepared for the unpublished 0.9.8 release.

Published on 15 November 2026 as tag `0.10.0` (commit `74aba090`), with signed
macOS, Linux and Windows downloads, their `.asc` signatures and `SHA256SUMS.asc`
on the [GitHub release](https://github.com/GLEECBTC/gleec-wallet/releases/tag/0.10.0).
The [release checklist](docs/RELEASE_0.10.0_CHECKLIST.md) records the
qualification evidence.

Finalized 13 November 2026 with official KDF main `f9632e0` and SDK main
`554087ee7401c8ea019494273134d92aea6f767a` ([SDK#446](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/446)).
The [input manifest](docs/RELEASE_0.10.0_INPUTS.json) records the current pins,
artifact hashes and local qualification. Dated earlier audits retain their
original revisions; current hosted qualification is recorded on PR #3575.

## Build and release configuration

- **LI.FI production by default** ([#3585](https://github.com/GLEECBTC/gleec-wallet/pull/3585)) — Direct builds, Docker and GitHub builds select the production integrator. Staging is unavailable; previews use the same production profile while KDP is configured for the production integration. Public profiles, required compiled-profile checks and artifact/dependency records make the selected configuration verifiable. SDK, KDF and coin pins are unchanged by this carry.

## 🚀 New Features

- **One Swap Surface** ([@CharlVS], [#3507](https://github.com/GLEECBTC/gleec-wallet/pull/3507), [#3557](https://github.com/GLEECBTC/gleec-wallet/pull/3557)) — Swap compares supported atomic and routed sources by minimum return after costs. The picker activates assets on demand, preserves Hide 0 balance assets, and explains unsupported pairs or insufficient funds. Advanced trading remains available.
- **Swap Activity and Recovery** ([@CharlVS], #3555, #3557) — Follow active swaps away from the form and after restart, see attention/completion notices, and export evidence explaining funds, approvals and recovery actions.
- **Remote Legal Documents and Consent** ([@CharlVS], #3558) — Load versioned legal documents and gate consent on availability. Production availability must pass before distribution; the existing one-off preview override is not a production waiver.

### SDK Updates (komodo-defi-sdk-flutter)

This release integrates **SDK 0.9.0**, distributed as one pinned checkout:

- Refreshed the verified KDF engine and frozen coins bundle, adding TAR/TAR-segwit and TEL-BASE, removing TEL-KRC20, updating TEL ERC-20/Polygon contracts and decimals, and preserving GLEEC/GRC-20 Trezor support ([SDK#430](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/430), [SDK#431](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/431)).

- Bound executable routed offers and their copies to the manager and wallet
  session that priced them. Wallet transitions cannot replace the session
  underneath dispatch; a lost answer after dispatch remains unconfirmed
  ([SDK#426](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/426),
  [SDK#427](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/427)).
- Recovered every in-flight history page after a cold start and rejected a
  recovery read if the wallet changes during pagination
  ([SDK#417](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/417),
  [SDK#418](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/418)).
- Recovered Trezor wallet files without a saved local record, restored prior
  placeholder policy after failed claims and required successful initialization plus a
  readable active wallet before completing sign-in
  ([SDK#424](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/424),
  [SDK#425](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/425)).

- Typed routed quotes and execution, KDF-owned Max, exact accepted minima,
  durable UUID recovery, required/locked balances and separate measured versus
  provider-reported payouts ([SDK#389](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/389), [SDK#407](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/407)).
- Configured GLEEC/GRC-20 assets for Trezor and unambiguous activation routing
  ([SDK#405](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/405));
  hardware routed signing is not established by this change.
- Correct CoinGecko/CoinPaprika market data, shared bulk price requests and
  encrypted history-cache recovery ([SDK#392](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/392), [SDK#393](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/393), [SDK#401](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/401), [SDK#402](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/402)).
- **Build-log privacy** — Failed build-time SDK GitHub API calls report whether
  authentication was used without logging authorization headers
  ([SDK#434](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/434),
  [SDK#435](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/435)).
- Verified frozen coin files/icons and seven-platform KDF rebuild checksums.
  See the [SDK changelog](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/blob/554087ee7401c8ea019494273134d92aea6f767a/CHANGELOG.md) and [migration guide](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/blob/554087ee7401c8ea019494273134d92aea6f767a/docs/RELEASE_0.9.0.md); immutable runtime pins are recorded below.

## 🐛 Bug Fixes

- **First Trezor Sign-In** ([@CharlVS], [#3590](https://github.com/GLEECBTC/gleec-wallet/pull/3590), [#3589](https://github.com/GLEECBTC/gleec-wallet/pull/3589)) — Save the default coin selection after device authentication finishes, and prevent session restoration from publishing the wallet before setup completes.

- **Swap Start Ownership** ([@CharlVS], [#3583](https://github.com/GLEECBTC/gleec-wallet/pull/3583), [#3584](https://github.com/GLEECBTC/gleec-wallet/pull/3584), [#3592](https://github.com/GLEECBTC/gleec-wallet/pull/3592), [#3593](https://github.com/GLEECBTC/gleec-wallet/pull/3593)) — Pending routed and order-book swaps are revoked when the review is cancelled, replaced or hidden, or its wallet session ends. Reviews and legal consent remain tied to the original session, including logout and login to the same wallet. Submission is serialized with wallet switching for at most 10 seconds, so a request the engine never answers cannot hold off sign-out; SDK offers cannot be rebound to another session. While a start may be running, its amount, Max and unit switch are locked, and Review stays off until a just-signed-in wallet's session is ready. Once a request may have reached the engine, a lost answer remains unconfirmed and is recovered through Activity rather than automatically retried.

- **Trezor Sign-In Errors** ([@CharlVS], [#3581](https://github.com/GLEECBTC/gleec-wallet/pull/3581), [#3582](https://github.com/GLEECBTC/gleec-wallet/pull/3582)) — Replaced the misleading Trezor Suite-only explanation with a general sign-in failure and Suite as one possible cause. The wallet-file recovery itself is covered under SDK Updates above.

- **Wallet History** ([@CharlVS], [#3572](https://github.com/GLEECBTC/gleec-wallet/pull/3572), [#3566](https://github.com/GLEECBTC/gleec-wallet/issues/3566), [SDK#413](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/413)) — Preserve outgoing direction across reconnect/cache refresh, restore ETC through its verified explorer, distinguish self-transfer principal from native fees, and keep unavailable fiat separate from a real zero. Token valuations use their normalized symbol and identify current spot values.

- **Transfer Review and Precision** ([@CharlVS], [#3570](https://github.com/GLEECBTC/gleec-wallet/pull/3570), [#3571](https://github.com/GLEECBTC/gleec-wallet/pull/3571), [#3565](https://github.com/GLEECBTC/gleec-wallet/issues/3565)) — Separate recipient principal from fees and same-asset total debit, including Max. Preserve exact accessible amounts and reject unsupported decimals or an EVM preview that differs from the entered amount before submission.

- **Atomic Token Trading** ([@CharlVS], [#3579](https://github.com/GLEECBTC/gleec-wallet/pull/3579), [#3563](https://github.com/GLEECBTC/gleec-wallet/issues/3563)) — Restore atomic EVM-token trading, Advanced orders and bot starts to the previous release's behavior. The existing review row describes engine-managed allowance, including possible unlimited approval, instead of claiming none is needed. No extra confirmation or feature gate is added; LI.FI keeps its separate approval flow.

- **Review and Start** ([@CharlVS], #3554, #3556, #3557) — Preserved review across layout and policy refreshes, kept it scrollable in short windows, blocked duplicate/stale starts and revalidated replacements against policy, funding and accepted minimums.
- **Native Max Funding** ([@CharlVS], #3557) — Repriced a smaller exact amount with bounded gas headroom before review. Required funding, estimated spending and retained balance stay separate. Later fee or balance changes can still prevent execution; uncertain starts are never automatically resubmitted.
- **Unavailable Fiat Providers** ([@CharlVS], #3557) — Rejected malformed/block-page responses cleanly, cleared stale payment methods, stopped loading and allowed explicit refresh. Upstream Banxa availability remains tracked in [#3559](https://github.com/GLEECBTC/gleec-wallet/issues/3559).
- **Phone Balances and Asset Management** ([@CharlVS], #3546, #3550) — Show whole balances, allow a value too wide to shrink to scroll, and restore asset-manager balance text.
- **Startup, Sign-Out and Prices** ([@DeckerSU], [@CharlVS], [SDK#395](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/395), [SDK#396](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/396), [SDK#394](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/394), [SDK#390](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/390), [SDK#391](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/391)) — Fixed macOS fresh-install startup, distinguished engine failures from wrong passwords, contained early stream disconnects and restored price fallback behavior from the 0.9.8 preparation.

## 💻 Platform and Build Changes

- **macOS** ([@DeckerSU], #3541) — Sign the KDF helper with hardened runtime and timestamp for notarization. Signed packaging and fresh-install validation remain release gates.
- **GasFree TRON** ([@CharlVS], #3546, #3549) — Enable production GasFree defaults in ordinary and shared-CI builds. The four production defines remain pinned for release validation.
- **Frozen Inputs** ([@CharlVS], [SDK#433](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/433), [SDK#446](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/446)) — SDK main `554087ee7401c8ea019494273134d92aea6f767a` pins official KDF main `f9632e0` (`3.2.0-beta`), specs `7c388ea` and coins `cc8249e8`. The engine runtime source matches the preceding `a51d69a` candidate; only KDF's changelog differs. All seven archives were checked against independent release digests and mirror sidecars, with archive contents, compiled commit markers and the native version verified. The final coins roll adds Yenten (YTN) and L2 fee models for AVAX, ETH-BASE, MNT and MON, and removes no coin. Runtime coin updates remain independent. The engine retains the ERC-20 payment validation shipped in 0.9.7-1. Earlier engine inputs remain dated preparation history.
- **RC Previews** ([@CharlVS], [#3587](https://github.com/GLEECBTC/gleec-wallet/pull/3587)) — Enabled ordinary preview updates for hyphenated frozen release branches while retaining the legal-document availability gate.

## Compatibility and Known Limits

SDK 0.9.0 has migration requirements for custom CoinPaprika/activation and
authentication adapters, including session-owned dispatch, and adopters of
interim routed-swap APIs.

- **LI.FI defaults:** supported same-chain/cross-chain quotes, cheapest/fastest
  selection, exact and Max amounts, approval handling, Activity, recovery and
  eligible cancellation are available without a feature opt-in. Asset activation,
  trading policy, funding, reviewed minimums and execution checks still apply.
  `LIFI_INTEGRATOR_ENABLED` controls commission configuration, not availability.
- **Terms availability:** ordinary builds require available wallet and LI.FI
  documents before routed Start. `BYPASS_LEGAL_DOCUMENT_GATE` defaults to false.
  Only the isolated, manually dispatched RC preview bypasses availability,
  retaining its warning and never recording unavailable terms as accepted.
- **Capability scope:** the pinned routed contract supports LI.FI and eligible
  EVM assets; it has no external-recipient parameter. Additional provider
  backends and routed hardware signing are not established by this release.
  Hardware wallets remain wallet-only, as in app 0.9.7-1.
- **Native Trezor sessions:** after an app restart, a failed engine health
  check can restart the engine signed out, so sign in with the device again.
  Locking the device during an attempt returns `Unexpected message` until you
  reconnect and unlock it.
- **Atomic EVM tokens:** trading follows app 0.9.7-1 behavior. The engine may
  reuse an allowance or grant unlimited permission when the trade matches.
  The existing review describes that behavior without inventing a spender,
  exact amount or reset requirement. Start, Advanced orders and bot starts keep
  their previous interaction flow; existing recovery/cancellation stays usable.
- **Release qualification:** current official-engine checks and preview identity
  are recorded on release PR #3575. Signed packaging, fresh installation,
  upgrades and Charl's production LI.FI fee-collection check remain required
  before publication. Earlier engine results retain their exact revisions.
  Five-person usability and live fiat testing were explicitly deferred; the
  named Banxa quote/selection deferral remains separate from Ramp. Neither is
  a passing provider test or a claim that the upstream service is available.

**Full Changelog:** [0.9.7-1...0.10.0](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.7-1...0.10.0).

# Gleec Wallet v0.9.8 — preparation history (unpublished)

This is a hotfix release. A fresh install of the macOS app could not start its trading engine, and the engine helper bundled with the app could not pass Apple notarization. It also stops a failed engine start from being reported as a wrong password, keeps KMD's price from dropping out for minutes after launch, restores prices from the CoinPaprika fallback, and stops signing out from raising an uncaught error. Phones now show balances in full, and GasFree TRON is on by default, so release builds made outside CI include it.

## 🐛 Bug Fixes

- **macOS App Could Not Start on a Fresh Install** ([@DeckerSU], [SDK#395](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/395)) - On a fresh install the app never got past launch: the trading engine was never started, and the error was misreported as "Incorrect password or invalid seed" before any wallet was opened. The trading engine reads its coin list from a file the app writes to a temporary folder. Since the `path_provider_foundation` 2.6.0 update, that folder is `Library/Caches/<bundle id>` inside the app's sandbox container, which is named but never created, so on a fresh install the file could not be written and the engine was never launched. The folder is now created before it is used.
- **Engine Start Failures No Longer Reported as a Wrong Password** ([@CharlVS], [SDK#396](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/396)) - Any failure to start the trading engine surfaced as "Incorrect password or invalid seed", including at launch, before registering a wallet and while deleting one, where no password is sent. A wrong password is now reported only when a password was sent; other failures report that the wallet process failed to start. An engine that could not be launched is logged with the kind of failure and its OS error code.
- **KMD's Price No Longer Drops Out After Launch** ([@CharlVS], [SDK#390](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/390)) - The price feed request only accepted tickers updated in the last 10 minutes, and KMD's entry is sometimes older than that before the feed refreshes it, so KMD could show no price for minutes at a time. The window is now 30 minutes, and the web app's preloaded price request uses the same address so the preload is still used.
- **Prices From CoinPaprika Load Again** ([@CharlVS], [SDK#391](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/391)) - CoinPaprika, one of the fallback price sources, never returned a current price for the default USDT quote: it answers stablecoin requests in USD, and the lookup asked for USDT. Its 24-hour change and volume also always read as 0. Both now come through.
- **Signing Out No Longer Raises an Uncaught Error** ([@CharlVS], [SDK#394](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/394)) - A sign-out or a dropped engine event connection could reach a balance or history watcher before it had attached its handlers, raising an uncaught "KDF event connection was disconnected" error and leaving the watcher on a dead stream. The watcher now receives the error and falls back to polling.
- **Balances No Longer Cut Off on Phones** ([@CharlVS], #3546, #3550) - On a phone the asset list gave a balance about 87 pixels and drew its ticker first, so 14,772 VRSC read as "147…" and 4,430 KMD as "443…". A balance now takes the width it needs, up to half the row, and shrinks to fit instead of being cut. It shrinks to no less than 80% of the size the text setting asks for; a balance still too wide, such as 123,456,789.12 SHIB on a small phone, scrolls to show its last digits. It is grouped by thousands and rounded down, with 2 decimals from 1,000, 4 from 1, and 4 past the leading zeros below that. The ticker drops its network suffix ("USDT", not "USDT-ERC20"), and the coin's logo carries a network badge instead, as on desktop. The market price under the coin's name, which ran out of room for prices like Bitcoin's, now shares its line only with the fiat value. The price and the fiat value follow the same rule as the balance: no less than 80% of their size, then scrolling.
- **GasFree TRON On by Default** ([@CharlVS], #3546) - GasFree TRON was compiled out unless a build passed four settings. CI passed them, but `.docker/build.sh` (the Linux and Android release builds) and the macOS release steps did not, so builds made that way shipped without GasFree. None of the 0.9.7 desktop releases (Linux, macOS and Windows) has it; only the web app did. GasFree is now on by default, with the production endpoint and provider, and a build turns it off with `TRON_GASLESS_ENABLED=false`. `.docker/build.sh` also checks and passes the settings, and `docs/BUILD_RELEASE.md` gives a command that confirms a finished build includes them.
- **Asset Manager Shows Balances Again** ([@CharlVS], #3546) - In the desktop asset manager's list for removing assets, any non-zero balance showed a fragment of program text instead of the amount.

## 💻 Platform-Specific Changes

- **Notarizable macOS Engine Helper** ([@DeckerSU], #3541) - The bundled `kdf` helper is now signed with the hardened runtime and a secure timestamp, which Apple requires for notarization. It needs no extra entitlements.

## 🔧 Technical Improvements

- **SDK 0.8.1** ([@CharlVS], #3542) - Pins the SDK's 0.8.1 patch release, [`a96398ba`](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/commit/a96398ba9ae72efbe654de7c3edc0bfe2b05dda0) on SDK `main` ([SDK#398](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/398)), with `komodo_defi_sdk` 0.8.1 and `komodo_defi_framework` and `komodo_defi_local_auth` 0.6.1. It carries the fixes above. It has no API changes, and the trading engine version is unchanged.

**Full Changelog**: [0.9.7...0.9.8](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.7...0.9.8)

---

# Gleec Wallet v0.9.7 Release Notes

This release adds gas-free TRC-20 sends and receives on TRON, cuts the wait on a fresh HD sign-in, makes transaction history survive a restart, and reworks wallet setup so the create-or-import decision, the terms you agree to, and the prompt to save your recovery phrase all happen where they belong. It gives every supported NFT chain its own tab that enables the chain on tap, and rolls the native trading engine to the `3.1.0-beta` line, which reprices EVM swap gas under the Amsterdam/Bogota fork rules and is visible in DEX fee estimates.

## 🚀 New Features

- **TRON Gas-Free Sends & Receives** ([@CharlVS], #3500) - Send and receive TRC-20 tokens on TRON without holding TRX for gas, using the custody-address model and the GasFree relay. Includes the send and receive flows, address handling, and the supporting transaction history.
- **Transaction History Survives a Restart** ([@CharlVS], #3500) - Recent transaction history is cached with SDK-owned encryption and bounded retention between sessions. A coin's details page can render cached history on a cold start before network activation completes. On by default, with up to 1,000 transactions per wallet/asset, 20,000 globally and 64 MiB of logical data including indexes; older history remains available from providers.
- **An NFT Tab for Every Supported Chain** ([@CharlVS], #3523) - The NFT page now shows a tab for every catalogue chain available in your region rather than only the chains already enabled, and tapping an un-enabled one activates it. A tab reports **Not enabled**, a spinner, or **Couldn't enable** instead of a count, so a chain nobody has queried can never read as "you own nothing here". Browsing a chain is session-scoped: it does not add the coin to your wallet or to the next sign-in's set.
- **Polygon's Native Coin Is Now POL** ([@CharlVS], #3536) - Follows Polygon's MATIC → POL rename: the platform coin is now POL, and Polygon token tickers (`-PLG20`) are unchanged. A wallet that enabled Polygon before the rename keeps its row, with the same addresses, because the chain and derivation path did not change. Banxa's native POL listing, which stopped matching any coin once Banxa adopted the new ticker, resolves to Polygon again.

## ⚡ Performance Enhancements

- **Faster Fresh HD Sign-In** ([@CharlVS], #3500) - A fresh HD sign-in spent most of its time inside the trading engine walking an HD address gap one address at a time. The wallet now asks for a gap of 3 - or 1 on a newly generated wallet's first sign-in - rather than accepting the engine's default of 20, and skips the redundant post-activation address scan. Measured against the engine this build ships, single-coin HD activation falls from 46.9s at gap 20 to roughly 13.1s at gap 3 and 9.1s at gap 1: about **3.6× from the client alone**. Hardware wallets deliberately keep the full gap of 20, and TRX is unaffected as it sends no gap limit.
- **First Paint No Longer Waits on Activation** ([@CharlVS], #3500) - Balances and transaction history render from local storage at launch instead of blocking on activation, and the identity RPCs issued on every sign-in were cut. This holds regardless of the trading engine's own scan speed.

## 🎨 UI/UX Improvements

- **Reworked Wallet Setup Screen** ([@CharlVS], #3509) - Wallet setup is now a single screen instead of a wallet-type router followed by an unlabelled pair of buttons. Creating a wallet is the prominent action, while restoring one stays a full-width, clearly-labelled option rather than an equally-weighted button - described by what you actually hold ("I already have a recovery phrase") instead of asking you to classify yourself. Two permanently-disabled wallet-type rows were removed, and cancelling now behaves consistently at every step.
- **Recovery Phrase Prompt Before You Receive Funds** ([@CharlVS], #3509) - A wallet whose recovery phrase has never been shown now warns you before revealing an address you could be paid at, with the option to save the phrase there and then. The prompt also offers a way out for anyone who meant to restore an existing wallet and ended up creating a new one. Previously this check guarded only the NFT receive screen while every other receive path was unguarded.
- **Terms Acceptance Is Recorded on Submission** ([@CharlVS], #3509, #3527, #3529) - The EULA and Terms are linked beside the Create, final Import, Log in, and hardware Continue actions, with compact spacing around the inline notice. Submitting records the versions accepted; changed terms appear inline on those same forms. Opening a form or legal document does not record acceptance. Previously acceptance was a checkbox on every form that was never recorded anywhere.
- **Navigation Cleanup** ([@CharlVS], #3509) - Enable NFTs outside native mobile, remove the Bridge page, and drop the "New" badges from NFTs and Buy / Sell.

## 🔒 Security Updates

- **Wallet Secrets Are Kept Out of Diagnostic Logs** ([@CharlVS], #3530) - Revealing or exporting wallet secrets could leave them in the diagnostic files attached to a log download or a feedback report. Log downloads and feedback now share one exporter that drops records written by earlier builds and sanitises the rest before they leave the app; feedback providers receive only prepared attachments and allowlisted metadata, and screens that show secrets stay protected while feedback is captured. On iOS, diagnostic archives that earlier builds left in the app's Documents folder are removed.
- **Private-Key Export Is Tied to the Signed-In Wallet** ([@CharlVS], [@DeckerSU], #3530, #3534) - A pending export is discarded when you cancel, navigate away or the signed-in wallet changes, and is checked again before each copy or download. The export screen no longer offers Share; keys can still be copied or downloaded. The export also reports which accounts and address ranges each asset covers, or that the asset is unavailable.
- **A Shielded Asset's Viewing Key Was Shown Before You Revealed It** ([@CharlVS], #3537) - The private-key export screen gates secrets twice: a master "show private keys" switch, then a per-key eye. A shielded asset's viewing key was rendered through the widget used for the derivation path, address and public key, so it was on screen, selectable and copyable the moment the export result painted - with both gates still closed. A viewing key cannot spend, which is presumably why it was filed with the public values, but it decrypts the account's entire incoming and outgoing note history. It now sits behind the same gate as the spending key.
- **Cached Transaction History Is Now Tamper-Evident** ([@CharlVS], #3537) - The encrypted history cache used AES-CBC with no authentication tag, and the CRC-32 around each record provided no integrity at all: CRC-32 is affine, so an edit could be corrected without knowing anything secret, and the browser backend writes no CRC. Records are now AES-256-GCM and an altered one is refused rather than decoded. Caches written by earlier builds are rebuilt from the network on first run. Two limitations remain and are described in the SDK release notes: on the web the cache key still lives in browser storage and still covers every wallet on the device.

## 🐛 Bug Fixes

- **Wallet creation and backup are persisted before success** (#3525) - Create, import, restore and migration reject duplicate names atomically. Initial metadata is saved before sign-in is published. Backup confirmation reports success only after persistence and offers retry during temporary identity-verification failures. The expandable wallet row uses the same backup gate as other address-copy paths.
- **Runtime sessions and asset restrictions** (#3525) - Temporary missing identity hashes preserve wallet activity. Reauthentication, replacement and logout invalidate old work. NFT activation preserves wallet selection and shared activation events; stale NFT completions are discarded. New activation waits for restriction policy, retries after recovery, and stops newly blocked runtime assets without deleting saved selection.
- **Deletion preserves pending transfer recovery** (#3525) - Deletion previews pending GasFree requests or an explicit unavailable-recovery warning, rechecks that review on confirmation, and preserves encrypted records for re-import on the same device/storage. Live submission recording returns retryable busy; deletion never cancels a transfer.
- **Legal notices refresh in the background** (#3525) - Startup, resume and authentication forms coalesce refreshes with success/failure throttles. Offline content remains available; acceptance records the immutable document snapshot presented at submission.
- **The DEX Coin Selector Was Unreachable In Release Web Builds** ([@CharlVS], #3537) - Each row in the DEX coin and best-order tables took its widget key from its Dart type name. dart2js renames types when it minifies, which it does for release builds and not for debug or profile ones, so the same row answered to a different name depending on how the app was built. The key is now spelled out by the table rather than derived from a type.
- **A Rejected Trade Form Said Nothing** ([@CharlVS], #3537) - When the taker form refused a submission it returned quietly to the entry step, so the only evidence anything had happened was the confirmation page not appearing. It now reports why.
- **A Shared Activation Failure Could Strand Everything Waiting On It** (#3537) - When several parts of the app asked for the same asset at once, they shared one in-flight request. If that request then failed - a wallet switch or sign-out during sign-in activations - the failure reached the caller that started it but not the others, which were abandoned mid-wait. Balances, receive addresses and transaction history for that asset never arrived; the address path had no deadline at all, and the activation path only recovered when its own three- or eight-minute backstop fired.
- **Wallet Import Password Validation Updates Immediately** ([@CharlVS], #3528) - Fixed stale button state: import becomes available when the password and confirmation are valid, and becomes unavailable again when they no longer match.
- **On-Ramp Checkout URLs Are Validated** ([@CharlVS], #3514) - Only HTTPS checkout URLs on supported provider domains can open in the wallet's payment frame. The deployed wrapper also enforces this for existing native clients, and payment messages are checked at the frame boundary.
- **Web Updates Reload the Deployed App** ([@CharlVS], #3514, #3526, #3528) - Restored update checks and cleared obsolete Flutter service-worker caches when applying an update. The popup now waits until the site can serve the announced release, so a partially deployed update cannot offer a release that reloading would not install.
- **Wallet Setup and Receive Recovery** ([@CharlVS], #3528) - Restored the saved-wallet Delete action, allowed backing out of mobile recovery-phrase backup, and recovered Receive after failed or interrupted address loads. Re-enabling a previously hidden coin now restores its active state.
- **Wallet Switches Keep NFT Requests and History Separate** ([@CharlVS], #3528) - Discarded NFT activation work belonging to an earlier session and kept transaction history attached to the same wallet during a temporary identity lookup failure.
- **Backup and Setup Stay Bound to the Original Wallet** ([@CharlVS], #3528) - Rejected delayed backup confirmations, exports, setup writes, and rollback work after switching wallets. A temporary identity lookup failure cannot approve a different wallet recreated under the same name.
- **Bitrefill Payment Messages Come From the Active Checkout** ([@CharlVS], #3528) - Rejected payment messages unless both the provider origin and the active checkout frame match; malformed and unrelated messages are ignored.
- **TRX Funding Guidance During Consolidation** ([@CharlVS], #3528) - Fixed fee-shortage handling so a standard TRON address that needs TRX receives funding guidance instead of a connection-error message.
- **Importing a Seed No Longer Silently Signs You Into a Different Wallet** ([@CharlVS], #3509) - Importing a recovery phrase under a wallet name that already existed discarded the phrase and logged you into the existing wallet instead, with no message. It now reports the name conflict, and fails safely if it cannot check.
- **GLEEC and GRC-20 Transaction History Was Always Empty** ([@CharlVS], #3500) - Neither had a working history source, so the list simply stayed empty rather than reporting a problem. Both are now served from Blockscout.
- **A Brief Network Drop Could Sign You Out** ([@CharlVS], #3500) - A transient transport failure was treated as an authentication failure and ended the session.
- **Deleting a Wallet Left Its Cached Data Behind** ([@CharlVS], #3500) - Deleting a wallet cleared its secure storage but left every cache keyed by that wallet in place: derived addresses, activation preferences, the enabled asset list, and - now that history persists - its transaction history. Successful wallet deletion now attempts to purge these caches independently. I/O failures are logged and can leave encrypted history on disk; unresolved transfer recovery records are retained.
- **Balances Could Briefly Show the Wrong Wallet's Data** ([@CharlVS], #3500) - Cached public keys were read before the check that detects an undelivered wallet switch and clears that cache, so a balance could be painted from the previous wallet.
- **Coin Details Could Chart Another Asset's Value** ([@CharlVS], #3500) - The coin details page reused whole-portfolio chart state, so a single coin's page could plot figures belonging to the portfolio rather than that coin. Chart providers are now scoped to the asset being viewed.
- **Activation Could Hang Forever on a Silent Progress Stream** ([@CharlVS], #3500) - A stream that never emitted and never closed suspended before the caller received its future, so the deadline fired while the caller kept waiting.
- **Activation Timeout Fired Mid-Login and Issued Duplicate Requests** ([@CharlVS], #3500) - A flat 60-second deadline fired during every fresh HD login, and the retry started a second concurrent activation. Timeouts are now protocol-aware.
- **Login Form No Longer Reads the Clipboard** ([@CharlVS], #3500) - The password field auto-filled from the system clipboard. Removed.
- **NFT Chain Activation Preserves Wallet Selection** (#3525) - NFT runtime activation no longer changes saved wallet membership or suppresses activation broadcasts needed by wallet consumers.
- **The NFT Retry Button Spun Forever** ([@CharlVS], #3523) - Every NFT failure screen shipped a permanently-spinning Retry button, from an inverted spinner condition no caller could get right.
- **NFT Chain Activation Reported Incorrectly** ([@CharlVS], #3509) - The NFT screen could tell you to enable a chain that was already enabled. Chain activation state now comes from a single source of truth.

## 💻 Platform-Specific Changes

### Apple Platforms

- **Safe Startup Without Firebase Configuration** ([@CharlVS], #3520) - Remove placeholder Firebase configuration from the native resource bundles and keep Firebase analytics disabled when the build has no valid configuration, preventing startup crashes and accidental use of another project's settings.

### Native Trading Engine (KDF)

- **Rolled to `3.1.0-beta` (`f3efd2c`)** ([@CharlVS], #3500) - The engine moves to the `main` release line, which carries the merged gas-free support this release depends on.
- **EVM Swap Gas Limits Roughly Double** ([@CharlVS], #3500) - The engine reprices EVM swap gas for the Amsterdam/Bogota fork rules. A DEX fee estimate for an ETH pair goes 165,000 → 280,000 gas, and for an ERC-20/GRC-20 pair 300,000 → 540,000. The same figures back the pre-trade balance check, so a wallet holding *just* enough platform coin to cover the old estimate will now report insufficient funds. This is correct under the new fork rules - the old limits would have under-funded the transaction - but it is a visible change to fee previews rather than a regression.
- **Priority Fee Estimates Move** ([@CharlVS], #3500) - The simple EIP-1559 estimator now reads the pending block's base fee rather than the oldest entry in its window, so priority-fee estimates shift.

### SDK (komodo-defi-sdk-flutter)

- **Session, selection and deletion contracts** (#3525) - The SDK issues runtime session contexts, verifies sensitive writes afresh, owns atomic wallet creation with initial metadata, and exposes typed activation and reviewed-deletion outcomes. Wallet selection is separate from runtime activation; app callers are migrated together.
- **Encrypted, bounded transaction history** (#3525) - Cache values are encrypted with a key protected by platform secure storage and use opaque keyed identifiers. Old plaintext history is retired without migration and rebuilt from providers; blocked or failed deletion is logged and retried on later starts/opens. Defaults cap each wallet/asset at 1,000 transactions, global entries at 20,000, and logical data plus indexes at 64 MiB. Storage/key failures use bounded memory. Provider pagination remains accessible beyond cached retention limits.
- **SDK 0.8.0 Release** ([SDK#360](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/360), [SDK#367](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/367), [SDK#374](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/374), [SDK#382](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/382); wallet #3528) - The submodule pins the SDK 0.8.0 release, [`0a94d030`](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/commit/0a94d030e) on SDK `main`, tagged [`komodo_defi_sdk-v0.8.0`](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/releases/tag/komodo_defi_sdk-v0.8.0), with SDK package version `0.8.0` and local-auth `0.6.0`. Metadata writes require the verified identity captured when work starts, and the app's callers are migrated. History keeps one wallet context across cached and live results, preserves streams during temporary identity failures, and rechecks the session before recording activation, including on WebAssembly. Since the release candidate, deleting a wallet no longer hangs when its transaction history was never opened, a restricted asset is refused even while the trading engine still has it enabled, including when a withdrawal is about to broadcast, and Polygon assets saved before the POL rename still load ([SDK#386](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/386), [SDK#387](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/387)). These packages are consumed through the Git submodule; the trading engine artefact is unchanged at `f3efd2c`.
- **KDF Downloads Restricted to Official Mirrors** ([SDK#373](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/373)) - Two third-party hosts were dropped from the trading-engine download sources, leaving only Gleec's own build host and the upstream mirror.

## 🔧 Technical Improvements

- **Integration Tests Preserve Flutter Error Reporting** ([@CharlVS], #3528) - Fixed test-mode startup so framework and asynchronous failures reach the test runner. Updated wallet import fixtures and navigation checks prevent aborted browser suites from being mistaken for successful validation.
- **Onboarding Funnel Instrumentation** ([@CharlVS], #3509) - Per-step onboarding analytics now actually fire, so drop-off can be located to a step and new users can be distinguished from returning ones. The event definitions existed but had never been emitted.
- **Persistent Web Storage** ([@CharlVS], #3509) - Ask the browser not to evict wallet storage, requested after sign-in with backoff. Note this does not lift Safari's 7-day cap on script-writable storage, which is not exempted by this API.
- **Wallet-Load Measurement Harness** ([@CharlVS], #3500) - A test harness running a real SDK with only the RPC backend faked, so authentication, activation, public keys, balances and storage are exercised as production code. A replay tier gates every pull request and a real-engine tier runs nightly. 18 test files that existed but had never been registered now run, and the real failures they surfaced are fixed.
- **Alpha Testing Notice Removed** ([@CharlVS], #3509) - The alpha-testing disclaimer shown on launch has been removed; the risk disclosure lives in the EULA and Terms. This also stops the notice from silently re-enabling analytics for users who had turned them off.
- **Engine and Client Performance Are Validated Separately** - The retained replay and benchmark gates check SDK behavior; real-engine and browser measurements use the procedures in [WALLET_LOAD_MEASUREMENT.md](docs/WALLET_LOAD_MEASUREMENT.md). Historical measurements do not establish the speed of this revision.
- **Web Deploys Use the Site the CLI Actually Published To** ([@CharlVS], #3518) - The deploy workflow treated its Firebase deploy target as though it were a site ID. The two names only coincided in the one project previews run against, and #3500 made them diverge, so a preview link could point at a site the build never reached. The workflow now reads the resolved site out of the Firebase CLI's own output, and the target is renamed from `walletrc` to `web`.

## 📚 Documentation

- **Release documentation cleanup** (#3525) - Archive the proxy reproduction/deployment tree and historical review, investigation and completed-plan documents outside the release checkout. Retain CI tools, regressions and benchmark baselines; consolidate reusable theme, performance, security and operating guidance into maintained docs.
- **Measurement Captures Lifted Out of the Repository** ([@CharlVS], #3516) - Retire the spent KDF measurement documents and their raw capture data, and correct the ones that no longer describe the shipped build - roughly 15,000 lines removed. The wallet-load performance report was deleted outright: its headline figure was measured against the descoped engine stack and is false for what ships here.
- **Contributor Docs Point at a Branch That Exists** ([@CharlVS], #3519) - The contribution and branching guides told contributors to branch from, sync with, and open pull requests against `master`, which this repository does not have. 11 references corrected to `main`.

## ⚠️ Known Issues

- Private-key display and export for TRX and TRC-20 tokens is temporarily unavailable until the trading engine exports those keys correctly (#3530). Other assets in the same selection still export; keep your recovery phrase to back up your wallet.
- Polygon is withheld from the NFT page because the trading engine still recognises Polygon NFTs only under the old `MATIC` and `NFT_MATIC` tickers (#3536).

**Full Changelog**: [0.9.6...0.9.7](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.6...0.9.7)

---

# Gleec Wallet v0.9.6 Release Notes

This release completes Google Play readiness for the mobile release line and reworks the wallet coin list so live market data sits alongside holdings. It rolls the SDK submodule forward to the `0.6.0` release line plus the Android 16 KB page-size compatibility fix required for the newest Android devices, and switches macOS signing to Gleec-BTC's own Apple identity.

## 🎨 UI/UX Improvements

- **Coin List Value Layout Rework** ([@CharlVS], #3490) - Show each asset's live market price and 24h price change beside the coin name, with holdings (coin amount and fiat value) right-aligned, consistently across mobile and desktop. Market prices stay visible when balances are hidden, and sub-$1 assets display greater price precision.

## 💻 Platform-Specific Changes

### Android

- **Google Play Release Preparation** ([@DeckerSU], #3488) - Declare the `AD_ID` permission required for analytics on Android 13+, pin Gradle compatibility flags for the current Flutter toolchain, and keep the Play upload keystore out of version control.

### macOS

- **macOS Signing & Packaging** ([@DeckerSU], #3493) - Switch the macOS Development Team to Gleec-BTC OU (`B52ZCS7TMQ`) and the bundle identifier to `com.GleecDEX.wallet`, aligning macOS signing with iOS, and point the Release build at the Gleec Developer ID provisioning profile. Also make the DMG packaging fall back to the system temp directory on `noowners` volumes so release DMGs build on external drives.

### SDK Updates (komodo-defi-sdk-flutter)

- **Android 16 KB Page-Size Compatibility** ([@DeckerSU], SDK#355) - Align the native trading engine's LOAD segments to 16 KB memory pages so the app runs on Android 15+ devices, as required by Google Play. This rolls the SDK submodule to the `0.6.0` release commit plus this fix.

## 🔧 Technical Improvements

- **KDF Config & Deploy Hardening** ([@CharlVS], #3494) - Update the KDF hash configuration submodule pointer and harden the Firebase Hosting deploy workflow for reproducible release-candidate web deployments.

**Full Changelog**: [0.9.5...0.9.6](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.5...0.9.6)

---

# Gleec Wallet v0.9.5 Release Notes

This release prepares the `0.9.4` release line for mobile publishing as `0.9.5`, keeping the app version at `0.9.5+0` while incorporating the final mobile-readiness work from `dev`. It covers the published SDK `0.6.0` roll, the in-app legacy wallet migration flow, the iOS publishing identity update, Gleec Dex branding, web publishing alignment, and refreshed dependency metadata.

## 🚀 New Features

- **Legacy Wallet Migration Flow** ([@CharlVS], #3475) - Add the app-side migration flow for discovering legacy native wallets, checking compatibility, preparing imports, integrating migrated wallets with auth/session state, and cleaning up migrated legacy data from settings.
- **SDK 0.6.0 Integration** ([@CharlVS]) - Roll the SDK submodule to the published `komodo-defi-sdk v0.6.0` release commit and keep the root lockfile aligned with the SDK package versions used by the app.

### SDK Updates (komodo-defi-sdk-flutter)

This release integrates [komodo-defi-sdk v0.6.0](https://github.com/GLEECBTC/komodo-defi-sdk-flutter) with the mobile publishing package set bringing:

- **Legacy Wallet Migration Support** - Add the `komodo_legacy_wallet_migration` package and supporting auth/framework hooks for discovering, verifying, importing, and cleaning up legacy wallet data.
- **TRON/TRC20 Readiness** - Harden TRON activation, TRC20 handling, transaction history through Tronscan, explorer URL support, and TRX market-data coordination.
- **SIA Readiness** - Finalize SIA activation and withdrawal handling for the mobile release line.
- **Balance, Fee, and Market Data Hardening** - Add balance recovery mode, richer fee information, cached spot-price continuity, CoinGecko failure cooldowns, icon-precache hardening, and numeric JSON compatibility.

## 🐛 Bug Fixes

- **Migration Startup and Compatibility Guardrails** ([@CharlVS], #3475) - Add startup/settings migration services, compatibility dialog states, password-field handling, wallet metadata preparation, and migration cleanup coverage for legacy wallet users.
- **Fiat Preference and Wallet Visibility Hardening** ([@CharlVS], #3475) - Stabilize fiat onramp defaults and wallet-gated UI behavior as part of the migration-ready app flow.

## 🎨 UI/UX Improvements

- **Gleec Dex Branding Refresh** ([@CharlVS], #3479) - Keep the updated Gleec Dex title, app metadata, icons, social preview assets, and Ramp logo cache-busting changes already prepared on `dev`.

## 💻 Platform-Specific Changes

### iOS

- **Bundle Identifier and Signing Team Update** ([@DeckerSU], #3482) - Switch the iOS bundle identifier to `com.GleecDEX.wallet` and the signing team to `B52ZCS7TMQ` for mobile publishing.

### Android

- **Package Path Alignment** ([@CharlVS], #3475) - Move `MainActivity` into the Gleec package path used by the native release configuration.

### Web

- **Web Publishing Adjustment** ([@DeckerSU], #3476) - Keep the non-WASM web build path adjustment from `dev` so web publishing remains aligned with the current deployment target.

## 🔧 Technical Improvements

- **Legacy Migration Test Coverage** ([@CharlVS], #3475) - Add unit/widget coverage for legacy app settings migration, legacy wallet migration, migration compatibility UI, cleanup UI, and fiat preference defaults.
- **Release Metadata Refresh** ([@CharlVS]) - Keep the app release name at `0.9.5+0`, align the SDK submodule with the SDK `0.6.0` release commit, and refresh dependency resolution for reproducible native builds.

**Full Changelog**: [0.9.4...0.9.5](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.4...0.9.5)

---

# Gleec Wallet v0.9.4 Release Notes

This release packages the current `dev` branch work for the next `main` update with broader asset support, a stronger web runtime, and a much larger polish pass across the wallet. Highlights include TRON and SIA flows on top of `komodo-defi-sdk v0.5.0`, Flutter Web WASM support, runtime-loaded legal documents, refreshed wallet and trading surfaces, and the QA/release infrastructure that came out of the documented polish program.

## 🚀 New Features

- **TRON and TRC20 Wallet Support** ([@CharlVS], #3446) - Add TRON activation and withdrawal flows in the wallet on top of the latest SDK roll.
- **Custom Token Import and TRON Fiat Coverage** ([@CharlVS], #3446) - Expand custom-token import handling and map TRON assets cleanly into the supported fiat-provider flows.
- **SIA Activation and Withdrawal Support** ([@CharlVS], #3449) - Complete SIA activation and withdrawal flows and align the app with the latest SDK behavior.
- **Flutter Web WASM Runtime** ([@CharlVS], #3439) - Enable the full Flutter WASM runtime path for web builds with the required platform, persistence, and interop updates.
- **Smarter Withdrawal Validation and Error Guidance** ([@CharlVS], #3434) - Improve bridge, trade, and withdrawal validation with clearer KDF/RPC error surfacing, memo handling, and send-state feedback.
- **Wallet Import Mode Selection** ([@CharlVS], #3442) - Refine wallet creation and import with clearer import-type selection and persisted HD wallet mode preferences.

### SDK Updates (komodo-defi-sdk-flutter)

This release integrates [komodo-defi-sdk v0.5.0](https://github.com/GLEECBTC/komodo-defi-sdk-flutter) with the audited SDK release changes bringing:

- **TRON and TRC20 Asset Support** ([SDK#316](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/316)) - Add TRON/TRC20 coin models and activation support across the SDK stack.
- **SIA Activation and Withdrawal Support** ([SDK#320](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/320)) - Add first-class SIA activation and withdrawal handling.
- **High-Level Managers and Typed Errors** ([SDK#312](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/312), [SDK#314](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/314)) - Introduce new balance, transaction, and withdrawal manager layers with richer typed error handling and trading stream plumbing.
- **Token Safety, Fee Helpers, and Cleanup Hooks** ([SDK#319](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/319), [SDK#321](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/321)) - Add token safety checks, fee helpers, and custom-token cleanup support.
- **Startup and Withdrawal Hardening** ([SDK#318](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/318), [SDK#322](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/322)) - Tighten startup fallback handling and remove duplicate withdrawal-path behavior.
- **Stream-First RPC and Caching** ([SDK#262](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/262)) - Reduce redundant RPC traffic through managed orderbook and swap-status streams, cached preimage and volume requests, bridge depth dedupe, and slower background polling when trading views are idle.
- **Market Data and Derived Asset Coverage** ([SDK#215](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/215), [SDK#254](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/254)) - Add CoinPaprika fallback quotes and broaden derived-asset protocol coverage in the SDK stack.
- **WASM, Auth, and Streaming Hardening** ([SDK#315](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/315), [SDK#328](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/328), [SDK#329](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/329), [SDK#330](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/330), [SDK#332](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/332)) - Tighten browser interop, metadata safety, test coverage, and streaming startup behavior.

See the [full SDK changelog](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/releases) for complete details.

## 🎨 UI/UX Improvements

- **Wallet Surface Refresh** ([@CharlVS], #3436) - Polish the wallet overview, grouped asset list, charts, coin addresses, faucet view, and coins manager interactions.
- **Coin Detail and Address View Cleanup** ([@CharlVS], #3434, #3436) - Refresh coin detail cards, price charts, address lists, faucet interactions, and transaction presentation.
- **Wallet Workflow Cleanup** ([@CharlVS], #3442) - Streamline wallet creation, import, login, account switching, logout, and hardware-wallet selection flows.
- **Settings and Version Surface Cleanup** ([@CharlVS], #3442) - Expand settings presentation with clearer app-version details, balance-visibility preferences, and trading-bot controls.
- **Responsive Trading Polish** ([@CharlVS], #3434, #3443) - Refine trading details, swap history, maker and taker forms, coin selectors, and available-balance displays.
- **Market Maker and NFT Mobile Controls** ([@CharlVS], #3443) - Improve market-maker configuration screens and mobile NFT transaction filters.
- **Search and Balance Visibility Improvements** ([@CharlVS], #3451, #3453) - Preserve search focus across rebuilds and move the hide-balance control into the summary cards.
- **Main Navigation Reorder** ([@CharlVS], #3456) - Place the Swap tab before Buy/Sell in the primary navigation.

<details><summary>More polish work...</summary>

- **Address and Key Layout Polish** ([@CharlVS], #3436) - Resolve mobile address alignment, full-address dialog sizing, grouped asset readability, and safer private-key list presentation.
- **Activation and Input Ergonomics** ([@CharlVS], #3434, #3436) - Add keyboard-aware spacing in activation flows, tighten memo/input typography, and keep blocked-state trading actions readable on smaller screens.
- **Coin Page Density Improvements** ([@CharlVS], #3436) - Rebalance charts, history placement, grouped assets, and wallet overview spacing so higher-value data stays above the fold.
- **Chart Shortcuts and First-Load Cleanup** ([@CharlVS], #3436) - Let price surfaces open charts more directly and reduce confusing first-load chart values and statistics-card presentation glitches.
- **Portfolio List and Selector Cleanup** ([@CharlVS], #3436, #3443) - Improve pinned parent assets, searchable selectors, table sorting, dropdown alignment, and buy/sell tab consistency.
- **Responsive Auth and Navigation Controls** ([@CharlVS], #3442, #3456) - Keep logout and account controls anchored across resize, move auth actions into steadier navigation surfaces, and stabilize overlay behavior on scroll and orientation changes.
- **Settings Metadata and Quick Actions** ([@CharlVS], #3442, #3453) - Add richer version/build metadata, copy actions, stealth-mode balance hiding, and cleaner settings affordances.
- **Swap Export and Row Actions** ([@CharlVS], #3443) - Add compact copy/export actions to mobile swap history and in-progress rows.
- **Tab and Responsive Navigation Cleanup** ([@CharlVS], #3443, #3456) - Stabilize mobile tab overflow, DEX header behavior, and the final primary-nav ordering.
- **Market Maker Mobile Parity** ([@CharlVS], #3442, #3443) - Bring more desktop controls, update cadence settings, and cleaner form structure into the mobile maker flow.
- **Search and Scrollbar Reliability** ([@CharlVS], #3451, #3453) - Preserve search focus across rebuilds and keep scrollbars from disappearing or stealing focus in wallet and filter views.
- **Theme, Toggle, and Icon Consistency** ([@CharlVS], #3436, #3453) - Replace lingering hard-coded styles, unify toggle treatments, fix statistics and NFT/icon tint contrast, and refresh summary cards, chart tooltips, and balance-visibility controls.
- **Faucet and Wait-State Feedback** ([@CharlVS], #3436) - Improve faucet waiting states and reduce confusing first-load chart feedback.
- **Wallet Import and Auth Flow Cleanup** ([@CharlVS], #3442) - Tighten import-type selection, wallet list behavior, logout routing, account switching, hardware-wallet selection, wallet tags, BIP39 suggestions, custom-seed flows, and multi-address guidance.
- **Coins Manager and Activation Controls** ([@CharlVS], #3436, #3442) - Consolidate bulk-enable and bulk-disable flows, correct select-all behavior, and make activation controls clearer in wallet management screens.
- **Trezor Wallet-Mode Guidance** ([@CharlVS], #3442, #3449) - Clarify wallet-mode-only limitations and surface better guidance around hardware-wallet interactions.
- **Transaction and Withdraw Flow Polish** ([@CharlVS], #3434) - Improve validation, memo handling, fee-priority controls, custom-fee defaults, multi-address messaging, confirm/send states, and transaction detail presentation in the wallet flow.

</details>

## ⚡ Performance & Responsiveness

- **Stream-First Trading and History Refresh** ([@CharlVS], #3434, #3444) - Reduce trading-detail polling pressure, improve swap-history loading, and keep order/swap data fresher in active views.
- **Address and Activation Loading Improvements** ([@CharlVS], #3434, #3444, #3449, #3454) - Improve address prefetching, reduce competing activation work, and prevent activation-state races during wallet use.
- **Transaction Refresh and Accuracy Cleanup** ([@CharlVS], #3434, #3444) - Refresh transaction state more reliably after broadcasts and reduce duplicate, stale, or misleading history rows.
- **Web Responsiveness Hardening** ([@CharlVS], #3439, #3445) - Keep web RPC paths, WASM bindings, and browser-side caches from degrading UI responsiveness.
- **SDK-Led RPC Reduction** ([@CharlVS], #3446) - Pull in the newer SDK caching and streaming model to cut redundant wallet and trading RPC activity.

<details><summary>Completed responsiveness work...</summary>

- **Swap and Orderbook Polling Cleanup** ([@CharlVS], #3434) - Replace aggressive DEX polling with stream-first and cached request behavior where possible.
- **Preimage, Volume, and Depth Request Dedupe** ([@CharlVS], #3434, #3446) - Cache `trade_preimage`, maker and taker volume calls, and bridge orderbook depth checks so rapid form edits and validations stop hammering RPC.
- **History Loading States and Accurate Swap Data** ([@CharlVS], #3434, #3444) - Add clearer long-history loading behavior and respect recoverable/fractional swap data in the UI.
- **Adaptive Background Polling** ([@CharlVS], #3434, #3446) - Reduce recurring `my_recent_swaps` payload pressure, slow swaps and orders refresh outside active DEX routes, and keep balance sweeps as fallback only when live watchers are unavailable.
- **Address Discovery and HD Balance Freshness** ([@CharlVS], #3434, #3444) - Improve address loading after import, tab switches, and HD wallet first-use flows.
- **Activation Retry and Cancel Guardrails** ([@CharlVS], #3449, #3454) - Reduce fruitless activation loops, rollback canceled activation config state, and avoid overlapping activation work.
- **Zero-Value and Duplicate Transaction Regressions** ([@CharlVS], #3434, #3444) - Cut transient zeroes, duplicate rows, and post-broadcast staleness in wallet history.
- **Web Console and wasm-bindgen Error Containment** ([@CharlVS], #3445) - Guard malformed web responses and transport failures so browser sessions stay responsive.

</details>

## 🐛 Bug Fixes

- **SDK Manager Alignment** ([@CharlVS], #3444) - Resolve open review findings and align wallet flows with the SDK's newer manager interfaces.
- **Search and Scrollbar Stability** ([@CharlVS], #3451, #3453) - Stabilize list search rebuild behavior and scrollbar focus handling across wallet and filter surfaces.
- **Concurrent Activation Metadata Race** ([@CharlVS], #3454) - Fix activated-coin metadata races during simultaneous coin activations.
- **Web Cache Isolation** ([@CharlVS], #3445) - Separate cache adapters and update JS interop to prevent browser-side state bleed.
- **Desktop Release Asset Preservation** ([@CharlVS], #3448) - Keep generated desktop assets intact during native release builds.
- **SIA and Trezor Flow Guardrails** ([@CharlVS], #3449) - Tighten hardware-wallet and activation edge-case handling around the new SIA flow.

<details><summary>Completed validation and workflow fixes...</summary>

- **Localized Error Messaging and Recovery Guidance** ([@CharlVS], #3434, #3444) - Normalize KDF/RPC error families into clearer user-facing guidance for connection, gas, and recoverable-failure cases.
- **Password, Fee, and Send-Max Validation** ([@CharlVS], #3434, #3442) - Improve password length messaging, custom-fee defaults/units, send-max handling, and withdraw-fee priority controls.
- **Activation-State Safety** ([@CharlVS], #3444, #3449, #3454) - Prevent failed or inactive assets from appearing active and disable action buttons when activation has not completed successfully.
- **Sensitive Data Visibility Controls** ([@CharlVS], #3436, #3442) - Keep seed and private-key access behind explicit visibility toggles with safer copy/QR behavior.
- **Modal and Login Flow Guarding** ([@CharlVS], #3442, #3444) - Prevent stray login prompts, accidental modal dismissal, and orientation-related dialog loss.
- **Market Maker Workflow Coverage** ([@CharlVS], #3442, #3443) - Broaden sell-list coverage, preserve order-detail state, expose maker configuration in settings, and support maker-order import/export flows.
- **Trezor Cancellation and Passphrase Guardrails** ([@CharlVS], #3442, #3449) - Surface clearer user-cancelled and invalid-PIN states and require non-empty hidden-wallet passphrases before continuing.
- **Transaction and Swap State Accuracy** ([@CharlVS], #3434, #3444) - Keep confirmation labels honest, stop false unrecoverable swap states, and avoid stale inactive assets lingering in primary wallet views.
- **Wallet Naming, Tags, and Session Memory** ([@CharlVS], #3442) - Add wallet naming guardrails, persisted HD mode, wallet metadata tags, and better remembered-session handling.
- **Patience and Progress Feedback** ([@CharlVS], #3436, #3442) - Replace bare wait states with clearer progress messaging in longer wallet and activation flows.

</details>

## 🔒 Security & Compliance

- **Runtime Legal Documents** ([@CharlVS], #3427) - Load the EULA, privacy notice, terms of service, and KYC policy from GitHub-backed content inside the app.
- **In-App Policy Pages** ([@CharlVS], #3427) - Add routed privacy notice and KYC policy views directly inside the settings experience.

## 💻 Platform-Specific Changes

### Web

- **Flutter WASM Runtime Path** ([@CharlVS], #3439) - Ship the platform, persistence, and browser interop changes needed for Flutter's full WASM runtime.
- **Browser Cache and File-Loader Isolation** ([@CharlVS], #3445) - Separate browser cache adapters and refresh web file-loading behavior for more predictable state handling.

### Native Platforms

- **Flutter 3.41.3 Host Upgrade** ([@CharlVS], #3441) - Upgrade the Android, iOS, Linux, macOS, and Windows host projects to Flutter 3.41.3.
- **Desktop Build Asset Preservation** ([@CharlVS], #3448) - Keep native desktop asset bundles intact during release builds.

## 🔧 Technical Improvements

- **Automated QA Runner** ([@CharlVS], #3440) - Add a dedicated automated test runner, manual companion, Docker support, and build matrix for release validation.
- **Release Planning and QA Docs** ([@CharlVS], #3438) - Add the polish plan, audit matrix, PRD, UX briefs, QA prompts, and release support documentation.
- **Generated Legacy RPC Deprecation Notices** ([@CharlVS], #3432) - Sync the app-side legacy RPC error mapping with generated deprecation notices from the newer SDK surface.

<details><summary>More technical work...</summary>

- **159-Issue Polish Audit** ([@CharlVS], #3438) - Capture and re-validate the open polish backlog in a dedicated game plan to guide release cleanup.
- **Unified Product Planning Artifacts** ([@CharlVS], #3438) - Add the executive brief, unified app plan, service audit matrix, PRD, UX spec, and wireframe/reference documents used for release planning.
- **Manual QA Artifact Set** ([@CharlVS], #3440) - Add manual test cases, matrix definitions, environment templates, and companion configs for the automated runner.
- **Runner Architecture and Automation Support** ([@CharlVS], #3440) - Add preflight checks, retry/reporting helpers, OS automation, Playwright support, and monitoring/reporting modules behind the QA runner.
- **Review and QA Prompt Pack** ([@CharlVS], #3438) - Add the full-diff review prompt and QA-generation guidance used to repeatedly audit the release branch.

</details>

**Full Changelog**: [e50aa370...bc0058a](https://github.com/GLEECBTC/gleec-wallet/compare/e50aa370c476ec9410e4e97b53876eb8753bb351...bc0058a41c4ccfdfbe829d743b3ba8bae673b767)

---

# Gleec Wallet v0.9.3 Release Notes

This release delivers significant performance improvements, enhanced analytics capabilities, and a comprehensive overhaul of authentication and wallet management. Key highlights include real-time portfolio streaming, a dual analytics pipeline with persistent queueing, one-click sign-in, Z-HTLC support, and extensive optimisations that reduce RPC usage while improving responsiveness across all platforms.

**This release also introduces the complete GLEEC rebrand** — migrating from Komodo Wallet to Gleec Wallet with a refreshed purple colour scheme, updated logos, new domain infrastructure, and updated legal documentation.

## 🎨 GLEEC Rebrand

- **Complete Brand Migration** ([@CharlVS]) - Full rebrand from Komodo Wallet to Gleec Wallet across all platforms and assets
- **Purple Colour Scheme** ([@CharlVS]) - Updated colour palette from Komodo blue to GLEEC purple with theme-aware adjustments
- **Logo & Asset Updates** ([@CharlVS]) - New GLEEC wordmark logos replacing Komodo branding throughout the app
- **Domain Infrastructure** ([@CharlVS]) - Migrated URLs and endpoints to Gleec infrastructure (dex domain, tickers prefetch)
- **Legal Documentation** ([@CharlVS]) - Updated EULA and Terms of Service to Gleec
- **SDK Rebrand** ([@CharlVS]) - Rolled SDK to v0.9.4 with GLEEC rebrand and KDF v2.6.0

## 🚀 New Features

- **Realtime Portfolio Streaming** ([@CharlVS], #3253) - Live balance updates throughout the app via `CoinsBloc` streaming, eliminating the need for manual refreshes
- **One-Click "Remember Me" Sign-In** ([@CharlVS], #3041) - Securely cache wallet metadata for instant access with improved post-login routing
- **Dual Analytics Pipeline** ([@CharlVS], #2932) - Firebase and Matomo integration with persistent event queueing, CI toggles, and comprehensive event tracking
- **ZHTLC Support** ([@takenagain], #3158) - Full support for privacy-preserving Hash Time Locked Contracts with configurable activation toggles and optional sync parameters
- **Enhanced Feedback System** ([@CharlVS], #3017) - Comprehensive feedback portal overhaul with provider plugins, opt-out contact handling, screenshot scrubbing, and analytics integration
- **Geo-blocking Bouncer** ([@CharlVS], #3150) - Privacy coin restrictions with regulated build overrides for compliance
- **Transaction Broadcast Details** ([@smk762], #3308) - View transaction details immediately after broadcasting withdrawals
- **Market Maker Mobile Improvements** ([@takenagain], #3220) - Status indicators and start/stop controls now available in mobile view
- **Swap Data Export** ([@Kadan], #3220) - Copy and export swap data for reference and debugging
- **Tendermint Faucet Support** ([@takenagain], #3206) - Request test coins for Tendermint-based assets with activation guardrails
- **Optional Verbose Logging** ([@Kadan], #3332) - Configurable logging levels for development and troubleshooting
- **SDK Log Integration** ([@CharlVS], #3159) - SDK logs now route through the app logger for unified log management

### SDK Updates (komodo-defi-sdk-flutter)

This release integrates [komodo-defi-sdk v1.0.0-pre.1](https://github.com/GLEECBTC/komodo-defi-sdk-flutter) with 82 commits bringing substantial improvements:

- **Flutter Web WASM Support** ([SDK#176](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/176)) - WASM support with OPFS integration and unified storage
- **Enhanced RPC Coverage** ([SDK#179](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/179), [#188](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/188), [#191](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/191)) - Trading, orderbook, and Lightning RPC support
- **Streaming Infrastructure** ([SDK#178](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/178), [#232](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/232), [#269](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/269)) - Pubkey and balance watch streams with comprehensive caching
- **Multi-Provider Market Data** ([SDK#145](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/145), [#224](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/224)) - CoinPaprika fallback and refined Binance quotes
- **Custom Token Storage** ([SDK#225](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/225), [#190](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/190)) - Runtime coin updates integration
- **Platform Support** ([SDK#237](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/237), [#247](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/247)) - macOS universal binary and packaging updates

See the [full SDK changelog](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/releases) for complete details.

## 🎨 UI/UX Improvements

- **Fiat Value Display** ([@takenagain], #3049) - Coin detail pages now show fiat balance for individual addresses
- **Withdraw Form Enhancements** ([@takenagain], #3274) - Vertical responsive layout, fiat value previews for amount and fee, and alignment improvements
- **Loading State Placeholders** ([@takenagain], #3134) - Hide asset lists and show placeholders until fiat prices are available for better UX
- **Transaction History Ordering** ([@CharlVS], #9900372) - Unconfirmed transactions now appear first in the list
- **Token Parent Labelling** ([@dragonhound], #2988) - Parent coins now tagged as "native" for clearer asset hierarchy
- **Trezor Visibility Toggles** ([@smk762], #3214) - Password and PIN visibility controls for Trezor authentication
- **Market Maker Value Display** ([@smk762], #3215) - Fixed bot maker order values display
- **Activation Filter Compatibility** ([@smk762], #3249) - Only show compatible activation filter options to prevent errors
- **Buy Coin List Sorting** ([@smk762], #3328) - Market maker buy coin list now sorted with price filters and "add assets" footer
- **Keyboard Dismissal** ([@takenagain], #3225) - Dismiss keyboard on scroll for fiat and swap inputs
- **Mobile Seed Backup Banner** ([@takenagain], #3225) - Seed backup banner now visible in mobile view
- **Post-Login Navigation** ([@smk762], #3262) - Consistent routing to wallet page after login or logout with delayed navigation for Trezor PIN/passphrase entry
- **Custom Seed Toggle** ([@smk762], #3260) - Hide custom seed toggle unless BIP39 validation fails
- **NFT Withdraw QR Scanning** ([@smk762], #3243) - QR code scan button added to NFT withdrawal address input
- **Consistent Pill Styling** ([@dragonhound], #2974) - Applied uniform "swap address" pill style throughout the app
- **Thoughtful Scrollbar Disposal** ([@dragonhound], #3008) - Improved scrollbar lifecycle management

## ⚡ Performance Enhancements

- **RPC Spam Reduction** ([@CharlVS], #3253) - Comprehensive SDK-side caching and streaming support drastically reduces redundant RPC calls
- **Fiat On-Ramp Debouncing** ([@takenagain], #3125) - Reduced API calls on user input changes for smoother fiat amount entry
- **Balance Watch Streams** (SDK, #178) - Realtime balance updates from SDK eliminate polling
- **Pubkey Caching** ([@CharlVS], #3251) - Prefer cached pubkeys before RPC across the app with post-swap fetch delays
- **Best Orders Optimization** ([@smk762], #3328) - Avoid best_orders calls unless on DEX/bridge; fail gracefully and retry
- **Activation Patience** ([@smk762], #3272) - Await initial activations and avoid duplicated activation tasks with proper parent/child coin sync

## 🐛 Bug Fixes

- **Market Maker Bot Timeout** ([@CharlVS]) - Default bot timeout increased from 60 to 600 seconds for more reliable operation
- **Button Text Contrast** ([@CharlVS]) - Dynamic text colour for `UiPrimaryButton` based on background luminance; fixed Create Wallet button text colour
- **URL Normalisation** ([@CharlVS]) - Normalised trailing slashes on API URLs for consistency
- **Android Package Name** ([@CharlVS]) - Updated main activity package name for rebrand
- **Transaction History Cross-Asset Bleed** ([@CharlVS], #3289) - Isolated `TransactionHistoryBloc` per-coin to prevent history mixing
- **Balance Update State Preservation** ([@CharlVS], #3253) - Realtime balance updates now preserve coin activation state to avoid turning off the Send button
- **Transaction Sorting** ([@CharlVS], #3253) - Fixed transaction history list sorting logic
- **Dropdown Null Safety** ([@Cursor Agent], #3050) - Fixed null safety issues in `UiDropdown` widget, preventing app freeze on logout
- **Legacy Wallet Migration** ([@CharlVS], #3207) - Preserve legacy flag, sanitise wallet names, ensure uniqueness, and avoid duplicate imports during migration
- **Wallet Coin Restoration** ([@takenagain], #3126) - Restore wallet coins for legacy wallet migrations and seed file imports
- **Password Length Validation** ([@CharlVS], #3141, #3149) - Consistent 128-character password handling across all flows with hardened validation
- **Custom Token Import** ([@takenagain], #3129) - Check platform in deduplication and correctly update fields; refresh asset list on import
- **Precision Loss in Wallet** ([@CharlVS], #3123) - Resolved DEX precision regression with comprehensive tests
- **Withdraw Form Fixes** ([@takenagain], #3274) - Fixed fiat alignment, max value detection, and use signed hex from preview for broadcast
- **ZHTLC Activation Toggle** ([@smk762], #3283) - Revert toggle on ZHTLC activation config cancel
- **Coin Variant Sum** ([@smk762], #3317) - Fixed coin variant sum display in dropdowns
- **Decimals Precision** ([@Kadan], #3297) - Added unit tests and fixed decimal handling with proper fiat amount input refactoring
- **Trading Bot Improvements** ([@takenagain], #3223, #3328) - Remove price URL parameter to default to KDF URL list; add guard against swap button spamming; use `max_maker_vol` for spendable balance
- **Market Maker Dropdown** ([@takenagain], #3187) - Fixed sell coin dropdown reverting to previous coin with occasional flickering
- **ARRR Reactivation** ([@takenagain], #3184) - Fixed ARRR not reappearing in coins list after deactivation and reactivation
- **Pubkey Clearing** ([@CharlVS], #3144) - Clear pubkeys on wallet change or logout to prevent cross-wallet contamination
- **Unban Pubkeys Null Check** ([@smk762], #3276) - Avoid null check error on unban_pubkey button press
- **Timer Leaks** ([@Kadan], #3305) - Fixed timer leaks preventing proper cleanup
- **SSE Lifecycle** ([@Kadan], #3313, #3318) - Tie SSE to the auth state lifecycle and remove the SSE package for better stability
- **iOS/macOS KDF Reinitialization** ([@Kadan], #3286) - Proper KDF health check and reinitialisation on iOS/macOS
- **Withdrawal Form** ([@Kadan], #3288) - Fixed withdrawal regression
- **KDF Disposal Crash** ([@DeckerSU], #3117) - Fixed crash when `KomodoDefiSdk` is disposed during periodic fetch
- **Fiat On-Ramp CSP** ([@takenagain], #3225) - Disable overly restrictive CSP with limited platform support; add Komodo and sandbox domains to allowlist
- **NFT IPFS Loading** ([@takenagain], #3020) - Add IPFS gateway resolution, retry, and fallback to improve NFT image loading
- **macOS File Picker** ([@CharlVS], #3111) - Show file picker by adding user-selected read-only entitlement
- **Settings Version Isolation** ([@smk762], #3324) - Isolate version settings in shared_preferences.json for backwards compatibility
- **Unconfirmed Transaction Detection** ([@takenagain], #3328) - Only consider empty timestamps and confirmations as unconfirmed

## 🔒 Security & Compliance

- **128-Character Password Support** ([@CharlVS], #3141, #3149) - Increased password length limit to 128 characters with consistent validation across all auth flows
- **Pubkey Hygiene** ([@CharlVS], #3144, #3251) - Purge cached pubkeys on wallet change, prefer cached pubkeys before RPC, and add post-swap delays
- **Geo-blocking Bouncer** ([@CharlVS], #3150) - Privacy coin restrictions with FD monitoring and regulated build overrides
- **Legacy Wallet Sanitisation** ([@CharlVS], #3207) - Sanitise names, preserve flags, and prevent duplicate imports during legacy wallet migration

## 💻 Platform-Specific Changes

### All Platforms

- **Flutter 3.35.1 Upgrade** ([@CharlVS], #3108) - Updated Flutter SDK with dependency roll and improved roll script
- **SDK Submodule Integration** ([@takenagain], #3110) - SDK adopted as a git submodule with path overrides and deterministic roll script

### macOS

- **Production Scheme & Signing** ([@DeckerSU], #3185) - Added macOS production scheme and Developer ID Application signing support for standalone distribution
- **Universal Binary Support** (SDK, #237) - macOS universal binary (Intel + Apple Silicon) support
- **Development Team Update** ([@DeckerSU], #3177, [@DeckerSU] SDK #239) - Changed development team to production identifier (WDS9WYN969→8HPBYKKKQP)
- **KDF Binary Placement** (SDK, #247) - Streamlined KDF binary placement and updated signing flow

### Linux

- **GLib Compatibility** ([@DeckerSU], #3105) - Guard `G_APPLICATION_DEFAULT_FLAGS` behind GLib ≥ 2.74 with fallback for older versions
- **Single-Instance Enforcement** ([@CharlVS], #3063) - Enforce single-instance; focus existing window; prevent zombie processes
- **Build Script Validation** ([@DeckerSU], #3106) - Added GitHub Actions workflow to validate Linux build script

### Windows

- **Single-Instance Enforcement** ([@CharlVS], #3063) - Prevent multiple instances and zombie processes

### iOS

- **FD Monitoring** ([@Kadan], #3259) - File descriptor monitoring for release mode
- **Health Check Integration** ([@Kadan], #3257) - Added KDF health check with reinitialization support
- **Xcode Configuration** ([@DeckerSU], #3324) - Added FdMonitor.swift to Xcode project configuration and updated DEVELOPMENT_TEAM identifier
- **Build Artifact Cleanup** ([@DeckerSU], #3058) - Removed .dgph build artifacts from iOS project
- **Ruby Installation Guide** ([@takenagain], #3128) - Added Ruby installation step for iOS builds

### Web

- **WASM Support** (SDK, #176) - Flutter Web WASM support with OPFS integration and unified storage implementation
- **CDN Disable** ([@DeckerSU], #3055) - Add `--no-web-resources-cdn` to web build in build.sh

### Android

- **Launch Background Cleanup** ([@CharlVS]) - Cleaned up redundant branding assets and fixed launch background for rebrand

### Docker & DevOps

- **GitHub Actions Step IDs** ([@CharlVS]) - Added step IDs to all workflows and composite actions for better traceability
- **DevContainer Modernization** ([@CharlVS], #3114) - Switched to .docker images and Linux-only devcontainer
- **Environment Variable Passing** ([@DeckerSU], #3037) - Correct env vars passing to Docker and Dart via --dart-define
- **Matomo Validation** ([@DeckerSU], #3165) - Added Matomo tracking params validation in build script
- **CI Improvements** ([@CharlVS], #3167, #3336) - Fix missing secrets, remove duplicate steps; fix CI issues
- **Artifact Naming** ([@dragonhound], #3181) - Append short commit hash to upload-artifact filenames
- **Submodule Updates** ([@DeckerSU], #3139) - Clean submodules before update to fix build errors

## 🔧 Technical Improvements

### SDK Integration (komodo-defi-sdk v1.0.0-pre.1)

- **RPC Coverage Expansion** ([SDK#179](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/179), [#188](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/188), [#191](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/191)) - Implemented missing RPCs, including trading-related endpoints and Lightning support
- **Message Signing** ([SDK#198](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/198), [#231](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/231)) - HD wallet support for message signing with derivation path; added AddressPath type and refactored to use Asset/PubkeyInfo
- **Multi-Provider Market Data** ([SDK#145](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/145), [#215](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/215)) - Support for multiple market data providers with CoinPaprika fallback option
- **Custom Token Integration** ([SDK#225](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/225), [#190](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/190)) - Custom token support in coin config manager; integrate komodo_coin_updates into komodo_coins
- **Balance & Pubkey Streaming** ([SDK#178](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/178), [#232](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/232), [#262](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/262), [#269](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/269)) - Add pubkey watch function similar to balance watch; comprehensive caching and streaming support
- **ETH-BASE Support** ([SDK#254](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/254)) - Add support for ETH-BASE and derived assets
- **Asset Tagging Fixes** ([SDK#244](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/244)) - Correct UTXO coins incorrectly tagged as Smart Chain
- **ZHTLC Fixes** ([SDK#227](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/227), [#264](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/264)) - ZHTLC activation fixes with optional sync params and sign-out cleanup
- **Binance Quote Fixes** ([SDK#224](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/224)) - Use per-coin supported quote currency list instead of global cache
- **Market Metrics Logging** ([SDK#223](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/223)) - Reduce market metrics log verbosity and duplication
- **Etherscan URLs** ([SDK#217](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/217)) - Fix Etherscan URL formatting
- **Sparkline Configuration** ([SDK#248](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/248)) - Add configurable sparkline baseline
- **Dragon Charts Migration** ([SDK#164](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/164)) - Migrate dragon_charts_flutter to monorepo packages
- **Trezor Polling** ([SDK#126](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/126)) - Poll Trezor connection status and sign out when disconnected
- **KDF Version Updates** ([SDK#218](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/218), [#237](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/237), [#249](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/249), [#241](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/241), [#247](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/247)) - Roll KDF to latest releases with checksum updates
- **Runtime Fetch Libraries** ([SDK#280](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/280)) - Use runtime fetch libraries with updated checksums

### Analytics & Monitoring

- **Persistent Event Queue** ([@CharlVS], #2932) - Analytics events persist across sessions with a standardised event structure
- **CI Analytics Toggles** ([@CharlVS], #2932, #3165) - Disable analytics in CI builds with Matomo validation
- **NFT Analytics Integration** ([@dragonhound], #3202) - Use AnalyticsRepo to enqueue NFT analytics events
- **Updated Events** ([@CharlVS], #3194) - Update completed events and remove scroll attempt tracking
- **Settings Logging** ([@takenagain], #3324) - Add logging and avoid silent skipping in settings

### Developer Experience

- **PR Body Template** ([@CharlVS], #3207) - Add PR_BODY.md helper file for CLI editing
- **SDK Submodule Management** ([@takenagain], #3110) - Deterministic SDK roll script with path overrides
- **API Commit Hash Display** ([@DeckerSU], #3115) - Fix logging of apiCommitHash to output actual value instead of closure
- **Dependency Documentation** ([@takenagain], #3128) - Ruby installation guide for iOS/macOS builds
- **Optional Verbose Logging** ([@Kadan], #3332, SDK #278) - Configurable logging levels for debugging

### Code Quality

- **Null Safety Improvements** ([@Cursor Agent], #3050) - Fixed null safety issues in UiDropdown widget
- **Type Safety** ([@Kadan], #3279, #3280) - Bound checking, non-nullable type tweaks, explicit enum mapping, defensive array access guards, cast num to int
- **Error Propagation** ([@smk762], #3328) - Propagate best_orders failures, avoid masking as no liquidity
- **Unused Code Cleanup** ([@takenagain], #3225) - Remove unused widgets and update enum docs
- **Code Formatting** ([@CharlVS], #3251) - Run dart format on pubkey cache call-sites and taker delay
- **Logging Improvements** ([@takenagain], #3328) - Add logging for errors not propagated to UI layer

## 📚 Documentation

- **SDK Changelog Cross-Linking** ([@CharlVS], #3172) - Link SDK PRs with short labels and mark SDK items in wallet changelog
- **Ruby Installation Guide** ([@takenagain], #3128) - Added Ruby installation step for iOS and macOS builds
- **SDK Documentation** ([SDK#201](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/201)) - Document project and packages for pub.dev release

## ⚠️ Known Issues

- Full automated test suite remains triaged; manual QA recommended per `docs/MANUAL_TESTING_DEBUGGING.md`
- Some analytics events may require additional validation on specific platforms
- Large portfolios (>100 assets) may experience slower initial loading times during first activation

## 🙏 Contributors

This release includes contributions from 11 developers:

- @CharlVS
- @takenagain
- @ca333
- @smk762
- @DeckerSU
- @gcharang
- @TazzyMeister
- @naezith
- Cursor Agent (automated refactoring)

**Full Changelog**: [0.9.2...0.9.3](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.2...0.9.3)

---

_For developers building with Komodo DeFi SDK: This release includes [komodo-defi-sdk v1.0.0-pre.1](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/releases) with breaking changes related to streaming APIs and caching behaviour. Review the [SDK changelog](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/blob/main/CHANGELOG.md) for migration guidance._

# Gleec Wallet v0.9.2 Release Notes

This release brings numerous improvements to wallet functionality, enhanced user experience, and critical bug fixes. Key highlights include HD wallet private key export, improved Trezor support, enhanced UI/UX throughout the application, and platform-specific optimizations.

## 🚀 New Features

- **HD & Offline Private Key Export** ([@CharlVS], #2982) - Export private keys from HD wallets for backup or use in other wallets, with pubkey unban functionality
- **Autofill Hints for Wallet Fields** ([@CharlVS], #3012) - Improved form filling experience with proper autofill support for wallet-related fields
- **Wallet-Enabled Coins in Add Assets** ([@takenagain], #2976) - View which coins are already enabled in your wallet directly from the "Add Assets" page
- **Copy Swap Order UUIDs** ([@smk762], #3002) - Easily copy swap order identifiers for reference and support
- **Hide Zero Balance Assets Persistence** ([@CharlVS], #2949) - Your preference to hide zero balance assets is now saved across sessions
- **Trading Duration Analytics** ([@CharlVS], #2931) - Track and analyze trading event durations for better insights
- **Missing Coins Support Link** ([@CharlVS], #2930) - Quick access to help for coins not yet supported in the wallet
- **Contact Details for Support** ([@CharlVS], #2807) - Improved support experience by requiring contact information for better follow-up
- **Geo Blocker API Integration** ([@CharlVS], #2893) - Enhanced compliance with region-based trading restrictions
- **Wallet Deletion** ([@CharlVS], #2843) - Safely remove wallets you no longer need
- **Cross-Platform Close Confirmation** ([@CharlVS], #2853) - Prevent accidental closure with confirmation dialog and proper KDF shutdown
- **Trezor SDK Migration** ([@takenagain], #2836) - Updated Trezor integration with latest SDK and RPC methods
- **User Address Prioritization** ([@takenagain], #2787) - Your addresses appear first in transaction history recipient lists
- **Git Commit Hash Display** ([@DeckerSU], #2796) - View the exact version commit hash in Settings › General
- **Copy Address Functionality** ([@smk762], #2690) - Easily copy addresses throughout the application

## 🎨 UI/UX Improvements

- **Show Full Pubkeys Where Copyable** ([@CharlVS], #2955) - Display complete public keys in areas where they can be copied
- **"Seed" to "Seed Phrase" Terminology** ([@smk762], #2972) - Consistent terminology update throughout login and import forms
- **Hide Log Export When Logged Out** ([@CharlVS], #2967) - Cleaner settings interface when not authenticated
- **Skeleton Loading for Address Lists** ([@CharlVS], #2990) - Better visual feedback while addresses are loading
- **EULA Formatting Improvements** ([@smk762], #2993) - Enhanced readability of End User License Agreement
- **Vertical Space Optimization** ([@CharlVS], #2988) - Reduced unnecessary vertical spacing for better content density
- **My Trades Tab Rename** ([@smk762], #2969) - Renamed "My Trades" tab to "Successful" for clarity
- **Trading History Filtering** ([@takenagain], #2856) - Combined search and filter functionality for better trading history navigation
- **Loading Messages for Wallets Page** ([@smk762], #2932) - Informative loading messages while wallet data loads
- **Trezor Login Loading Screen** ([@CharlVS], #2936) - Clear visual feedback during Trezor authentication
- **Portfolio Value Fix** ([@takenagain], #2883) - Corrected portfolio value display calculations
- **Custom Image Alignment** ([@smk762], #2873) - Improved alignment of custom images throughout the app
- **Multiple Asset Activation View** ([@CharlVS], #2860) - Enhanced interface for activating multiple assets simultaneously
- **Dropdown UI Consistency** ([@takenagain], #2849) - Standardized dropdown appearance and behavior
- **Close Dialog Button Accessibility** ([@smk762], #2852) - Improved accessibility for dialog close buttons
- **Swap Confirmation View Updates** ([@takenagain], #2847) - Clearer swap confirmation interface

## 🐛 Bug Fixes

- **ARRR Activation Crash** ([@takenagain], #3025) - Fixed application crashes when activating ARRR coin
- **ETH/AVX Transactions Visibility** ([@takenagain], #3033) - Restored missing ETH and AVX transactions in history
- **ETH Token Balance Display** ([@takenagain], #3033) - Fixed incorrect balance display for Ethereum tokens
- **Trezor Login Error Propagation** ([@CharlVS], #3019) - Proper error messages for Trezor authentication failures
- **HTTPS Asset URL Handling** ([@CharlVS], #2997) - Fixed loading of assets served over HTTPS
- **Coin Details Fiat Display** ([@smk762], #2995) - Corrected fiat value calculations on coin detail pages
- **HD Wallet Balance Calculation** ([@CharlVS], #3014) - Fixed balance aggregation for HD wallets
- **Mobile Hardware PIN Input** ([@CharlVS], #3011) - Resolved PIN entry issues on mobile devices
- **Transaction Fee Estimation** ([@takenagain], #3001) - Improved accuracy of fee calculations
- **App Name in Metadata** ([@CharlVS], #2981) - Consistent app naming across platforms
- **Notification Overlay Issues** ([@takenagain], #2975) - Fixed notification display problems
- **Wallet Name Update Persistence** ([@takenagain], #2963) - Wallet name changes now save correctly
- **Address Case Sensitivity** ([@CharlVS], #2959) - Proper handling of case-insensitive addresses
- **Send/Receive Tab Names** ([@smk762], #2935) - Fixed inconsistent tab labeling
- **P2P Price Issues** ([@takenagain], #2918) - Resolved peer-to-peer pricing discrepancies
- **HD Address Import Edge Cases** ([@takenagain], #2916) - Fixed issues with importing specific HD addresses
- **Receive Address Validation** ([@takenagain], #2914) - Improved address validation in receive flow
- **View-Only Hardware Wallet Login** ([@takenagain], #2910) - Fixed login issues for view-only hardware wallets
- **Multi-Path HD Address Display** ([@CharlVS], #2904) - Corrected display of addresses across multiple derivation paths
- **KDF Exit Shutdown** ([@takenagain], #2899) - Proper cleanup when closing the application
- **Address Comparison Logic** ([@CharlVS], #2898) - Fixed address matching for cross-chain comparisons
- **HD Address Visibility in Coin Details** ([@takenagain], #2906) - All HD addresses now visible in coin detail view
- **Web Pinch Zoom on Mobile** ([@smk762], #2880) - Disabled unwanted pinch zoom on mobile web
- **Selected Address Consistency** ([@takenagain], #2857) - Fixed issues with selected address persistence
- **Empty Wallet Creation** ([@takenagain], #2846) - Resolved problems creating wallets without initial coins
- **Hardware Wallet PIN Recovery** ([@CharlVS], #2845) - Fixed PIN entry after failed attempts
- **DEX Order Form Validation** ([@takenagain], #2844) - Improved order form field validation
- **Non-Hardware Wallet Login** ([@CharlVS], #2839) - Fixed standard wallet login regression
- **Orderbook Volume Display** ([@takenagain], #2827) - Corrected volume calculations in orderbook
- **Address Label Display** ([@takenagain], #2804) - Fixed missing address labels in various views
- **Protected Order Confirmation** ([@takenagain], #2790) - Fixed confirmation flow for protected orders

## 💻 Platform-Specific Changes

### Android

- **APK Build Fix** ([@CharlVS], #2798) - Resolved Android build issues for APK generation
- **Icon Corrections** ([@smk762], #2784) - Fixed incorrect app icons on Android devices

### Web

- **Bonsai Table Performance** ([@CharlVS], #2894) - Optimized table rendering for better web performance
- **Mobile Pinch Zoom Control** ([@smk762], #2880) - Better touch control on mobile browsers

### Desktop

- **Window Close Confirmation** ([@CharlVS], #2853) - Added confirmation dialog before closing application

## 🔧 Technical Improvements

- **Dependency Updates** ([@CharlVS], #3034) - Updated flutter_secure_storage to version 11.1.0
- **SDK Integration Updates** ([@CharlVS], #3036) - Critical KMD API pricing fix in SDK
- **CI Pipeline Improvements** ([@CharlVS]) - Enhanced continuous integration reliability
- **Test Coverage Expansion** ([@takenagain]) - Increased unit and integration test coverage

## ⚠️ Known Issues

- Some hardware wallet models may experience intermittent connection issues
- Large portfolios (>100 assets) may experience slower loading times
- Certain ERC-20 tokens may not display proper decimal precision

**Full Changelog**: [0.9.1...0.9.2](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.1...0.9.2)

---

# Gleec Wallet v0.9.1 Release Notes

This is a hotfix release that addresses critical issues with Trezor hardware wallet login functionality.

## 🐛 Bug Fixes

- **Trezor Login Issues** - Fixed critical bugs in the Trezor hardware wallet login flow that were preventing users from accessing their wallets.

**Full Changelog**: [0.9.0...0.9.1](https://github.com/GLEECBTC/gleec-wallet/compare/0.9.0...0.9.1)

---

# Gleec Wallet v0.9.0 Release Notes

We are excited to announce Gleec Wallet v0.9.0. This release introduces HD wallet functionality, cross-platform fiat on-ramp improvements, a new feedback provider, and numerous bug fixes and dependency upgrades.

Under the hood, the app has undergone a major rewrite to migrate to our new KDF Flutter SDK. This also allows developers to quickly and easily build their own DeFi applications in a matter of hours instead of months. See the [SDK package](https://github.com/GLEECBTC/komodo-defi-sdk-flutter) for more information.

The codebase is now unified across all platforms, including web, desktop, and mobile. This change allows for more consistent development and easier maintenance.

## 🚀 New Features

- **HD Address Management & Seed Import** ([@naezith], #2510) - Support for hierarchical deterministic wallets, allowing users to manage multiple addresses from a single seed phrase.
- **HD Withdrawals + Breaking SDK Changes** ([@CharlVS], #2520) - Send funds from HD wallets with updated SDK requirements for enhanced security and features.
- **HD Withdrawals & Portfolio Overview** ([@CharlVS], #2530) - Integrated HD wallet withdrawals with portfolio tracking for better fund management.
- **Cross-platform Fiat On-Ramp** ([@takenagain], #170) - Purchase cryptocurrency with fiat currency across all supported platforms with an improved user experience.
- **Private Key Export** ([@naezith], #183) - Safely export your private keys for backup or use in other compatible wallets.
- **KDF SDK Integration Part 1** ([@takenagain], #177 (and many more)) - Enhanced security with new key derivation functions in the SDK for better wallet protection.
- **System Time Check with World Time APIs** ([@takenagain], #182) - Prevents transaction issues by ensuring your device clock is properly synchronized with global time standards.
- **Custom Token Import** ([@takenagain], #2515) - Import custom tokens with an improved user interface and business logic implementation.
- **Multi-address Faucet Support** ([@TazzyMeister], #2533) - Request test coins to multiple addresses from supported faucets for development and testing.
- **Reworked Unauthenticated Assets List** ([@CharlVS], #2579) - View available assets without logging in for better first-time user experience.
- **HD Wallet Address Selection for Fiat Onramp** ([@takenagain], #2570) - Choose specific HD wallet addresses when purchasing crypto with fiat.
- **Internal Feedback Provider** ([@CharlVS], #2586) - Submit feedback directly from within the app for improved user support and issue reporting.
- **SDK Password Update Migration** ([@CharlVS], #2580) - Seamless migration to updated password handling in the SDK for better security.

## 🎨 UI/UX Improvements

- **Aligned Column Headers** ([@TazzyMeister], #2577) - Consistent table layouts throughout the application for better readability.
- **Localization of Hardcoded Strings** ([@TazzyMeister], #2587) - More text is now translatable, improving experience for international users.
- **Add Assets Coin List Loading Speed** ([@takenagain], #2522) - Faster coin list loading when adding new assets to your portfolio.
- **Wallet Only Logout Confirmation** ([@naezith]) - Additional confirmation step when logging out to prevent accidental data loss.
- **Updated Segwit Badges** ([@takenagain], #2545) - Clearer visual indicators for SegWit-compatible addresses and transactions.
- **Hide Incorrect Time Banner in Wallet-only Mode** ([@CharlVS]) - Removes unnecessary time warnings when operating in wallet-only mode.
- **Wallet-only Mode Fixes** ([@CharlVS]) - Various improvements to the wallet-only experience for users who prefer simplified functionality.

## ⚡ Performance Enhancements

- **Coin List Loading Speed** ([@takenagain], #2522) - Significantly faster loading of coin lists throughout the application.
- **System Health Check Time Providers** ([@takenagain], #2611) - Optimized time synchronization checks for better performance and reliability.

## 🐛 Bug Fixes

- **Fiat Onramp Banxa Flow** ([@takenagain], #2608) - Resolved issues with Banxa integration for smoother fiat-to-crypto purchases.
- **DEX Buy Coin Dropdown Crash** ([@takenagain], #2624) - Fixed application crashes when using the coin selection dropdown in DEX buy interface.
- **NFT v2 HD Wallet Support** ([@takenagain], #2566) - Added compatibility for NFTs with hierarchical deterministic wallets.
- **Withdraw Form Validation and UI Updates** ([@takenagain], #2583) - Improved form validation and user interface in the withdrawal process.
- **Coins Bloc Disabled Coins Reactivation** ([@takenagain], #2584) - Fixed issues with reactivating previously disabled coins in the portfolio.
- **Transaction History Switching** ([@takenagain], #2525) - Corrected problems when viewing transaction history across different coins.
- **Router Frozen Layout** ([@takenagain], #2521) - Fixed navigation issues that caused the UI to freeze in certain scenarios.
- **Receive Button UI Fix** ([@CharlVS]) - Resolved display issues with the receive payment button.
- **Coin Balance Calculation** ([@takenagain]) - Fixed incorrect balance calculations for certain coins and tokens.
- **Electrum Activation Limit** ([@takenagain], #195) - Addressed limitations with activating multiple Electrum-based coins.
- **Trezor HD Wallet Balance Status** ([@takenagain], #194) - Fixed balance display issues for Trezor hardware wallets using HD addresses.
- **Zero Balance for Tokens Without Parent Coin Gas** ([@naezith], #186) - Corrected balance display for tokens when parent chain coins are unavailable for gas.
- **LP Tools UX** ([@takenagain], #184) - Improved user experience for liquidity provider tools and functions.
- **Log Export Cross Platform** ([@takenagain], #174) - Fixed log exporting functionality across all supported platforms.
- **OnPopPage Deprecated** ([@naezith], #172) - Updated code to remove usage of deprecated navigation methods.
- **DEX Swap URL Parameter Handling** ([@naezith], #162) - Fixed issues with DEX swap links and URL parameter processing.
- many more minor fixes across the codebase.

## 🔒 Security Updates

- **Dependency Upgrades for Security Review** ([@CharlVS], #2589) - Updated libraries and dependencies to mitigate potential security vulnerabilities.

## 💻 Platform-specific Changes

### iOS & macOS

- **Pod File Lock Updates** ([@takenagain], #2594) - Updated dependency management for iOS and macOS builds to ensure compatibility.

### Web/Desktop/Mobile

- **Build Workflow Upgrades** ([@takenagain], #2528, #2531) - Improved build processes for all platforms for more reliable releases.
- **Docker and Dev Container Build Fixes** ([@takenagain], #2542) - Fixed issues with Docker and development container environments.

## ⚠️ Breaking Changes

- **HD Withdrawals** require the latest SDK version (#2520, #2530) - Users must update to the latest SDK to use HD wallet withdrawal functionality.
- **Custom Token Import asset constructor** changed (#2598) - Developers using the API for custom token imports need to update their implementation.
- **Unified Codebase** for all platforms. This means that the codebase is now shared across all platforms, including web, desktop, and mobile. This change allows for more consistent development and easier maintenance. NB: Non-web users should back up their wallets before updating to this version, as wallet data is not migrated automatically. Users can restore their wallets using the seed phrase.

**Full Changelog**: [0.8.3...0.9.0](https://github.com/GLEECBTC/gleec-wallet/compare/0.8.3...0.9.0)
