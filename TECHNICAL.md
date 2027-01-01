# Technical details

For developers and anyone checking how SimpanQR stores data. Start with the [README](README.md).

## Storage and limits

- AES-256-GCM protects the vault with a random key in Android encrypted preferences backed by Keystore or the iOS device-only unlocked Keychain. The optional app lock is a UI authentication gate. It does not bind every decryption to biometrics. Unlocked data can remain in process memory. Rooted or compromised devices are outside this threat model.
- Backup format SQB1 uses a 16-byte random salt, PBKDF2-HMAC-SHA256 (600,000 iterations), a fresh 12-byte nonce and a 16-byte GCM tag. The header is authenticated. Vault writes use a temporary encrypted file and rename.
- Original images are kept next to the vault, each encrypted with the vault key and bound to its card. They are deleted with the card and are not part of backups.
- The app lock stays open for up to five minutes while the system's file screens are open for picking or saving a file.
- The Android vault uses noBackupFilesDir. The iOS vault is excluded from backups. Pickers, OS caches, third-party keyboards, share targets and provider-managed storage have separate privacy policies. Select local files to stay offline.
- Import accepts still JPEG and PNG files up to 20 MiB and 16 megapixels. Up to 24 detection candidates per pass, 250 entries and a 20 MiB encrypted vault. Use a screenshot for HEIC or unsupported formats. The scanner samples the original module grid and adds a four-module quiet zone. It compares corrected QR data codewords after PNG decoding. Text is only a preview. Unreadable, heavily damaged or unsupported symbols can fail. No special payment validation, expiry refresh, Micro QR or animated-code reconstruction.
- Android widgets keep copies of only the chosen QR images, with their bank name, logo, colors, notes and display name, in private app storage outside the encrypted vault. They are left out of Android backups and deleted when you remove the widget.
- Source photos are not placed in the vault. App errors avoid including payloads. The Android release workflow checks the assembled APK for INTERNET permission. Third-party apps invoked through system pickers or sharing may access the network.

## Premium

- The product in Play Console is a one-time product with the ID `premium`. The price is set there, and the app shows what Google Play returns.
- `Shop.kt` talks to the Google Play app, which does everything online. SimpanQR keeps no internet permission, and the billing library's own usage reporting is removed in the manifest. Google Play may refuse to sell to a copy that was not installed from it, such as a build from GitHub.

## Build signing

After version 1.4.0, builds from `main` are signed with one permanent release key by `tool/sign.sh`, so updates install in place. Version 1.4.0 and earlier used temporary keys: back up, uninstall and restore once to move from them. Local, pull request and fork builds still use a development key. Export a backup before switching keys.

## Setup script

The repository tracks custom platform files as overlays. Setup generates the remaining standard Flutter platform files in a temporary project and copies only missing files.
