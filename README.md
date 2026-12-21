# MusicSheets

A sheet music library for tablets, built with Flutter. Import PDFs, organise them into folders and setlists, annotate them, play along with a metronome or recordings, and optionally fetch song metadata from MusicBrainz.

Runs on Android and on iPadOS 15 and above (iPhone builds too, but iPad is the focus).

## Installing on an iPad

The app is not on the App Store, so it is installed with a free tool called **AltStore**. AltStore signs the app with your own Apple ID and then keeps it refreshed in the background.

What you need:

- An iPad (or iPhone) running **iPadOS 15 or later**
- A Mac or Windows PC to run AltStore's helper app, **AltServer**
- A free Apple ID. Apps signed with a free Apple ID **expire after 7 days** unless they are refreshed, and AltStore does that for you as long as the computer is switched on and on the same Wi-Fi once in a while. You can have 3 apps installed this way, and AltStore itself counts as one.

### Option A (recommended): AltStore

**Once per iPad**

1. On your computer install **AltServer** from [altstore.io](https://altstore.io) and follow its setup guide for your system.
2. Connect the iPad to the computer with a cable and trust the computer when asked.
3. Turn on Developer Mode on the iPad: **Settings → Privacy & Security → Developer Mode**, switch it on and restart, then confirm **Turn On**.
   (The entry only appears after the iPad has been connected to a computer with AltServer or Xcode.)
4. In the AltServer menu (menu bar on Mac, system tray on Windows) choose **Install AltStore → your iPad** and sign in with your Apple ID.
5. On the iPad open **Settings → General → VPN & Device Management**, select your Apple ID under *Developer App* and tap **Trust**.
6. In AltServer's menu make sure **Launch at Login** is ticked, and in the Finder or iTunes entry for the iPad tick **Show this iPad when on Wi-Fi**. This lets AltStore refresh the app without a cable.

**Install MusicSheets**

1. On the iPad open <https://redz159.github.io/MusicSheets/> in Safari and tap **Add to AltStore**. AltStore opens and shows the MusicSheets source.
   (If the button does nothing, open AltStore → **Browse → Sources → +** and paste `https://redz159.github.io/MusicSheets/source.json`.)
2. Tap **Add Source**, then tap **Free** next to MusicSheets.
3. Start **MusicSheets** from the home screen.

**Updates and refreshing**

- New versions show up in AltStore under **Updates**.
- Apps are refreshed automatically when the computer is on and AltServer is running on the same Wi-Fi. To refresh by hand, open AltStore → **My Apps → Refresh All**.
- If the 7 days run out the app stops opening. Refresh it in AltStore (do not delete it first). Your library is kept as long as the app is refreshed instead of deleted.

### Option B: Install the release IPA yourself

If you prefer not to use AltStore's source, download `MusicSheets.ipa` from the latest [GitHub release](https://github.com/Redz159/MusicSheets/releases) and install it with AltStore (**My Apps → +**) or with [Sideloadly](https://sideloadly.io) (drag and drop, but you refresh manually). Do the Developer Mode and Trust steps from Option A. The IPA is unsigned on purpose, because the signing happens with your Apple ID.

### Option C: Build and install from source

You need a Mac with Xcode and an iOS Simulator runtime, [Flutter](https://docs.flutter.dev/get-started/install) (the release workflow uses 3.47.7) and CocoaPods.

```sh
git clone https://github.com/Redz159/MusicSheets.git
cd MusicSheets
flutter pub get
open ios/Runner.xcworkspace
```

In Xcode:

1. Select the **Runner** project, then the **Runner** target, then **Signing & Capabilities**.
2. Tick *Automatically manage signing* and pick your team (your Apple ID works).
3. Change the **Bundle Identifier** to something unique, for example `com.yourname.musicsheets`. The default one is already taken.
4. Select your iPad as the run destination and press **Run**.

Or, once signing is set up, from the terminal:

```sh
flutter devices                    # find the iPad's id
flutter run --release -d <id>
```

Use `--release`: debug builds on iOS can only be launched from Xcode or Flutter tooling, not from the home screen.

### Troubleshooting

- **"Untrusted Developer" when opening the app:** do step 5 of Option A.
- **Developer Mode is missing in Settings:** connect the iPad to the computer and start AltServer, Sideloadly or Xcode first, then check again.
- **App no longer opens after about a week:** the free signing certificate expired. Open AltStore and refresh it (**My Apps → Refresh All**), or re-install it with the same tool.
- **AltStore says the app limit is reached:** a free Apple ID allows 3 apps including AltStore. Remove another sideloaded app.
- **Xcode says the bundle identifier is not available:** use your own identifier (Option C, step 3).

## Using the app on iPad

- Import PDFs with **Import PDFs** in the library. Files are copied into the app, so the originals can be removed afterwards.
- The wide layout with a navigation rail is used automatically on iPad. It also adapts when the window is resized.
- Library data (database, PDFs, recordings) lives inside the app's own storage. Use **Settings** to create and restore backups. Deleting the app deletes the library, so make a backup first.
- Metadata lookups are optional (Settings) and use MusicBrainz. On iOS they run while the app is open; there are no background lookups on iOS.

## Development

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

### Releasing

1. Bump `version:` in `pubspec.yaml` (for example `1.1.0+2`) and merge it.
2. Push a tag with the same version: `git tag v1.1.0 && git push origin v1.1.0`. The workflow fails if the tag and `pubspec.yaml` disagree.

[.github/workflows/release.yml](.github/workflows/release.yml) then builds the signed Android APK and the unsigned iOS IPA, attaches both to a GitHub release, and publishes the AltStore source to GitHub Pages ([tool/build_altstore_site.sh](tool/build_altstore_site.sh) generates it from [altstore/](altstore/)). Without the `ANDROID_KEYSTORE_BASE64` secret the APK is signed with the debug key.

One-time repository setup for the AltStore source: in **Settings → Pages** set the source to **GitHub Actions**, and in **Settings → Environments → github-pages** allow deployments from the tag pattern `v*`.

## License

MusicSheets is released under the [MIT License](LICENSE). It depends on third-party software with its own
licenses, including the proprietary Syncfusion Flutter PDF package; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
