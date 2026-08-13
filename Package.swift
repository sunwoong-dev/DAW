// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MidiKeyPrinter",
    platforms: [
        .macOS(.v12)
    ],
    targets: [
        // 순수 MIDI 로직. Apple 프레임워크에 의존하지 않아 어디서든 컴파일·테스트된다.
        .target(
            name: "MIDICore",
            path: "Sources/MIDICore"
        ),
        // 실행 파일. CoreMIDI로 입력을 받아 MIDICore로 해석한다.
        .executableTarget(
            name: "MidiKeyPrinter",
            dependencies: ["MIDICore"],
            path: "Sources/MidiKeyPrinter",
            linkerSettings: [
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AudioToolbox")
            ]
        ),
        // 순수 파서 검증용 테스트. CoreMIDI 없이 이 타깃만 빌드·실행된다.
        .testTarget(
            name: "MIDICoreTests",
            dependencies: ["MIDICore"],
            path: "Tests/MIDICoreTests"
        )
    ]
)
