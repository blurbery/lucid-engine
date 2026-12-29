// swift-tools-version:5.9
//
// Lucid Engine 0.5.3: libmpv, FFmpeg and every library they use, built
// from upstream source by Vivid's pipeline at blurbery/vivid
// 0820d24fddd4f5f861d5c688bb137095e951c9c5. See README.md.

import PackageDescription

/// Release assets of this repository, built by Vivid's pipeline.
let release = "https://github.com/blurbery/lucid-engine/releases/download/v0.5.3"

/// A framework Vivid's pipeline builds. The checksum is the SHA-256 of the
/// zip, as listed in the release's `SHA256SUMS`.
func built(_ name: String, _ checksum: String) -> Target {
    .binaryTarget(name: name, url: "\(release)/\(name).xcframework.zip", checksum: checksum)
}

let binaries: [Target] = [
    built("Libass", "8369a15cdef1ca88be7818f6289da590d1ffaefaecd895893ff937bd3df0ee46"),
    built("Libavcodec", "c7c92deb5fe9c0f67ff0551daa367ed5bde033bc9e520fe12bdad12795e600e6"),
    built("Libavdevice", "3b2257840d326144e8732d0fc8f9c8761a4a461f74a9b6a5f6897a9b50e431d7"),
    built("Libavfilter", "d468d141b0e4e070b59f3580f311f90e173228175ea8c9775bdc28fe90cdecfc"),
    built("Libavformat", "a9714fda930ae28740e5dfffeb11589b44b6dad8b7d6ad7664b304d6397493a1"),
    built("Libavutil", "5e0dbe141bdfced7790eeeae705806405e49b40d428b9b35c9f5a7d71e3a2515"),
    built("Libdav1d", "364cd65dabc5a3c5a58f137b82773b9c30cba05181ea58a65abec0d5e3191875"),
    built("Libdovi", "731f0052253b52047ce94f9ecddefc81001a49c059c31cd9d45a5a9f4897cbd3"),
    built("Libfreetype", "00e0d1cf540bc758d0f945c042ccbaae1408a556d4291ec18ce54308b08916e4"),
    built("Libfribidi", "c273ccf00d36e9197cad74dd930e95cb2043755d9777ac38ff1c32ced471cba6"),
    built("Libharfbuzz", "fe6cd6ea684167ba9a1f3371247acfb4da487b9ecd5634163c0359b003482d8d"),
    built("Libmpv", "ea7ca9afe4ad898955bb1ce846155af1c9938efa2a5510315725e4a811b8cb21"),
    built("Libplacebo", "8dadd4a49164854dbb4971614205ce570709d2ffb4ef1d3aa50ddd3a848cee5d"),
    built("Libswresample", "c18fdb9496b43fc30053df9b144656debcad77a7243cf25525607d79be6a2c9e"),
    built("Libswscale", "3c6b6e9e0b97ec1cf1e65653fdbf19491f940e574a2d55247aa4107270f036d2"),
    built("Libuavs3d", "208fc6ea5919c2642a544eac8081fa553f1c91e725d5a70414024bbb20dc21c4"),
    built("Libuchardet", "24883f9146b076ceafe747710cdc5fcf5aec6c2472d327c954404f404b6253fd"),
    built("Libunibreak", "7df693945c8ffa6d7f745af6a97f4bcced640feee153d7066fd41f505389322d"),
]

let binaryNames = binaries.map(\.name)

/// The Silo direct-connection engine: VDC, a dynamic framework that is not
/// part of LucidEngine. Do not link the SiloDirect product. Copy
/// VDC.framework into the app, sign it, and load it with dlopen when the
/// feature is first used (see docs/components.md). SwiftPM offers a binary target to
/// an app only through a target of the package, so SiloDirectShim, which has
/// no code, carries it.
let siloDirect: [Target] = [
    built("VDC", "7c17aa1513ab21a012fb6b44dd45f0c2231f2ebde961c7e2902f0320ecace63f"),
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
                .linkedLibrary("hvf"),
            ]
        ),
    ] + binaries + siloDirect
)
