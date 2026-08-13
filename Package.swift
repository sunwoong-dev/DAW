// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MidiKeyPrinter",
    platforms: [
        .macOS(.v12)
    ],
    targets: [
        .executableTarget(
            name: "MidiKeyPrinter",
            path: "Sources/MidiKeyPrinter",
            linkerSettings: [
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreFoundation")
            ]
        )
    ]
)
