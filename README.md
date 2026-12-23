# SimpanQR

A Flutter wallet for standard QR codes. No account, server, analytics, ads or payment processing. All decoding and vault operations happen on the device. A code is data. SimpanQR never opens a decoded address, joins a network or initiates a payment.

[Download the latest Android APK from Releases](https://github.com/danishayman/SimpanQR/releases/latest)

## Bank designs and names

When adding or editing a card, choose **Bank or e-wallet** and search for your provider, or choose **Custom color**. Each of the 24 presets is styled like a counter stand, with the provider's colors and logo around a pink QR frame. Logos are trademarks of their owners and appear only to identify the provider. SimpanQR is not affiliated with or endorsed by any of them, and a logo does not verify who owns a QR code. Some logos are shown in white, or without a tagline, so they stay readable on the card color. The **DuitNow QR** and **Malaysia National QR** wording appears only when the saved code contains DuitNow's merchant identifier.

Use **Label** for a private nickname. **Display name** is optional and visible under the QR in the wallet, fullscreen view and exported PNG. Leave it blank to omit your name. Home-screen widgets show the opted-in QR with its card color and bank logo, never the label or display name. The bank and display name never change the encoded recipient. Always verify the recipient in your banking app before confirming a payment.

## Using the wallet

- **My QR codes** holds your personal cards. **Others** keeps codes for people you pay often. Choose the section before importing, use a name as the label and star frequent contacts. Search, favorites, categories and manual reordering stay within the current section.
- Use **Edit** to move or delete a card. Moving clears its widget permissions unless you explicitly reselect a playlist. Both sections share one encrypted wallet, one app lock and one backup. Older wallets and exports open under My QR codes.

- Tap **+**, then choose **Gallery** or **Files** and pick a local PNG or JPEG. For multiple distinct codes, select each one you want. Inspect the decoded preview and assign a label, category and color. A duplicate warning lets you cancel or keep a separate copy.
- Swipe left to throw the top card aside and right to bring it back, or use the arrows. Tap a card showing behind the stack to jump to it. Tap the magnifier for **All cards**, where you can search, sort by name or newest, and filter by category or favorites. A filter stays on for the stack until you clear it. In **Wallet settings → Reorder**, drag by the handles and save. Custom order also determines the playlist order.
- Tap a card to enlarge it and temporarily raise screen brightness. Close to restore brightness. **Share PNG** verifies the image before handing it to the native share sheet. Choose an installed recipient such as WhatsApp or Telegram. Delivery and any recompression are controlled by the recipient app. Sending a message can require connectivity.
- **Wallet settings → Enable lock** uses the operating system's biometric or device credential prompt. Lock manually from **Wallet settings → Lock now** or leave the app. Returning from a system file picker may also require authentication.
- **Back up** creates a passphrase-encrypted .sqb file. Choose a local destination. **Restore** checks the passphrase and all images before asking to replace the wallet. Restored entries have no widget permissions. Keep the passphrase separately. Losing the device key without an export can mean permanent data loss.

### Widgets and privacy

Opening **Edit** and checking a playlist explicitly permits that QR to appear outside the app lock. Leave sensitive payment, ticket and credential codes unchecked. Only opted-in images, their card colors, bank name and logo, and playlist membership go to widget storage. Uncheck all playlists to revoke. Changes request a platform refresh. OS snapshots and previously shared copies cannot be remotely erased.

- Android: add **SimpanQR Wide** or **Large** from the home-screen widget picker. Each widget shows the current card as a stand with the next cards behind it. Tap the playlist name to cycle Daily, Work and Personal. Arrows change codes. Each widget ID has its own position.
- iOS 17+: add medium or large SimpanQR widgets. Long-press → Edit Widget to choose a playlist and position number. Set distinct numbers for independent widgets of the same size and playlist. Use the arrows or stack same-size widgets with iOS Smart Stack gestures. Identical configurations share a cursor.

## Development

Use Flutter 3.35.7, JDK 17 and an Android SDK. On macOS install Xcode, CocoaPods and the Ruby xcodeproj gem. The repository tracks custom platform files as overlays. Setup generates the remaining standard Flutter platform files in a temporary project and copies only missing files. Run it in a fresh checkout. On macOS it also creates the WidgetKit target. Build-time downloads are required on a fresh machine.

```sh
bash tool/setup.sh
# Windows PowerShell instead: .\tool\setup.ps1
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --release
```

The APK is at `build/app/outputs/flutter-apk/app-release.apk`. [Mobile Actions](https://github.com/danishayman/SimpanQR/actions/workflows/mobile.yml) provides a downloadable **SimpanQR** ZIP on successful Android builds. After version 1.4.0, builds from `main` are signed with one permanent release key by `tool/sign.sh`, so updates install in place. Version 1.4.0 and earlier used temporary keys: back up, uninstall and restore once to move from them. Local, pull request and fork builds still use a development key. Export a backup before switching keys.

### iOS

1. On a Mac run `bash tool/setup.sh` and `flutter build ios --release --no-codesign` to compile without signing.
2. Open `ios/Runner.xcworkspace`. Select your team and provision Runner and Deck with unique bundle identifiers. Keep the Deck identifier prefixed by the Runner identifier.
3. Register an App Group and enable it for both targets. If changing `group.my.simpan.simpanqr`, update Wallet.entitlements, AppDelegate.swift and Deck.swift consistently. Keep the extension version aligned with pubspec.yaml.
4. Select a physical device and run Runner. Add widgets from the home screen. Use Product → Archive for your own signed build. CI does not publish or upload to an app store.

## Storage and limits

- AES-256-GCM protects the vault with a random key in Android encrypted preferences backed by Keystore or the iOS device-only unlocked Keychain. The optional app lock is a UI authentication gate. It does not bind every decryption to biometrics. Unlocked data can remain in process memory. Rooted or compromised devices are outside this threat model.
- Backup format SQB1 uses a 16-byte random salt, PBKDF2-HMAC-SHA256 (600,000 iterations), a fresh 12-byte nonce and a 16-byte GCM tag. The header is authenticated. Vault writes use a temporary encrypted file and rename. Widget data is cleared before replacing opted-in entries.
- Widget images are deliberately readable by the widget outside the app lock. The Android vault and widget file use noBackupFilesDir. The iOS vault and shared display directory are excluded from backups. Pickers, OS caches, third-party keyboards, share targets and provider-managed storage have separate privacy policies. Select local files to stay offline.
- Import accepts still JPEG and PNG files up to 20 MiB and 16 megapixels. Up to 24 detection candidates per pass, 250 entries and a 20 MiB encrypted vault. Use a screenshot for HEIC or unsupported formats. The scanner samples the original module grid and adds a four-module quiet zone. It compares corrected QR data codewords after PNG decoding. Text is only a preview. Unreadable, heavily damaged or unsupported symbols can fail. No special payment validation, expiry refresh, Micro QR or animated-code reconstruction.
- Source photos are not placed in the vault. App errors avoid including payloads. The Android release workflow checks the assembled APK for INTERNET permission. Third-party apps invoked through system pickers or sharing may access the network.

See [device validation](DEVICE_TESTS.md) for checks that need hardware.
