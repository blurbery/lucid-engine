# Lucid Engine

Lucid Engine is a video and audio playback engine for iPhone, iPad and Apple TV apps, packaged for Swift Package Manager.
It is [libmpv](https://mpv.io) and [FFmpeg](https://ffmpeg.org) with every library they need, plus a video and audio output written for Apple's own AVFoundation layers.

It is the engine inside [Vivid](https://github.com/blurbery/vivid), an Apple media client by blurbery, and any app can use it.

<!-- BEGIN GENERATED: release -->
The current release is **0.5.1**:

```swift
.package(url: "https://github.com/blurbery/lucid-engine", exact: "0.5.1")
```

It is built from [`blurbery/vivid` at `d1a708a`](https://github.com/blurbery/vivid/tree/d1a708aa6a369bebd456a56cc04333aec17da7db/engine).
<!-- END GENERATED: release -->

## Why use it

- **Plays what AVPlayer won't.** MKV, AVI, TS, HLS, DASH and hundreds of other formats, with ASS, SRT, PGS and VobSub subtitles.
- **Hardware decoding.** H.264, HEVC, AV1, VP9 and ProRes go through VideoToolbox where the device supports them.
- **HDR and Dolby Vision.** HDR10, HLG and Dolby Vision profiles 5, 7 and 8 are handed to the system's display layer. Profile 7 is converted to 8.1.
- **AC-3 and E-AC-3 passthrough** to receivers and soundbars, with everything else decoded to PCM.
- **Built from source.** Every download is pinned by checksum, and each release has a provenance report. See [components](docs/components.md).

It is a C library with a large set of options, not a drop-in player view.
If your files already play in `AVPlayer`, use that instead: it is simpler and adds nothing to your app's size.

## Requirements

| | |
| --- | --- |
| Video playback | iOS 17 or tvOS 17 and later |
| Xcode | 16.3 or later for the Swift example |
| Devices | arm64 iPhone, iPad and Apple TV |
| Simulators | Apple silicon Macs only (no x86_64 slice) |
| Not supported | macOS, Mac Catalyst, visionOS, watchOS |
| App size | About 22 MB for a small test app with nothing else in it |

The package resolves for iOS 14 and tvOS 14, but the `avfoundation` video output refuses to start below 17.

## Quick start

1. Add the package with the line above, and add the `LucidEngine` product to your app target.
2. Exclude the Intel simulator in the target's build settings, or generic simulator builds fail to link:

   ```
   EXCLUDED_ARCHS[sdk=iphonesimulator*] = x86_64
   EXCLUDED_ARCHS[sdk=appletvsimulator*] = x86_64
   ```

3. Copy [`Examples/LucidPlayer.swift`](Examples/LucidPlayer.swift) into your app. It is a small Swift wrapper around libmpv with a view, transport controls, events, audio session handling and safe teardown.
4. Play something:

   ```swift
   let player = try LucidPlayer()
   player.view.frame = view.bounds
   view.addSubview(player.view)

   player.onEvent = { event in
       if case .failed(let reason) = event { print("Playback failed: \(reason)") }
   }
   player.load(URL(string: "https://example.com/video.mkv")!)

   // When you are finished:
   player.close()
   ```

[Getting started](docs/getting-started.md) explains what the wrapper does and how to use it from SwiftUI.

## Five things to know first

1. **Never make a blocking mpv call on the main thread.** The video output waits for the main thread, so the two can deadlock. Use the `_async` functions, and call `mpv_terminate_destroy` from another queue.
2. **Certificate checks are off by default in mpv.** Set `tls-verify=yes`, or HTTPS streams accept any certificate. The example does this.
3. **Set `vo=avfoundation`, `ao=avfoundation` and `hwdec=videotoolbox` yourself.** mpv's defaults pick another audio output and decode in software.
4. **Keep the display layer alive until `mpv_terminate_destroy` returns.** mpv holds only its address.
5. **Read [App Store and licensing](docs/app-store-and-licensing.md) before you ship.** mpv, FFmpeg and some other parts are LGPL and statically linked, which puts duties on your app.

## Documentation

| Guide | What it covers |
| --- | --- |
| [Getting started](docs/getting-started.md) | Setup, SwiftUI, seeking, tracks, background playback, simulators and troubleshooting |
| [Options](docs/options.md) | The options Lucid Engine adds to mpv, and the mpv options worth setting |
| [Formats](docs/formats.md) | What plays, what doesn't, and known limits |
| [App Store and licensing](docs/app-store-and-licensing.md) | LGPL duties, privacy manifest and permissions |
| [Components](docs/components.md) | Exact library versions, licences, patches, the `SiloDirect` product and how to rebuild |

For everything mpv itself does, see the [mpv manual](https://mpv.io/manual/stable/) and [`client.h`](https://github.com/mpv-player/mpv/blob/v0.41.0/include/mpv/client.h).

## The second product: SiloDirect

`SiloDirect` is a separate engine for direct connections to a [Silo](https://github.com/Silo-Server) media server.
Most apps don't need it.
It is not part of `LucidEngine`, must not be linked in the usual way, and Vivid's wrapper inside it is **GPL-3.0-only** with an Apple distribution permission.
Read [its section](docs/components.md#silo-direct-engine-silodirect) before using it.

## Versions and support

Versions follow Vivid's needs, and before 1.0 a minor release can change behaviour, so pin an exact version.
Release notes are on the [releases page](https://github.com/blurbery/lucid-engine/releases).

This repository holds only the package.
The build pipeline, patches and tests are in [`engine/`](https://github.com/blurbery/vivid/tree/main/engine) in Vivid's repository.
Report a problem with the package in [this repository's issues](https://github.com/blurbery/lucid-engine/issues), with the version, device, OS and an mpv log.
Report security problems privately, as Vivid's [security policy](https://github.com/blurbery/vivid/blob/main/SECURITY.md) describes.

## Licence

Each library keeps its own licence: [`NOTICE`](NOTICE) lists them and [`LICENSES`](LICENSES) has the texts.
This repository's own files, including the docs and the example, are LGPL-2.1-or-later; see [`LICENSE`](LICENSE).

Maintainer: blurbery.
