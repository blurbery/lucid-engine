# Formats

This lists what the build contains.
It is not a test report: only some combinations have been checked on devices.

## Video

| Codec | Decoding |
| --- | --- |
| H.264, HEVC, AV1, VP9, ProRes | VideoToolbox where the device supports the codec, otherwise software |
| MPEG-1, MPEG-2, MPEG-4, H.263 | Software. Set `hwdec-codecs=all` to try VideoToolbox |
| VP8, VC-1, VVC, AVS3, Theora and FFmpeg's other decoders | Software |

HDR10 and HLG are passed to the system.
Dolby Vision profiles 5 and 8 play natively, and profile 7 is converted to 8.1.
Dolby Vision in AV1 (profile 10) has no special handling.

## Audio

FFmpeg's decoders cover AAC, AC-3, E-AC-3, TrueHD, DTS, FLAC, Opus, ALAC, MP3, Vorbis and many more.
Only AC-3 and E-AC-3 can pass through to a receiver. TrueHD and DTS are decoded to PCM.

## Containers, streaming and subtitles

| | |
| --- | --- |
| Containers | MKV, WebM, MP4, MOV, TS, M2TS, AVI, FLV, Ogg and FFmpeg's other demuxers |
| Streaming | HLS, DASH, HTTP, HTTPS, RTMP, RTSP, RTP, UDP, TCP and FTP |
| Your own source | mpv's `mpv_stream_cb_add_ro`, to supply the bytes yourself |
| Subtitles | SRT, ASS/SSA, WebVTT, PGS, VobSub, DVB, MP4 timed text and CEA-608 |
| Chinese subtitles | Drawn in PingFang on iOS and tvOS 18.4 and later. On 18.0 to 18.3, characters no Japanese or Korean font has show as boxes. Since 0.5.3 |

## Not included

- FairPlay and other DRM
- Encoding, and writing files other than the S/PDIF wrapper passthrough uses
- Blu-ray and DVD disc menus and structures
- SMB, NFS and SFTP. Read the file yourself and use `mpv_stream_cb_add_ro`
- Lua and JavaScript scripts, C plugins and yt-dlp
- Screenshots from the video output

## Known limits

- **Rotated video.** Hardware-decoded clips with rotation metadata, such as portrait phone videos, play unrotated. Use `hwdec=no` for them.
- **Container cropping.** Matroska crop values aren't applied to the picture.
- **Pausing in the last moments of a file.** Audio already queued can play on after the picture pauses, and a file with sound only can report its end early.
- **Speeding up.** The reported position can stand still for about a second after the speed goes up, then catch up.
- **Dolby Vision decoded in software.** Colours can be wrong, including in simulators.
- **Malformed HLS playlists.** Since 0.5.1, FFmpeg refuses a master playlist that has media playlist tags, such as `#EXT-X-TARGETDURATION`, before its variants.
- **Full-range software video.** It is shown as video range, so blacks and whites can clip.

## Swift modules

| Module | `import` |
| --- | --- |
| `Libmpv`, `Libass`, `Libdav1d`, `Libdovi`, `Libuavs3d`, `Libuchardet`, `Libunibreak` | Works |
| `Libavcodec`, `Libavdevice`, `Libavfilter`, `Libavformat`, `Libavutil`, `Libswresample`, `Libswscale` | Works since 0.5.1 |
| `Libfreetype`, `Libfribidi`, `Libharfbuzz`, `Libplacebo` | Fails: for linking only |

The libraries that don't import still link, and mpv uses them normally.
