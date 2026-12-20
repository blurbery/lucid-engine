// swift-tools-version:5.9
//
// Lucid Engine 0.4.1: libmpv, FFmpeg and every library they use, built
// from upstream source by Vivid's pipeline at blurbery/vivid
// 0b3cec08f6cc7850bae4d8c631397810153a1d02. See README.md.

import PackageDescription

/// Release assets of this repository, built by Vivid's pipeline.
let release = "https://github.com/blurbery/lucid-engine/releases/download/v0.4.1"

/// A framework Vivid's pipeline builds. The checksum is the SHA-256 of the
/// zip, as listed in the release's `SHA256SUMS`.
func built(_ name: String, _ checksum: String) -> Target {
    .binaryTarget(name: name, url: "\(release)/\(name).xcframework.zip", checksum: checksum)
}

let binaries: [Target] = [
    built("Libass", "a98b5c01efe7bc7b303d83c0843086fae9e968f03c7b52b2113ac0e28f36445d"),
    built("Libavcodec", "1b3e166dd9a5731405175ebca4f9040f13800449895e97b3488e93939d2aa178"),
    built("Libavdevice", "cae665d6c6898d909ed43d995f24dddaffb596614d77b4d1b72d275f542dcc05"),
    built("Libavfilter", "a5589c9239a9dcbb500e47f342fc8d4fd57d8a08426abe41cd3fb2af00eee9c2"),
    built("Libavformat", "e650e6b048c22cd395812e2fba9ccd599cacf8cdd61a138efaca046d2d2cbae7"),
    built("Libavutil", "8b17cb270363dd61836709c80e7a690131519094e2dabcd97d4cf9ba921678fc"),
    built("Libdav1d", "364cd65dabc5a3c5a58f137b82773b9c30cba05181ea58a65abec0d5e3191875"),
    built("Libdovi", "731f0052253b52047ce94f9ecddefc81001a49c059c31cd9d45a5a9f4897cbd3"),
    built("Libfreetype", "59046c5906a795668e39ff673c7617b57a6cd62b3f0715b942747ace27bfa163"),
    built("Libfribidi", "c273ccf00d36e9197cad74dd930e95cb2043755d9777ac38ff1c32ced471cba6"),
    built("Libharfbuzz", "fe6cd6ea684167ba9a1f3371247acfb4da487b9ecd5634163c0359b003482d8d"),
    built("Libmpv", "93b862d3edda38c585ea374bb28b83f6bfb804ea26c03cc828b826c813ccd2ea"),
    built("Libplacebo", "8dadd4a49164854dbb4971614205ce570709d2ffb4ef1d3aa50ddd3a848cee5d"),
    built("Libswresample", "1d06f3551e8ba80281e7a0d8326c2b32ed80f908aa44c0df5ef85533f7665acd"),
    built("Libswscale", "f8cccc499cbb65b0ca389ab2176ae3d7fbe721cdb557ce6f5d0fe187157a0710"),
    built("Libuavs3d", "208fc6ea5919c2642a544eac8081fa553f1c91e725d5a70414024bbb20dc21c4"),
    built("Libuchardet", "24883f9146b076ceafe747710cdc5fcf5aec6c2472d327c954404f404b6253fd"),
    built("Libunibreak", "7df693945c8ffa6d7f745af6a97f4bcced640feee153d7066fd41f505389322d"),
]

let binaryNames = binaries.map(\.name)

/// The Silo direct-connection engine: VDC, a dynamic framework that is not
/// part of LucidEngine. Do not link the SiloDirect product. Copy
/// VDC.framework into the app, sign it, and load it with dlopen when the
/// feature is first used (see README.md). SwiftPM offers a binary target to
/// an app only through a target of the package, so SiloDirectShim, which has
/// no code, carries it.
let siloDirect: [Target] = [
    built("VDC", "b3c394a6d89985de6edc1e3379cb26b326deb9dc78754702478727dcab255e71"),
    .target(name: "SiloDirectShim", dependencies: [.target(name: "VDC")]),
]

let package = Package(
    name: "LucidEngine",
    platforms: [.iOS(.v14), .tvOS(.v14)],
    products: [
        // Every framework, plus the wrapper that links the system frameworks
        // and libraries they need. Import the frameworks by name, for example
        // `import Libmpv`.
        .library(name: "LucidEngine", targets: ["LucidEngine"] + binaryNames),
        // The Silo direct-connection engine, on its own. See `siloDirect`.
        .library(name: "SiloDirect", type: .dynamic, targets: ["SiloDirectShim"]),
    ],
    targets: [
        .target(
            name: "LucidEngine",
            dependencies: binaryNames.map { .target(name: $0) },
            // Exactly the system frameworks and libraries of Vivid's
            // engine/config/app-link.txt, which the pipeline's link test uses.
            linkerSettings: [
                .linkedFramework("Foundation"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("VideoToolbox"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("Security"),
                .linkedFramework("Metal"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("CoreText"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("UIKit"),
                .linkedFramework("OpenGLES"),
                .linkedFramework("CoreImage"),
                .linkedLibrary("c++"),
                .linkedLibrary("z"),
                .linkedLibrary("bz2"),
                .linkedLibrary("iconv"),
                .linkedLibrary("xml2"),
            ]
        ),
    ] + binaries + siloDirect
)
