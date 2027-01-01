# SimpanQR

Keep your payment QR codes in one private wallet. Save them from a picture, then show, share or put them on your home screen.

SimpanQR works offline, with no account, ads or tracking. It never opens a code's link, joins a network or makes a payment.

**[Download for Android](https://github.com/danishayman/SimpanQR/releases/latest)** · [Website](https://simpanqr.danishaiman.com/) · [Help](https://simpanqr.danishaiman.com/support.html) · [Privacy](https://simpanqr.danishaiman.com/privacy.html)

## Using the app

- **Add a code:** tap **+**, choose **Gallery** or **Files**, and pick a PNG or JPEG. Then pick a bank, or **Others** for any other code.
- **Add from WhatsApp (Android):** open the QR picture, tap **Share** and choose **SimpanQR**. It starts in **Others**, and you can pick another category before saving.
- **Browse:** swipe left for the next card and right to go back, or tap the list button under the categories to scroll through rows and open a code with one tap. SimpanQR remembers the view, which is also in **Wallet settings → View**. Tap the magnifier to search every card.
- **Get paid:** tap a card to show it full screen, or tap **Share PNG** to send it.
- **Pay from the same phone:** tap a card, then **Save**, and pick the image in your banking app. The saved picture is not encrypted, so delete it from your gallery afterwards.
- **Organize:** use **My QR** for your own codes and **Others** for people you pay often, or add your own categories.
- **Lock:** turn on fingerprint, face or device lock in **Wallet settings → Enable lock**.
- **Back up:** **Wallet settings → Back up** saves an encrypted file. Keep it and its passphrase safe. Without a backup, losing your device can mean losing your codes.

Always check the recipient in your banking app before you pay. A bank's logo on a card does not prove who owns the code.

## Android widgets

Add **SimpanQR Wide** (4x2) or **SimpanQR Large** (4x4) to your home screen, then choose a code. With Premium, you can also choose favorites, a category or several codes. Swipe up or down to change cards, and tap one to open it.

**Anyone who sees your home screen can scan the codes in a widget, even while SimpanQR is locked.**

## Free and Premium

The Android version saves 3 codes for free and has one widget that shows one code. Premium is a one-time purchase through Google Play for up to 250 codes and any number of widgets, each showing favorites, a category or several codes. App lock, backup, restore and sharing are free. The iOS version has no purchase and no code limit.

Limits only stop you from adding more. Codes and widgets you already have keep working, also after restoring a larger backup or a refund.

## Development

You need Flutter 3.35.7, JDK 17 and an Android SDK. In a fresh checkout, run:

```sh
bash tool/setup.sh
# Windows PowerShell instead: .\tool\setup.ps1
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --release
```

The APK is saved at `build/app/outputs/flutter-apk/app-release.apk`.

### iOS

You need a Mac with Xcode, CocoaPods and the Ruby xcodeproj gem.

1. Run `bash tool/setup.sh`, then `flutter build ios --release --no-codesign`.
2. Open `ios/Runner.xcworkspace`, then select your team and a unique bundle identifier.
3. Run it on a device, or use Product → Archive for a signed build.

Without a Mac, the **Upload to TestFlight** workflow can make the signed build once the Apple secrets are set.

### More

- [Technical details](TECHNICAL.md): encryption, storage, limits and build signing
- [Store checklist](store/CHECKLIST.md): publishing to Google Play and the App Store
- [Device tests](DEVICE_TESTS.md): checks that need real hardware

Bank logos are trademarks of their owners. SimpanQR is not affiliated with or endorsed by any of them.
