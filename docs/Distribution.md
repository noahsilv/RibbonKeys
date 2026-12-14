# Distribution for macOS

Both downloads contain the same RibbonKeys.app. The [installer](../Resources/Distribution.xml) offers the current user’s home folder as its only destination. After installing, look for `~/Applications/RibbonKeys.app`. The disk image lets you choose another folder. Quit previous copies first. Keep the app in one location so the Accessibility entry points to the copy you run.

## Verify a download

Download [SHA256SUMS.txt](https://github.com/noahsilv/RibbonKeys/releases/download/v1.0/SHA256SUMS.txt) into the same directory as the file you chose. In Terminal, change to that directory. For the installer, run

```sh
grep -F '  RibbonKeys-1.0-arm64-unsigned.pkg' SHA256SUMS.txt | shasum -a 256 -c -
```

For the disk image, run

```sh
grep -F '  RibbonKeys-1.0-arm64-unsigned.dmg' SHA256SUMS.txt | shasum -a 256 -c -
```

Look for **OK** and the expected filename. A checksum verifies that your download matches the published bytes. Apple’s Developer ID and notarization provide separate checks for publisher identity and software safety.

## Build both formats

From a clean checkout on the Mac architecture you want to support, run

```sh
make test
make package
```

Look in `.build/releases/` for a folder with the app version and processor architecture. The default command gives the app an ad hoc signature. The resulting package and disk image have `-unsigned` in their names. No Apple credentials are needed. For a copy to use on your own Mac you can also run `make app`.

The [packager](../Scripts/Package.py) creates the installer with `pkgbuild` and `productbuild` and the disk image with `hdiutil`. It checks what it built before moving files to the output folder.

- The app must contain the expected binary, icon, property list, license and code signature. Extra files and symlinks inside the app stop packaging.
- The expanded package must contain one application, the current-user restriction, the two setup screens and no installer scripts.
- The disk image is mounted read-only without opening Finder. The packager checks the app, Applications link and instructions, then detaches the image.
- The app files must match the staged copy, and both code signatures must pass strict verification. SHA-256 checksums are computed after all changes.

These checks do not run the installer, launch the helper or grant Accessibility access.

## Sign and notarize a future release

The public v1.0 downloads have no Developer ID signature or notarization. For a release that Gatekeeper can verify, the Apple Developer Program account holder needs to [create both Developer ID certificates](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/). Use the **Application** certificate for the app and disk image and the **Installer** certificate for the installer package. Both must belong to the same team and have their private keys available locally in Keychain.

1. Install Xcode or up-to-date Command Line Tools. Verify the signing tools with `xcrun --find notarytool` and `xcrun --find stapler`.
2. Use `security find-identity -v -p codesigning` and `security find-identity -v -p basic` to find the exact identity names on your Mac.
3. Set up a [notarization profile](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) with `xcrun notarytool store-credentials RibbonKeys`. Follow Apple’s prompts in Terminal. Keep private keys, passwords and API secrets in the appropriate local credential store. The packaging script needs only identity names and a profile name.
4. Replace the example names below with the two identities you verified. The final command sends the app and both downloads to Apple.

```sh
export DEVELOPER_ID_APPLICATION='Developer ID Application: Example (ABCDE12345)'
export DEVELOPER_ID_INSTALLER='Developer ID Installer: Example (ABCDE12345)'
export NOTARY_PROFILE='RibbonKeys'
make test
make notarize
```

The signing command checks both identities and the notary profile. It enables hardened runtime, timestamps the app signature and submits a ZIP of the app. After Apple accepts the app, the script attaches the ticket to it. It builds and signs the two outer containers, submits each separately, then attaches and validates their tickets. Missing credentials or a rejected submission stop the process. There is no automatic fallback to unsigned output.

Before distributing a new version, increment the versions in [Info.plist](../Resources/Info.plist), rebuild, verify the downloads on a second Mac and repeat the [manual shortcut checks](Review.md#manual-smoke-test). Publish the new files and checksums together under a new tag. Keep older releases unchanged.
