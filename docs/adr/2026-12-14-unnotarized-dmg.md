# 2026-12-14 · Distributing a Mac build without notarization

Run `bash scripts/package-dmg.sh` on macOS to build a universal DMG from a clean checkout.
The app uses an ad hoc signature. The filename and all five READMEs disclose the lack of Apple notarization.
Publish the DMG and its SHA-256 file together, then update the versioned README links. A checksum checks the downloaded bytes and does not authenticate the developer.
