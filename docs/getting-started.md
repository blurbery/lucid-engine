# Getting started

This guide uses [`Examples/LucidPlayer.swift`](../Examples/LucidPlayer.swift), a small Swift wrapper around libmpv.
Copy it into your app and change it as you need.

## Set up the target

1. Add the package and the `LucidEngine` product, as the [README](../README.md#quick-start) shows. The product links every system framework the engine needs.
2. Set the deployment target to iOS 17 or tvOS 17, or later.
3. Set `EXCLUDED_ARCHS[sdk=iphonesimulator*]` and `EXCLUDED_ARCHS[sdk=appletvsimulator*]` to `x86_64`.
4. For sound in the background, add `audio` to `UIBackgroundModes`.
5. For servers on the local network, add `NSLocalNetworkUsageDescription`.
6. If your app runs on anything before iOS or tvOS 18.4, add `-weak-lhvf` to Other Linker Flags. `libhvf` is new in 18.4, and a strong link stops the app from launching on earlier versions.

Then `import Libmpv`. It has the whole of mpv's C API.

## Use it from SwiftUI

```swift
import SwiftUI

struct VideoSurface: UIViewRepresentable {
    let player: LucidPlayer
    func makeUIView(context: Context) -> LucidVideoView { player.view }
    func updateUIView(_ view: LucidVideoView, context: Context) {}
}

struct PlayerScreen: View {
    let url: URL
    @State private var player: LucidPlayer?

    var body: some View {
        ZStack {
            Color.black
            if let player { VideoSurface(player: player) }
        }
        .ignoresSafeArea()
        .onAppear {
            guard player == nil else { return }
            player = try? LucidPlayer()
            player?.load(url)
        }
        .onDisappear {
            player?.close()
            player = nil
        }
    }
}
```

## How the wrapper works

**Video.** The engine draws into an `AVSampleBufferDisplayLayer` that your app owns.
Its address goes in mpv's `wid` option, as an `Int64`, before `mpv_initialize`.
The layer needs a superlayer before a file loads, and must outlive `mpv_terminate_destroy`.
The engine adds its own sibling layer for subtitles.

**Threads.** The video output makes synchronous calls to the main thread.
If the main thread is inside a blocking mpv call at that moment, both wait forever.
The wrapper only uses `mpv_set_property_async` and `mpv_command_async`, and reads events on its own queue.

**Events.** mpv calls the wake-up callback on its own threads, and no mpv call is allowed inside it.
The wrapper hops to its queue and drains `mpv_wait_event` there.
In Swift 6 mode, keep that callback out of a `@MainActor` type: a closure written there traps when mpv calls it from another thread.

**The end of a file.** With `keep-open=yes` the last frame stays up and mpv sends no `MPV_EVENT_END_FILE`.
Watch the `eof-reached` property instead.

**Teardown.** `close()` clears the callback, then destroys mpv on the engine's queue while the main thread stays free.

## Common tasks

| Task | How |
| --- | --- |
| Start part way in | `player.load(url, startAt: 600)` |
| Send request headers | `player.load(url, headers: ["Authorization": "Bearer ..."])` |
| Seek | `player.seek(to: 90)` or `player.skip(by: -10)` |
| Change speed | `player.setRate(1.5)` |
| Choose tracks | `selectAudioTrack(id:)` and `selectSubtitleTrack(id:)`. Observe mpv's `track-list` property for the ids |
| Add a subtitle file | the `sub-add` command, with the file's URL |
| Pass AC-3 and E-AC-3 to a receiver | set `audio-spdif` to `ac3,eac3` |
| Go to the background | set `vid` to `no`, then to `auto` on return. The wrapper does this |

## Simulators

Use `hwdec=no` in a simulator, as the wrapper does.
Decoding there is in software, so check HDR, Dolby Vision, passthrough and performance on a device.

## When something goes wrong

Ask mpv for its log with `mpv_request_log_messages(handle, "v")` and print each `MPV_EVENT_LOG_MESSAGE`.
Remove private URLs and tokens before sharing a log.

| Symptom | Likely cause |
| --- | --- |
| `No layer given: set --wid` | `wid` wasn't set before `mpv_initialize` |
| `needs iOS or tvOS 17 or later` | The video output doesn't run on this OS version |
| Link errors for `x86_64` | The Intel simulator isn't excluded |
| The app freezes when opening, seeking or closing | A blocking mpv call on the main thread |
| Sound but no picture | `vo` isn't `avfoundation`, or the layer has no size or superlayer |
| HTTPS fails with a self-signed certificate | `tls-verify=yes` is doing its job. Use a trusted certificate |
