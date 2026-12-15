// swift-tools-version:5.9
//
// Lucid Engine 0.3.0: libmpv, FFmpeg and every library they use, built
// from upstream source by Vivid's pipeline at blurbery/vivid
// 54c023bebff4c84a279d4afdc7af0bcd87099734. See README.md.

import PackageDescription

/// Release assets of this repository, built by Vivid's pipeline.
let release = "https://github.com/blurbery/lucid-engine/releases/download/v0.3.0"

/// A framework (or MoltenVK's static library) Vivid's pipeline builds. The
/// checksum is the SHA-256 of the zip, as listed in the release's
/// `SHA256SUMS`.
func built(_ name: String, _ checksum: String) -> Target {
    .binaryTarget(name: name, url: "\(release)/\(name).xcframework.zip", checksum: checksum)
}

let binaries: [Target] = [
    built("Libass", "a98b5c01efe7bc7b303d83c0843086fae9e968f03c7b52b2113ac0e28f36445d"),
    built("Libavcodec", "001e011bb15f024afe31bffc0e41aa1a85f256eb0a35877d8c1a4785a417f7db"),
    built("Libavdevice", "a0eba61374684b18f7242c4ce80042dffe97b75310ccbe3fd258aa46af825e0d"),
    built("Libavfilter", "f433f2e2849ab0c2838ed1670f6fb5b07e6edcda6aa69dd06b6b7454bb39e3f5"),
    built("Libavformat", "6eacbf27ec14d9f662ea91a703c63aa08825eecd0725bed47c2887c5ae37cb79"),
    built("Libavutil", "e0c4344b943f337ecef38ae5f680e8a3017d6f0e612a8b743f4a5a683de2a98f"),
    built("Libbluray", "ac5ad1d89a1faa4f67b41fedf8bf8bde1189bc68fc78094a594c3f52fb1c8fdd"),
    built("Libdav1d", "364cd65dabc5a3c5a58f137b82773b9c30cba05181ea58a65abec0d5e3191875"),
    built("Libdovi", "731f0052253b52047ce94f9ecddefc81001a49c059c31cd9d45a5a9f4897cbd3"),
    built("Libfreetype", "59046c5906a795668e39ff673c7617b57a6cd62b3f0715b942747ace27bfa163"),
    built("Libfribidi", "c273ccf00d36e9197cad74dd930e95cb2043755d9777ac38ff1c32ced471cba6"),
    built("Libharfbuzz", "fe6cd6ea684167ba9a1f3371247acfb4da487b9ecd5634163c0359b003482d8d"),
    built("Libmpv", "2073f2a14cbfc6f7c2a0c346f5e60d5660286319eb8c7a1391a5fab952ec781e"),
    built("Libplacebo", "c2d1af5f633e841ee30865c8f474829b66255f577f82820eb405c3c78adb7023"),
    built("Libshaderc_combined", "94c2b42ef1b3bb82b5537da5395c294b7c648cb8070e5d1804e32f8803100cb7"),
    built("Libswresample", "a61f06e327178680abbf3ce0ae7d0f4f78363f66ddedf7eda322dd670ead182c"),
    built("Libswscale", "5090e54645f772ae951758a9837ba21667318f5a210e37381a832a6643b77780"),
    built("Libuavs3d", "208fc6ea5919c2642a544eac8081fa553f1c91e725d5a70414024bbb20dc21c4"),
    built("Libuchardet", "24883f9146b076ceafe747710cdc5fcf5aec6c2472d327c954404f404b6253fd"),
    built("Libunibreak", "7df693945c8ffa6d7f745af6a97f4bcced640feee153d7066fd41f505389322d"),
    built("MoltenVK", "d8faaffe58b0e50eb74d23adc2191050789d0857b90986d7581711d9c821b0dc"),
    built("lcms2", "988fb88d0a9f5b23916d12c12202244d65847848687beecdfcaff1a2898e2f04"),
]

let binaryNames = binaries.map(\.name)

/// The Silo direct-connection engine: VDC, a dynamic framework that is not
/// part of LucidEngine. Do not link the SiloDirect product. Copy
/// VDC.framework into the app, sign it, and load it with dlopen when the
/// feature is first used (see README.md). SwiftPM offers a binary target to
/// an app only through a target of the package, so SiloDirectShim, which has
/// no code, carries it.
let siloDirect: [Target] = [
    built("VDC", "5e31d87034cdfff26f91f556c1793c8f5c18801eda64c7270bc2a85530d81154"),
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
                .linkedFramework("IOSurface"),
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
