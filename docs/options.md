# Options

Set these with `mpv_set_option_string` before `mpv_initialize`.
Options marked "live" can also be changed during playback, with `mpv_set_property_async`.
All of mpv v0.41.0's own options that apply to iOS and tvOS are there too; see the [mpv manual](https://mpv.io/manual/stable/).

## mpv options worth setting

| Option | Suggested | mpv's default | Why |
| --- | --- | --- | --- |
| `vo` | `avfoundation` | probes | The engine's only on-screen video output |
| `ao` | `avfoundation` | tries `audiounit` first | Needed for passthrough and for the options below |
| `hwdec` | `videotoolbox` (`no` in simulators) | `no` | Hardware decoding |
| `tls-verify` | `yes` | `no` | Checks HTTPS certificates against the system's trust store |
| `demuxer-max-bytes` | `64MiB` | `150MiB` | Memory for data read ahead |
| `demuxer-max-back-bytes` | `32MiB` | `50MiB` | Memory for data already played |
| `keep-open` | `yes` | `no` | Holds the last frame at the end |
| `osd-level` | `0` | `1` | Hides mpv's on-screen messages |
| `audio-spdif` | `ac3,eac3` | empty | Turns on passthrough. Set it only when the output supports it |

## Video options Lucid Engine adds

| Option | Values | Default | Live | Meaning |
| --- | --- | --- | --- | --- |
| `avfoundation-sub-brightness` | 0 to 100 | `100` | yes | Subtitle brightness as a percentage. Useful for HDR, where white text can glare |
| `avfoundation-pip-composite-osd` | `yes`, `no` | `no` | yes | Draws subtitles into the picture, so they show in Picture in Picture |
| `avfoundation-queue-lead-ms` | 0 to 1000 | `128` | yes | How early mpv hands over each frame |
| `avfoundation-presentation` | `media`, `host` | `host` on tvOS, `media` on iOS | no | How frames are timed: against the media clock or the host clock |
| `avfoundation-composite-osd` | `yes`, `no` | `no` | no | Accepted but does nothing |

## Audio options Lucid Engine adds

| Option | Values | Default | Live | Meaning |
| --- | --- | --- | --- | --- |
| `ao-avfoundation-manage-audio-session` | `yes`, `no` | `yes` | no | Lets the engine configure, activate and deactivate `AVAudioSession`. Use `no` if your app does |
| `ao-avfoundation-accept-compressed` | `yes`, `no` | `yes` | no | Allows AC-3 and E-AC-3 passthrough. `audio-spdif` must also be set |
| `ao-avfoundation-max-lookahead` | 0 to 10 s | `0` (off) | no | tvOS only. Limits how far decoded audio runs ahead, for AirPlay. Since 0.5.2 the audio clock also waits for the first sound, which keeps HomePods in sync |
| `ao-avfoundation-compressed-lead` | 1 to 30 s | `8` | no | Passthrough audio kept ahead of the clock |
| `ao-avfoundation-compressed-buffer` | 0.5 to 2 s | `2` | no | Passthrough audio queued before starting |
| `ao-avfoundation-compressed-start-grace` | 1 to 30 s | `2` | no | Wait before a stuck passthrough start is retried, then dropped to PCM |
| `ao-avfoundation-compressed-first-start-grace` | 0 to 30 s | `2` | no | The same, for the first start |
| `ao-avfoundation-compressed-anchor-start` | `yes`, `no` | `no` | no | Holds mpv's clock until passthrough audio is really playing |
| `ao-avfoundation-compressed-anchor-resume` | `yes`, `no` | `no` | no | The same after a pause |
| `ao-avfoundation-compressed-hold` | `yes`, `no` | `no` | yes | Suspends stall detection. Pause mpv as well |

The defaults suit most apps.
Lucid Engine adds options only, no new mpv properties.
