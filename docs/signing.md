# Distribution and updates

Official StageWidth packages use a persistent self-signed code-signing certificate. Apple has not notarized them. The certificate allows comparing releases against a known signer. It does not establish a verified publisher identity or confer Gatekeeper approval.

## Verify a download

Download the ZIP and its matching checksum into the same directory. Check both the filename and the digest published for the release. For example, run the following in that directory.

```sh
shasum -a 256 -c StageWidth-1.0.3-universal.zip.sha256
```

A checksum from the same download location can detect corruption. It cannot establish who published the archive. For a stronger check, compare the signer against a fingerprint you previously verified. From a trusted checkout, run this after unzipping, adjusting the path as needed.

```sh
bash tools/verify.sh "$HOME/Downloads/StageWidth.app"
```

The script verifies the signature and checks both architecture slices against the expected leaf certificate. Current SHA-256 fingerprint of the DER certificate follows.

```text
31745736d4030b9d9e4ba1b3acbcb53214385627cb42c5754b97a85a1f6e06d0
```

If verification fails, stop. A successful check is separate from the [macOS first-launch security check](https://support.apple.com/en-us/102445). No certificate installation, changes to system trust, disabling Gatekeeper or removal of quarantine attributes are needed by the app. A managed Mac may prohibit unnotarized software.

## What survives an update

Quit the old version and replace it in Applications. Keep the same bundle identifier and signing certificate. A person using a locally built copy or an earlier prototype must grant the public app its own permission. Only enable Accessibility for software you trust.

On macOS 27.2.1, two builds of a separate minimal probe had different code hashes and the same bundle identifier and self-signed certificate. The user granted Accessibility once. The replacement returned true from `AXIsProcessTrusted()` without requesting access. A copy signed by a different key failed the original signature requirement. After revoking the probe's permission, the same check returned false. This experiment checked one system and a test app. It does not guarantee future macOS behavior or remove the first-launch warning.

If a previously granted entry stops working, first verify the installed copy. Quit duplicate copies. Remove only the affected app from the Accessibility list, add the verified app from Applications, then enable it. A standard update should not require changing permissions for other apps.

See [Apple TN3127 on code identity](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements), [self-signed certificates](https://developer.apple.com/library/archive/documentation/Security/Conceptual/CodeSigningGuide/Procedures/Procedures.html) and [notarization requirements](https://developer.apple.com/documentation/security/resolving-common-notarization-issues).

## Release checklist

1. Review the diff, update the version and build number in `Info.plist`, update the changelog and run `make test all`. The local build has its own identifier. Never ship it as the release.
2. On the maintainer's Mac, check that `security find-identity -p codesigning` lists the original StageWidth Release identity. The SHA-1 lookup value in the build script identifies the certificate for codesign. Verification also pins its SHA-256 fingerprint. The private key belongs in Keychain. Keep an encrypted backup of the complete signing identity in a separate secure location, outside Git, build folders and CI. If the key is lost or compromised, rotate deliberately and tell users to expect a new permission prompt.
3. Run `make release` from the exact source revision you plan to tag. Approve only the expected codesign request. The script builds both slices, signs, archives, extracts and checks the result. It never falls back to local signing. If you maintain a fork, use a unique identifier and your own signing identity and update the verifier.
4. Test the first launch from a downloaded archive on a clean Mac. Check the system warning, Accessibility, menu language, pausing and launching at login. Test the Safari round trip in both directions, a manually narrowed window, multiple displays and native full screen. Record the systems actually tested.
5. Create a GitHub pre-release for the reviewed tag. Attach only the universal ZIP and matching SHA-256 file from `dist/`. Use the changelog as release notes. Do not upload keychain exports, build caches or personal desktop captures. Publishing is manual. CI builds only the local variant.

The repository includes the compiled icon and illustrative GIF. To regenerate them, run `make icon` with librsvg and macOS iconutil, then `node tools/demo.mjs` with librsvg and FFmpeg installed.
