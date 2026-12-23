# Device acceptance checklist

Pending until run on actual devices. Use disposable synthetic payloads only. Record OS, device, launcher, build commit and pass/fail without screenshots of personal codes.

1. Install the release-mode APK or signed iOS app. Enable airplane mode with Wi-Fi disabled. Start cold. Confirm an empty wallet works without an account or connectivity. Monitor process traffic separately on a network-enabled test device to detect connection attempts.
2. Import clean, rotated and perspective-skewed local PNG/JPEGs, two different codes on one sheet, a duplicate, an oversized photo, a truncated image and a non-image renamed .png. Check crops and quiet zones. Scan the displayed and exported PNGs independently on another device and compare bytes including NUL, CRLF, Unicode and opaque binary. No payload should execute.
3. Verify search, ordering, favorites, theme persistence, editing and deletion across restarts. Check at 200% text, landscape, TalkBack and VoiceOver, light/dark mode, reduced motion and large display scaling.
4. Enable lock. Try cancellation, incorrect biometrics and device credentials. Check cold launch, task switcher, file picker return and manual lock. Confirm fullscreen brightness resets on close, lock and interruptions. Confirm screenshots work in the app and the task switcher shows no cards, on Android 13+ and on an older version.
5. Install fresh and answer the display name page, then again and skip it. Confirm the name fills in new cards under My QR codes only, and the page does not return after a restart. Upgrade from 1.4.1 with a widget placed and confirm the widget disappears and all cards remain.
6. Share and cancel. Verify a local receiving app can read the PNG offline. Try WhatsApp and Telegram when installed, checking the attachment before sending. Network delivery is separate. Inspect app cache and logs for residual photos, QR data and secrets.
7. Export locally, try incorrect passphrase and corrupt file, cancel replacement and confirm original data remains intact. Restore on another device and confirm all entries are present. Check encrypted vault files and backup exclusions on a test build.
