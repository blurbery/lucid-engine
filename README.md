<p align="center">
  <img src="docs/branding/lucid-engine-mark.png" width="180" height="180" alt="Lucid Engine logo">
</p>

<h1 align="center">Lucid Engine</h1>
<p align="center"><strong>The playback engine inside Vivid.</strong></p>
<p align="center">Video and audio playback for iPhone, iPad and Apple TV apps, as a Swift package.</p>
<p align="center">
  <img src="https://img.shields.io/badge/Apple-iOS%20%C2%B7%20tvOS-3B82F6?style=flat-square&amp;logo=apple&amp;logoColor=white" alt="Apple: iOS and tvOS">
  <img src="https://img.shields.io/badge/Swift-Package%20Manager-F05138?style=flat-square&amp;logo=swift&amp;logoColor=white" alt="Swift Package Manager">
  <a href="https://github.com/blurbery/lucid-engine/releases/latest"><img src="https://img.shields.io/github/v/release/blurbery/lucid-engine?style=flat-square&amp;label=release&amp;color=3B82F6&amp;display_name=release" alt="Latest GitHub release"></a>
  <a href="#licence"><img src="https://img.shields.io/badge/licence-LGPL--2.1%2B-3B82F6?style=flat-square" alt="Licence: LGPL-2.1-or-later for this repository's own files"></a>
  <a href="https://discord.gg/3jcxk3vJ4X"><img src="https://img.shields.io/badge/discord-join-8B5CF6?style=flat-square&amp;logo=discord&amp;logoColor=white" alt="Join the Vivid Discord"></a>
  <a href="https://github.com/sponsors/blurbery"><img src="https://img.shields.io/badge/sponsor-%E2%9D%A4-EA4AAA?style=flat-square&amp;logo=githubsponsors&amp;logoColor=white" alt="Sponsor blurbery on GitHub"></a>
</p>
<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="Examples/LucidPlayer.swift">Example</a> ·
  <a href="#documentation">Documentation</a> ·
  <a href="docs/formats.md">Formats</a> ·
  <a href="docs/options.md">Options</a> ·
  <a href="https://github.com/blurbery/lucid-engine/releases">Releases</a> ·
  <a href="docs/app-store-and-licensing.md">Licensing</a> ·
  <a href="https://github.com/blurbery/vivid">Vivid</a> ·
  <a href="https://discord.gg/3jcxk3vJ4X">Discord</a> ·
  <a href="https://github.com/sponsors/blurbery">Sponsor</a>
</p>

---

Lucid Engine is [libmpv](https://mpv.io) and [FFmpeg](https://ffmpeg.org) with every library they need, plus a video and audio output written for Apple's own AVFoundation layers.
It is the engine inside [Vivid](https://github.com/blurbery/vivid), an Apple media client by blurbery, and any app can use it.

> [!NOTE]
> It is a C library with a large set of options, not a drop-in player view.
> If your files already play in `AVPlayer`, use that instead: it is simpler and adds nothing to your app's size.

## Why use it

- **Plays what AVPlayer won't.** MKV, AVI, TS, HLS, DASH and hundreds of other formats, with ASS, SRT, PGS and VobSub subtitles.
- **Hardware decoding.** H.264, HEVC, AV1, VP9 and ProRes go through VideoToolbox where the device supports them.
- **HDR and Dolby Vision.** HDR10, HLG and Dolby Vision profiles 5, 7 and 8 are handed to the system's display layer. Profile 7 is converted to 8.1.
- **AC-3 and E-AC-3 passthrough** to receivers and soundbars, with everything else decoded to PCM.
- **Built from source.** Every download is pinned by checksum, and each release has a provenance report. See [components](docs/components.md).

## Requirements

<table width="100%">
  <thead>
    <tr><th align="left">Requirement</th><th align="left" width="10000">Details</th></tr>
  </thead>
  <tbody>
    <tr><td><strong>Video playback</strong></td><td>iOS 17 or tvOS 17 and later</td></tr>
    <tr><td><strong>Xcode</strong></td><td>16.3 or later for the Swift example</td></tr>
    <tr><td><strong>Devices</strong></td><td>arm64 iPhone, iPad and Apple TV</td></tr>
    <tr><td><strong>Simulators</strong></td><td>Apple silicon Macs only (no x86_64 slice)</td></tr>
    <tr><td><strong>Not supported</strong></td><td>macOS, Mac Catalyst, visionOS, watchOS</td></tr>
    <tr><td><strong>App size</strong></td><td>About 22 MB for a small test app with nothing else in it</td></tr>
  </tbody>
</table>

The package resolves for iOS 14 and tvOS 14, but the `avfoundation` video output refuses to start below 17.

## Quick start

<!-- BEGIN GENERATED: release -->
The current release is **0.5.3**:

```swift
.package(url: "https://github.com/blurbery/lucid-engine", exact: "0.5.3")
```

It is built from [`blurbery/vivid` at `0820d24`](https://github.com/blurbery/vivid/tree/0820d24fddd4f5f861d5c688bb137095e951c9c5/engine).
<!-- END GENERATED: release -->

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

<table width="100%">
  <thead>
    <tr><th align="left">Guide</th><th align="left" width="10000">What it covers</th></tr>
  </thead>
  <tbody>
    <tr><td><a href="docs/getting-started.md">Getting started</a></td><td>Setup, SwiftUI, seeking, tracks, background playback, simulators and troubleshooting</td></tr>
    <tr><td><a href="docs/options.md">Options</a></td><td>The options Lucid Engine adds to mpv, and the mpv options worth setting</td></tr>
    <tr><td><a href="docs/formats.md">Formats</a></td><td>What plays, what doesn't, and known limits</td></tr>
    <tr><td><a href="docs/app-store-and-licensing.md">App Store and licensing</a></td><td>LGPL duties, privacy manifest and permissions</td></tr>
    <tr><td><a href="docs/components.md">Components</a></td><td>Exact library versions, licences, patches, the <code>SiloDirect</code> product and how to rebuild</td></tr>
  </tbody>
</table>

For everything mpv itself does, see the [mpv manual](https://mpv.io/manual/stable/) and [`client.h`](https://github.com/mpv-player/mpv/blob/v0.41.0/include/mpv/client.h).

## The second product: SiloDirect

`SiloDirect` is a separate engine for direct connections to a [Silo](https://github.com/Silo-Server) media server.
Most apps don't need it.
It is not part of `LucidEngine`, must not be linked in the usual way, and Vivid's wrapper inside it is **GPL-3.0-only** with an Apple distribution permission.
Read [its section](docs/components.md#silo-direct-engine-silodirect) before using it.

## Versions

Versions follow Vivid's needs, and before 1.0 a minor release can change behaviour, so pin an exact version.
Release notes are on the [releases page](https://github.com/blurbery/lucid-engine/releases).

This repository holds only the package.
The build pipeline, patches and tests are in [`engine/`](https://github.com/blurbery/vivid/tree/main/engine) in Vivid's repository.

## Support

Report a problem with the package in [this repository's issues](https://github.com/blurbery/lucid-engine/issues), with the version, device, OS and an mpv log.
Report security problems privately, as Vivid's [security policy](https://github.com/blurbery/vivid/blob/main/SECURITY.md) describes.

For help and news, join the [Vivid Discord](https://discord.gg/3jcxk3vJ4X).
If you'd like to support development of Lucid Engine and Vivid, you can sponsor me on [GitHub Sponsors](https://github.com/sponsors/blurbery).

## Licence

Each library keeps its own licence: [`NOTICE`](NOTICE) lists them and [`LICENSES`](LICENSES) has the texts.
This repository's own files, including the docs and the example but not the logo, are LGPL-2.1-or-later; see [`LICENSE`](LICENSE).

[LGPL-2.1](LICENSE) · [Library notices](NOTICE) · [Licence texts](LICENSES) · [App Store and licensing](docs/app-store-and-licensing.md)

The Lucid Engine name and logo are my brand, and the LGPL doesn't cover the logo files in [`docs/branding`](docs/branding).
You can say your app uses Lucid Engine and link here, but forks and other projects need my written permission to use the logo or present themselves as Lucid Engine.

Maintainer: blurbery.
