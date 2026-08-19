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
        // MIDI 입력(CoreMIDI) + 발음(AVAudioEngine). CLI와 GUI가 공유하는 엔진.
        .target(
            name: "DAWEngine",
            dependencies: ["MIDICore"],
            path: "Sources/DAWEngine",
            linkerSettings: [
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AudioToolbox")
            ]
        ),
        // CLI 실행 파일. 콘솔에 출력.
        .executableTarget(
            name: "MidiKeyPrinter",
            dependencies: ["MIDICore", "DAWEngine"],
            path: "Sources/MidiKeyPrinter"
        ),
        // GUI 실행 파일. SwiftUI 창으로 건반·악기·드럼 패드를 보여준다.
        .executableTarget(
            name: "MidiKeyPrinterUI",
            dependencies: ["MIDICore", "DAWEngine"],
            path: "Sources/MidiKeyPrinterUI",
            linkerSettings: [
                .linkedFramework("SwiftUI"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AppKit")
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
