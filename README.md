# MidiKeyPrinter

마스터 MIDI 키보드 입력을 받아 소리를 내는 미니 DAW/샘플러입니다.
건반을 누르면 콘솔에 Note On/Off, 벨로시티, 채널, 음이름을 출력하고,
동시에 AVAudioEngine + AVAudioUnitSampler로 실제 소리를 냅니다.

CoreMIDI/AVFoundation을 쓰는 순수 Swift Package(SPM) 프로젝트입니다.
Windows(VS Code)에서 편집하고, Mac에서 Xcode 또는 터미널로 빌드/실행합니다.
전체 목표와 단계별 계획은 [ROADMAP.md](ROADMAP.md) 참고.

## 현재 상태

- **1단계** 건반 입력 파싱, **2단계** 피아노 발음, **3단계** 밴드 악기(기타·베이스·드럼)
  기반까지 코드 작성 완료.
- CoreMIDI/AVFoundation은 Apple 전용이라 **Mac에서만 빌드·실행·테스트할 수 있습니다.**
  아직 Mac 빌드 검증 전이라 컴파일 에러가 있을 수 있습니다.

## 집에서 (Mac) 이어서 하기

1. 이 폴더를 Mac으로 복사하거나 git으로 pull/clone
2. USB 또는 블루투스로 마스터 키보드 연결
3. 순서대로 확인 (순수 로직부터 검증하는 게 문제를 빨리 찾음)

   **1) 순수 로직 테스트 — 키보드 없이 됨**
   ```bash
   cd MidiKeyPrinter
   swift test
   ```

   **2) 전체 빌드 (CoreMIDI/AVFoundation 링크 확인)**
   ```bash
   swift build
   ```

   **3) 실행**
   ```bash
   swift run
   ```

   **Xcode에서 실행하려면**
   - Xcode 실행 → File > Open... → 이 폴더 안의 `Package.swift` 선택
   - 좌상단 스킴이 `MidiKeyPrinter`인지 확인 후 Run (⌘R)
   - 하단 콘솔(⇧⌘Y로 표시)에서 출력 확인

4. 건반을 누르면 아래처럼 출력되고, 동시에 피아노 소리가 납니다.
   ```
   MIDI 입력 연결됨: Your Keyboard Name
   악기 로드: Acoustic Grand Piano
   MIDI 키보드 입력 대기 중... (Ctrl+C로 종료)
   Note ON  - channel: 1, note: 60 (C4), velocity: 100
   Note OFF - channel: 1, note: 60 (C4)
   ```

## 할 수 있는 것

- **건반 입력 출력** — Note On/Off, Control Change, Program Change, Pitch Bend 등을
  콘솔에 사람이 읽을 수 있게 표시(음이름 포함).
- **피아노 발음** — macOS 내장 General MIDI 사운드뱅크로 별도 다운로드 없이 소리.
- **악기 전환** — 키보드의 Program Change 버튼을 누르면 GM 악기(기타·현악·관악 등)로
  라이브 전환. 카탈로그는 [ROADMAP.md](ROADMAP.md) 참고.
- **드럼 패드 매핑** — 타악 뱅크를 로드하면 건반마다 다른 타악기(킥/스네어/하이햇 등)가
  나도록 재배치. 단, 지금은 드럼 모드로 들어가는 라이브 트리거가 미정 상태.

## 참고

- 첫 실행 시 macOS가 "터미널이 MIDI를 사용하려 합니다" 같은 권한 요청을
  띄우면 허용해 주세요.
- 연결된 MIDI 장치가 없으면 "연결된 MIDI 입력 장치가 없습니다" 메시지가 뜹니다.
  이 경우 키보드 연결 상태를 오디오 MIDI 설정(Audio MIDI Setup.app)에서 확인하세요.
- 내장 사운드뱅크(`gs_instruments.dls`)를 못 찾으면 메시지를 띄우고 기본 음색으로
  대체합니다. 앱이 죽지는 않습니다.

## 프로젝트 구조

```
MidiKeyPrinter/
├── Package.swift
├── ROADMAP.md
├── Sources/
│   ├── MIDICore/                 ← 순수 로직 (Apple 의존 없음, swift test 대상)
│   │   ├── MIDIMessage.swift     ← MIDIMessage enum
│   │   ├── MIDIParser.swift      ← 바이트 스트림 파서 (running status 포함)
│   │   ├── NoteName.swift        ← 노트 번호 → 음이름(C4 등)
│   │   ├── GMInstrument.swift    ← General MIDI 악기 카탈로그
│   │   └── DrumKit.swift         ← 타악기 종류 + 건반 배치(DrumMap)
│   └── MidiKeyPrinter/           ← 실행 파일
│       ├── MIDIListener.swift    ← CoreMIDI 입력 → MIDIMessage
│       ├── Synth.swift           ← AVAudioEngine + Sampler 발음, 악기/드럼 전환
│       └── main.swift            ← 배선(listener → 출력 + synth)
└── Tests/
    └── MIDICoreTests/            ← 순수 로직 단위 테스트
```
