# App Store and licensing

This is a practical summary, not legal advice.
The licence texts decide, and you should get advice for a commercial app.

## What the LGPL asks of your app

mpv, FFmpeg, FriBidi, libplacebo and uchardet are used under LGPL-2.1-or-later, and `LucidEngine` links them statically.
If you distribute an app that uses it, the LGPL expects you to:

1. Say that your app uses these libraries, and include their copyright notices and licences. [`NOTICE`](../NOTICE) and [`LICENSES`](../LICENSES) have what you need.
2. Offer the libraries' source, including Vivid's patches. Each [release](https://github.com/blurbery/lucid-engine/releases) attaches it as `source-*` files, with checksums in `SOURCE-SHA256SUMS`. Keep your own copy for the version you ship.
3. Let people relink your app with a changed version of the libraries. An open-source app does this by publishing its source. A closed-source app would need to offer its object files or something equivalent.
4. Allow reverse engineering for debugging those changes.

Whether the App Store's terms fit the LGPL is a long-running debate.
Vivid's Apple distribution permission covers Vivid's own code only.
It does not cover mpv, FFmpeg or any other library here.

The `SiloDirect` product is different: Vivid's wrapper in it is GPL-3.0-only, with that permission.
Don't add it to a closed-source app.

Codec patents are a separate question from copyright licences, and this package grants no patent licence for formats such as HEVC.

## Privacy manifest

The frameworks in `LucidEngine` carry no privacy manifest, so your app's own `PrivacyInfo.xcprivacy` has to cover them.
A linked app uses `stat`, `fstat`, `lstat`, `fstatfs` and `mach_absolute_time`, which fall under Apple's required-reason API categories for file timestamps, disk space and system boot time.
Choose the reasons that match your app from [Apple's list](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api).

## Permissions and settings

| Setting | When you need it |
| --- | --- |
| `UIBackgroundModes` with `audio` | Sound should continue in the background |
| `NSLocalNetworkUsageDescription` | The app plays from servers on the local network |
| `tls-verify=yes` in mpv | Always. App Transport Security is not expected to cover the engine's own network connections, and mpv doesn't check certificates by default |

Xcode adds 18 small placeholder frameworks to the app, one for each static framework.
Their `Info.plist` gives a minimum OS of 100.0 on purpose, to avoid an App Store validation error.
It doesn't affect which devices your app runs on.
