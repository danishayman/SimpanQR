# SimpanQR

A Flutter wallet for standard QR codes. No account, server, analytics or ads. All decoding and vault operations happen on the device. A code is data. SimpanQR never opens a decoded address, joins a network or initiates a payment.

[Download the latest Android APK from Releases](https://github.com/danishayman/SimpanQR/releases/latest)

## Bank designs and names

When adding or editing a card, tap one of the common banks, **See all** to search every bank, or **Others** for any other QR code. Typing a provider's name in the **Notes** field, such as Maybank, picks its design for you. A bank you choose yourself is never replaced. Each of the 26 presets is styled like a counter stand, with the provider's colors and logo around a pink QR frame. Logos are trademarks of their owners and appear only to identify the provider. SimpanQR is not affiliated with or endorsed by any of them, and a logo does not verify who owns a QR code. Some logos are shown in white, or without a tagline, so they stay readable on the card color. The **DuitNow QR** and **Malaysia National QR** wording appears only when the saved code contains DuitNow's merchant identifier.

**Notes** is the card's label, such as a nickname. It shows on your cards and widgets, but not in the fullscreen view or when you share. Leave it blank to use the bank you tapped, or the display name if there is none. The first launch asks for your display name, which you can skip. It fills in new cards under My QR. Change it in **Wallet settings → Display name**. On each card, **Display name** is optional and visible under the QR in the wallet, fullscreen view and exported PNG. Leave it blank to omit your name. The bank and display name never change the encoded recipient. Always verify the recipient in your banking app before confirming a payment.

## Using the wallet

- **My QR** holds your personal cards. **Others** keeps codes for people you pay often. Add your own with **New category** when adding or editing a card, or in **Wallet settings → Categories**, where you can also rename and delete them, including Others, and drag them by the handles into the order you want. The tabs, **Keep in** and the widget pop-up follow that order. Deleting one moves its cards to Others, or to My QR if Others is gone. Choose the category before importing, use a name as the note and star frequent contacts. Search, favorites and manual reordering stay within the current category.
- Use **Edit** to move or delete a card. All categories share one encrypted wallet, one app lock and one backup. Older wallets and exports open under My QR.

- Tap **+**, then choose **Gallery** or **Files** and pick a local PNG or JPEG. For multiple distinct codes, select each one you want. Under **Keep in**, choose a section, then pick the bank or **Others**. Check the original image, and add a label or display name if you want them. The original image is kept on this device, so you can check it later from **Edit**. Cards added before version 1.6.0 have none. To read the decoded content later, edit the card and open **Decoded preview**. A duplicate warning lets you cancel or keep a separate copy.
- Swipe left to throw the top card aside and right to bring it back, or use the arrows. Tap a card showing behind the stack to jump to it. Tap the magnifier for **All cards**, where you can search every code, sort by name or newest, and show only favorites or one category. Opening a code from another category switches to it. The favorites filter and the order stay on for the stack until you clear them or switch category. In **Wallet settings → Reorder**, drag by the handles and save.
- Tap a card to enlarge it and temporarily raise screen brightness. Close to restore brightness. **Share PNG** verifies the image before handing it to the native share sheet. Choose an installed recipient such as WhatsApp or Telegram. Delivery and any recompression are controlled by the recipient app. Sending a message can require connectivity.
- To pay from the same phone, tap the card, then **Save**. It puts the same image in your gallery, under Pictures/SimpanQR on Android, so you can pick it from your banking app's scanner. The copy is not encrypted, apps with photo access can see it and your photo backup may upload it. Delete it from the gallery when you are done.
- **Wallet settings → Enable lock** uses the operating system's biometric or device credential prompt. Lock manually from **Wallet settings → Lock now** or leave the app. Returning from a system file picker may also require authentication.
- Screenshots work in the app. The task switcher does not show your cards.
- **Back up** creates a passphrase-encrypted .sqb file. Choose a local destination. **Restore** checks the passphrase and all images before asking to replace the wallet. Keep the passphrase separately. Losing the device key without an export can mean permanent data loss.

## Widgets

Android has two home-screen widgets: **SimpanQR Wide** (4x2) and **SimpanQR Large** (4x4). Each shows one card at a time. On Android 16 or later, swipe up or down with a quick flick and the next card slides into place. A swipe slower than about a third of a second can make the home screen pick the widget up instead, as if you touched and held it. On older versions the cards are a stack: swipe down to lift the top card away and up to bring it back. Tap a card to open its QR code full screen in the app. If the app lock is on, you unlock first. There is no iOS widget, because iOS does not allow swiping inside one.

- Drop a widget on the home screen and choose a QR code. With Premium, choose **Favorites**, a category or several codes. If the app lock is on, you unlock first. Leaving without choosing cancels the new widget.
- Favorites and sections follow later changes to your wallet. Individually chosen codes stay as picked until you change them or delete the cards.
- To change a widget on Android 12 or later, touch and hold it, then tap the edit button. On older versions, remove it and add it again. Tap an empty widget to choose.
- **Anyone who sees your home screen can scan the codes in a widget, even while SimpanQR is locked.** Widgets also show each card's bank, notes and display name, so you can tell the codes apart.

## Free and Premium

The Android version saves 3 codes for free and has one widget that shows one code. Premium is a one-time purchase through Google Play for up to 250 codes and any number of widgets, each showing favorites, a category or several codes. App lock, backup, restore and sharing are free. The iOS version has no purchase and no code limit.

- Limits only stop you from adding more. Codes and widgets you already have keep working, also after restoring a larger backup or a refund.
- The product in Play Console is a one-time product with the ID `premium`. The price is set there, and the app shows what Google Play returns.
- `Shop.kt` talks to the Google Play app, which does everything online. SimpanQR keeps no internet permission, and the billing library's own usage reporting is removed in the manifest. Google Play may refuse to sell to a copy that was not installed from it, such as a build from GitHub.

## Development

Use Flutter 3.35.7, JDK 17 and an Android SDK. On macOS install Xcode, CocoaPods and the Ruby xcodeproj gem. The repository tracks custom platform files as overlays. Setup generates the remaining standard Flutter platform files in a temporary project and copies only missing files. Run it in a fresh checkout. Build-time downloads are required on a fresh machine.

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
2. Open `ios/Runner.xcworkspace`. Select your team and provision Runner with a unique bundle identifier.
3. Select a physical device and run Runner. Use Product → Archive for your own signed build. The **Upload to TestFlight** workflow can do the signed build without a Mac once the Apple secrets are set.

### App stores

[store/CHECKLIST.md](store/CHECKLIST.md) lists the steps for Google Play and the App Store. The listings, form answers and graphics are in the same folder. The privacy policy, terms and support pages are in [docs](docs/privacy.html), and a short version is in the app under **Wallet settings → About and privacy**. Builds from `main` also provide a signed app bundle for Google Play as **SimpanQR-Play**.

## Storage and limits

- AES-256-GCM protects the vault with a random key in Android encrypted preferences backed by Keystore or the iOS device-only unlocked Keychain. The optional app lock is a UI authentication gate. It does not bind every decryption to biometrics. Unlocked data can remain in process memory. Rooted or compromised devices are outside this threat model.
- Backup format SQB1 uses a 16-byte random salt, PBKDF2-HMAC-SHA256 (600,000 iterations), a fresh 12-byte nonce and a 16-byte GCM tag. The header is authenticated. Vault writes use a temporary encrypted file and rename.
- Original images are kept next to the vault, each encrypted with the vault key and bound to its card. They are deleted with the card and are not part of backups.
- The app lock stays open for up to five minutes while the system's file screens are open for picking or saving a file.
- The Android vault uses noBackupFilesDir. The iOS vault is excluded from backups. Pickers, OS caches, third-party keyboards, share targets and provider-managed storage have separate privacy policies. Select local files to stay offline.
- Import accepts still JPEG and PNG files up to 20 MiB and 16 megapixels. Up to 24 detection candidates per pass, 250 entries and a 20 MiB encrypted vault. Use a screenshot for HEIC or unsupported formats. The scanner samples the original module grid and adds a four-module quiet zone. It compares corrected QR data codewords after PNG decoding. Text is only a preview. Unreadable, heavily damaged or unsupported symbols can fail. No special payment validation, expiry refresh, Micro QR or animated-code reconstruction.
- Android widgets keep copies of only the chosen QR images, with their bank name, logo, colors, notes and display name, in private app storage outside the encrypted vault. They are left out of Android backups and deleted when you remove the widget.
- Source photos are not placed in the vault. App errors avoid including payloads. The Android release workflow checks the assembled APK for INTERNET permission. Third-party apps invoked through system pickers or sharing may access the network.

See [device validation](DEVICE_TESTS.md) for checks that need hardware.
