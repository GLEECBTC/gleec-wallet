# Signed-device smoke run

Before a release candidate reaches testers, run this round on the builds they
will get. Any failure blocks the release, and so does anything left "not
covered" on a signed device. Run it again on the final build if anything
changed after the candidate: a new archive is a new build.

Use disposable, unfunded wallets only. Don't send a password, recovery phrase,
private key or screenshot of a secret screen to a chat, ticket or report.

## Why it is a gate

Device-only behaviour can't be tested anywhere else. Each stand-in differs from
a real device in exactly the way that matters, and the 0.11.0 release candidate
reached testers with four Apple failures that only signed devices show:

- The Simulator stores a Keychain record's access control but never asks for
  Face ID, so a broken protected read succeeds there.
- macOS gives the data-protection Keychain, which device unlock uses, only to
  apps whose entitlements a provisioning profile authorises (TN3137). CI's
  macOS builds are unsigned.
- Password AutoFill suggestions need associated-domain credentials, which only
  signed builds have, and the Simulator fills them at a different moment.
- Only archiving strips the iOS executable, so a plain build hides a missing
  export.
- App Store Connect reports processing warnings, such as a missing purpose
  string (ITMS-90683), only in the build's upload record. The upload output
  doesn't show them.

Automated checks cover what they can: CI archives the iOS app and checks the
engine exports and the purpose strings its code needs, and Simulator builds
apply the vault's owner check themselves. They narrow the gaps; they don't
close them.

## Builds and devices

- A TestFlight build on an iPhone with Face ID.
- A signed, notarised build on a Mac with Touch ID.
- The release build on an Android phone.
- The release build on a Windows 11 PC.

Note each device's model, OS version and the build's version, build number and
commit.

## iPhone and Mac

1. Install fresh and launch: the app gets past the splash screen.
2. Create a wallet with Face ID or Touch ID: exactly one Face ID or Touch ID
   sheet, the wallet opens on the first try, and device unlock shows as set up.
   - iPhone: the system offers to save the wallet password, and saving works.
     This needs the production site to serve the app's `webcredentials`
     association.
   - Mac: no offer to save the password and no second Touch ID sheet.
3. Leave the app for longer than the lock delay, then return: one Face ID or
   Touch ID prompt unlocks it.
4. iPhone, with the password saved in item 2: cancel that prompt, choose
   "Use password" and fill it from the keyboard's "password for this app"
   suggestion: the wallet unlocks.
5. iPhone: open the recovery phrase from Settings. Fill "Confirm wallet access"
   from the keyboard suggestion, then again from the Passwords picker: both
   continue.
6. The phrase screen keeps its Copy button. A copied phrase is gone from the
   clipboard about a minute later, and doesn't reach your other Apple devices.
7. iPhone: start a screen recording on the phrase screen (the phrase hides),
   then take a screenshot (the delete prompt appears).
8. Mac: capture the phrase window with the screenshot tool and in a screen
   share, and note whether it shows (best effort on macOS 15 and later).
9. Remove device unlock in Settings, then enable it again from the home card:
   one prompt each, and no error.
10. On the smallest screen at hand, open Send with the keyboard up, then
    Settings: the last asset and the version both scroll into view.
11. iPhone: picking a file works. Import a wallet from a file, restore a
    passkey backup and import trading-bot settings. Saving a file opens the
    share sheet.
12. iPhone: the build's upload record in App Store Connect shows no processing
    warnings.
13. On a device that still has the previous 0.11.0 test build, set up device
    unlock there, then install this build over it. One Face ID or Touch ID
    prompt unlocks the wallet, without setting device unlock up again.
    Cancelling that prompt leaves the wallet locked and still offers
    "Use password", and removing that wallet completes without an error.

## Android phone

1. A screenshot or recording of the phrase screen comes out black.
2. Create a wallet on Android 11 or later: two screen-lock confirmations
   (protecting the password, then the check that it was stored), none for the
   offer to save it, and the wallet opens. Android 14 and later also show the
   save sheet; older versions show nothing more.
3. With 3-button navigation, the Send sheet's last asset scrolls into view.
4. On a phone that still has the previous 0.11.0 test build, set up device
   unlock there, then install this build over it. One screen-lock confirmation
   unlocks the wallet, without setting device unlock up again. Cancelling it
   leaves the wallet locked and still offers "Use password", and removing that
   wallet completes without an error.

## Windows PC

1. Capture the phrase screen with Snipping Tool, with PrintScreen and in a
   Teams or OBS share: the window is missing or black. After leaving the
   screen, captures show the app again.
2. Copy the phrase, then open clipboard history (Win+V): the phrase isn't
   there, and it is gone from the clipboard about a minute later.
3. Create a wallet with Windows Hello: two Hello prompts (protecting the
   password, then the check that it was stored), and no attempt to save the
   password.

Linux has no way to keep a window out of screen captures, so it has no capture
check.

## Who runs it

Whoever holds the signed builds and devices runs the round and records the
result on the release pull request: each item as pass, fail or not covered,
with the build identity and devices. An agent can prepare the checklist, check
the build identity, and verify everything that doesn't need the device.
