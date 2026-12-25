# Releasing Tivvel

Run these steps on macOS from the `app/` directory of the full Tivvel checkout. The bundle builder uses the checkout’s pet artwork and license.

1. Use the initial values in `Resources/Info.plist` for the first release. For subsequent releases, set `CFBundleShortVersionString` to the new version and increment `CFBundleVersion`. The bundle and release tag use this file.
2. For a notarized release, install a Developer ID Application certificate with its private key and run `xcrun notarytool store-credentials notary` once for the same developer team.
3. Run `./scripts/release.sh`. It builds arm64 and x86_64 and checks the slices. If the Intel build fails, the script reports the error and packages arm64 only.
4. Verify the download with `(cd dist && shasum -a 256 -c Tivvel.dmg.sha256)`. When ready to publish, run the printed `gh release create` command from the same project directory. It attaches `Tivvel.dmg` and its checksum and marks the release as latest. If the tag is new, make sure the default branch on GitHub contains the source you built.

The script uses the first valid Developer ID Application identity, timestamps the app and disk image, and staples a notarization ticket to each. A signing or notarization failure stops the release. An empty identity search produces an ad-hoc app and a warning that the image is unnotarized.

Tivvel uses the hardened runtime with Apple Events enabled for its Terminal and iTerm2 automation. Its listener stays on loopback. The existing helper supplies the narrow `sudo -n pmset` permission.

If a force-quit leaves `dist/.release-work` behind, remove that directory once you’ve confirmed the previous run has stopped.
