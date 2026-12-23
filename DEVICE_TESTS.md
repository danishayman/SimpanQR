# Device acceptance checklist

Pending until run on actual devices. Use disposable synthetic payloads only. Record OS, device, launcher, build commit and pass/fail without screenshots of personal codes.

1. Install the release-mode APK or signed iOS app. Enable airplane mode with Wi-Fi disabled. Start cold. Confirm an empty wallet works without an account or connectivity. Monitor process traffic separately on a network-enabled test device to detect connection attempts.
2. Import clean, rotated and perspective-skewed local PNG/JPEGs, two different codes on one sheet, a duplicate, an oversized photo, a truncated image and a non-image renamed .png. Check crops and quiet zones. Scan the displayed and exported PNGs independently on another device and compare bytes including NUL, CRLF, Unicode and opaque binary. No payload should execute.
3. Verify search, ordering, favorites, theme persistence, editing and deletion across restarts. Check at 200% text, landscape, TalkBack and VoiceOver, light/dark mode, reduced motion and large display scaling.
4. Enable lock. Try cancellation, incorrect biometrics and device credentials. Check cold launch, task switcher, file picker return and manual lock. Confirm fullscreen brightness resets on close, lock and interruptions. Confirm screenshots work in the app and the task switcher shows no cards, on Android 13+ and on an older version.
5. Install fresh and answer the display name page, then again and skip it. Confirm the name fills in new cards under My QR only, and the page does not return after a restart. With the app lock on, pick an image and confirm the app does not lock, then leave the app and confirm it does. Edit the card and confirm the original image is shown. Add, rename and delete a category, and confirm its cards move to Others. Save a card with the Notes field empty and confirm it takes the bank, then, with Others chosen, the display name.
6. Upgrade from 1.4.1 with a widget placed. Confirm all cards remain, the widget stays on the home screen and asks to be set up, and tapping it opens the pop-up.
7. On Android, check that the widget list shows a preview of SimpanQR Wide and SimpanQR Large. Then, for each size:
   - Drop: confirm the pop-up opens over the home screen, including with an empty wallet.
   - Choose: try Favorites, My QR, Others, a category of your own and individually ticked codes. Confirm only those cards appear, without labels or display names, and scan them from another device. Place two widgets with different choices and confirm they stay separate, including after a restart.
   - Cancel: leave with Back and by tapping outside. Confirm a new widget is not added and an existing one keeps its cards.
   - Swipe: swipe up and down through every card, including with one card and with many. Confirm cards move with the finger without tilting or fading.
   - Tap: tap different cards and confirm each opens full screen, with the app closed, open and locked.
   - Stay visible: leave the widget for a few hours, restart the launcher and force low memory. Confirm the cards are still shown.
   - Edit: on Android 12+, touch and hold, tap the edit button and change the choice. Add, edit, star, move and delete cards in the app and confirm the widget follows. Remove its last card, then tap the empty widget to choose again.
   - Lock: with the app lock on, confirm the pop-up asks for it and that cancelling shows no cards. Confirm placed widgets still show their codes while the app is locked.
   - Delete: remove one widget and confirm its stored images are gone on a test build, while other widgets and the wallet are unchanged.
8. Share and cancel. Verify a local receiving app can read the PNG offline. Try WhatsApp and Telegram when installed, checking the attachment before sending. Network delivery is separate. Inspect app cache and logs for residual photos, QR data and secrets. Then use **Save** on the enlarged card, confirm the image is in the gallery and pick it from a banking app's scanner without paying. On Android 9 or older and on iOS, also deny the permission and confirm the app says it was not saved.
9. Export locally, try incorrect passphrase and corrupt file, cancel replacement and confirm original data remains intact. Restore on another device and confirm all entries are present. Check encrypted vault files and backup exclusions on a test build.
