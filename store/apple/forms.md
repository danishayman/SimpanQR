# App Store Connect form answers

App Store Connect sometimes renames or adds questions. Answer from what the app does, not only from this file. These answers match version 1.7.0.

| Form | Answer |
| --- | --- |
| App Privacy | **Data Not Collected.** Nothing reaches the developer. |
| Tracking | No. |
| Age rating | None or No to every question, including messaging, user-generated content, web access, gambling and location. |
| Content rights | The app shows third-party content (bank names and logos). Apple asks whether you have the rights. Answer truthfully. See below. |
| License agreement | Apple's standard agreement. |
| Sign-in required | No. |
| EU trader status | Your own legal declaration. A free hobby app with no income usually points to non-trader. Traders have their address, phone and email shown publicly in the EU. |

## Encryption

SimpanQR encrypts with AES-256 from a library inside the app, not Apple's own encryption. So:

1. When asked which encryption the app uses, choose **standard encryption algorithms instead of, or in addition to, Apple's operating system**.
2. Apple needs a French declaration only if the app is sold in France. The simple route is to leave France out under **Pricing and Availability**.

The build does not set `ITSAppUsesNonExemptEncryption`, so App Store Connect asks this for each upload. Do not set it to `false` just to skip the question.

## Notes for the reviewer

    SimpanQR is an offline wallet for images of QR codes. No account is needed and the app makes no network requests.

    To test: tap Skip for now on the first screen. Save any QR code image to Photos, tap Gallery and pick it, then tap Save. Tap the card to show it full screen. To try the lock, open Wallet settings (top right) and tap Enable lock.

    The app does not process, start or verify payments. Bank names and logos are optional labels the user can put on their own cards. SimpanQR is not affiliated with any bank, as stated in Wallet settings > About and privacy.

## Logos

Apple's guideline 5.2 allows only content you made or are licensed to use, and a reviewer can ask for proof. You do not have written permission from the 26 providers. If Apple rejects the app for this, the quickest fix is to replace the logos with plain text names.

## Screenshots

`iphone-6.9/` and `ipad-13/` hold drafts at the right sizes. They are drawn from the real app, but on a computer with Android's font. Replace them with screenshots from TestFlight before you submit, because Apple expects them to show the app as it runs.
