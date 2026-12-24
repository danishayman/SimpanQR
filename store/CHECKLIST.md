# Publishing checklist

Do the steps in order. The answers and texts to paste are in [play/listing.md](play/listing.md), [play/forms.md](play/forms.md), [apple/listing.md](apple/listing.md) and [apple/forms.md](apple/forms.md).

## 1. Before either store

- [ ] Read the [privacy policy](../docs/privacy.html) and [terms](../docs/terms.html). They are drafts, not legal advice, and you are the one bound by them.
- [ ] Merge this branch into `main`.
- [ ] On GitHub, open **Settings → Pages**, choose **Deploy from a branch**, then `main` and `/docs`. Check that https://danishayman.github.io/SimpanQR/privacy.html opens.
- [ ] Work through [DEVICE_TESTS.md](../DEVICE_TESTS.md) on a real phone.
- [ ] Decide what you will do if a store rejects the bank logos. Neither store accepts a disclaimer in place of permission, and Google can suspend an app or account for repeated violations. The fallback is plain text names.

## 2. Google Play

- [ ] In Play Console, finish identity verification. Google shows your legal name and country on the listing.
- [ ] Set the public developer email to `zaglabs.support@gmail.com` and the developer name to ZagLabs. Then open **Account details → Play developer profile** to see what everyone else can see.
- [ ] Do not set up selling yet. Once a personal account sells anything, in-app purchases included, Google shows its full address.
- [ ] Create the app: **SimpanQR**, English (US), App, Free. A free app cannot be made paid later.
- [ ] **Choose the signing key before the first upload.** In the app signing settings, pick the option to provide your own key and follow Google's steps with the existing SimpanQR key. People who installed from GitHub can then update from Play. With a Google-generated key they would have to back up, uninstall and restore. This is hard to change later.
- [ ] Download **SimpanQR-Play** from the latest successful [Mobile run](https://github.com/danishayman/SimpanQR/actions/workflows/mobile.yml) on `main`. It holds the signed `app-release.aab`.
- [ ] Complete every form under **App content**, then the store listing.
- [ ] If your personal account was created after 13 November 2023: run a **closed test** with at least 12 people who stay opted in for 14 days in a row. Invite a few more in case someone leaves, ask them to really use the app and note their feedback, because Google asks about it. Then apply for production access.
- [ ] Release to production. Start with Malaysia, or all countries.
- [ ] Later, for Premium: get a D-U-N-S number for the business, then use **Change account type** to turn this account into an organization account. Google then shows the business name, address, phone and email. Wait 72 hours before submitting a new app. An organization account cannot go back to a personal one.
- [ ] Once it is an organization account, set up a payments profile, which selling needs. Read what Google will show publicly before you confirm.
- [ ] After the first upload with version 1.8.0 or later, open **Monetize → One-time products** and create one with the ID `premium`, exactly. Set RM4.90 for Malaysia, check the other countries' prices and activate it. The ID cannot be changed or reused.
- [ ] Under **Settings → License testing**, add your testers' Google accounts, so they can try buying without being charged. Then run the Premium steps in [DEVICE_TESTS.md](../DEVICE_TESTS.md) with a copy installed from Google Play.

## 3. App Store

- [ ] Join the [Apple Developer Program](https://developer.apple.com/programs/enroll/) (US$99 a year). An individual account shows your legal name as the seller.
- [ ] Register the bundle ID `my.simpan.simpanqr`, with no extra capabilities, and create the app in App Store Connect.
- [ ] In App Store Connect, open **Users and Access → Integrations** and create a team API key with the **Admin** role, which cloud signing needs. You can download it only once.
- [ ] On GitHub, open **Settings → Secrets and variables → Actions** and add:

  | Secret | Value |
  | --- | --- |
  | `APPLE_TEAM_ID` | Your 10-character team ID |
  | `ASC_KEY_ID` | The key's ID |
  | `ASC_ISSUER_ID` | The issuer ID above the key list |
  | `ASC_KEY` | The full text of the `.p8` file |

- [ ] Run **Upload to TestFlight** from the Actions tab, on `main`. It has not run with a real Apple account yet, so the first run may need a fix.
- [ ] Install from TestFlight on an iPhone, run the device tests, and take new screenshots there.
- [ ] Fill in the listing and forms, pick the build and submit for review.

## Every later release

- Raise the version **and** the number after `+` in `pubspec.yaml`, and `version` in `lib/wallet/about.dart`. Both stores refuse a build number they have already seen.
- If the app starts to collect data or ask for a new permission, update `docs/privacy.html`, `lib/wallet/about.dart` and both stores' privacy forms first.
- Redraw the graphics with `flutter test tool/shots_test.dart` and `python tool/store.py <Flutter folder>`.
