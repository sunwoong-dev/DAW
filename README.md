# MidiKeyPrinter

마스터 MIDI 키보드 입력을 받아 소리를 내는 미니 DAW/샘플러입니다.
건반을 누르면 콘솔에 Note On/Off, 벨로시티, 채널, 음이름을 출력하고,
동시에 AVAudioEngine + AVAudioUnitSampler로 실제 소리를 냅니다.

CoreMIDI/AVFoundation을 쓰는 순수 Swift Package(SPM) 프로젝트입니다.
Windows(VS Code)에서 편집하고, Mac에서 Xcode 또는 터미널로 빌드/실행합니다.
전체 목표와 단계별 계획은 [ROADMAP.md](ROADMAP.md) 참고.

## 현재 상태

- **CLI(`MidiKeyPrinter`)**: 1단계(건반 입력 파싱)·2단계(피아노 발음)·3단계(밴드 악기 기반)
  **Mac에서 실행 확인 완료**(소리·입력 정상).
- **GUI(`MidiKeyPrinterUI`)**: 시각적 건반, 악기 선택 버튼, 드럼 패드, 이펙트 랙,
  트랙/타임라인/믹서(멀티트랙 녹음·편집) 코드 작성 완료. **Mac 빌드/실행 미검증.**
- CoreMIDI/AVFoundation은 Apple 전용이라 **Mac에서만 빌드·실행·테스트할 수 있습니다.**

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

   **3) CLI 실행 (콘솔)**
   ```bash
   swift run MidiKeyPrinter
   ```

   **4) GUI 실행 (SwiftUI 창) — 아직 미검증**
   ```bash
   swift run MidiKeyPrinterUI
   ```
   창이 제대로 안 뜨면 Xcode에서 `MidiKeyPrinterUI` 스킴으로 실행해보세요(Dock 아이콘·
   권한 처리를 Xcode가 더 안정적으로 해줍니다).

   **Xcode에서 실행하려면**
   - Xcode 실행 → File > Open... → 이 폴더 안의 `Package.swift` 선택
   - 좌상단 스킴을 `MidiKeyPrinter`(CLI) 또는 `MidiKeyPrinterUI`(GUI)로 선택 후 Run (⌘R)
   - CLI는 하단 콘솔(⇧⌘Y로 표시)에서 출력 확인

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
- **악기 전환** — 키보드의 Program Change 버튼을 누르면 GM 악기(피아노·기타·베이스·드럼)로
  라이브 전환. 카탈로그는 [ROADMAP.md](ROADMAP.md) 참고.
- **드럼 패드 매핑** — 타악 뱅크를 로드하면 건반마다 다른 타악기(킥/스네어/하이햇 등)가
  나도록 재배치. CLI만으로는 드럼 모드로 들어가는 트리거가 없지만, GUI의 Drum Kit
  버튼/패드 클릭으로 진입할 수 있습니다.
- **이펙트 체인(AU 플러그인, 미검증)** — 기타/베이스는 macOS 내장 사운드뱅크 음질이
  떨어져서, 설치된 서드파티 AU 이펙트(디스토션·앰프 시뮬레이터 등)를 GUI의 이펙트
  탭에서 걸 수 있습니다. 악기마다 체인을 따로 유지합니다.
- **트랙/타임라인/믹서(미검증)** — 가변 개수 트랙 추가/삭제, 트랙마다 악기·이펙트·
  볼륨·팬·뮤트·솔로 독립. "레코드 암"한 트랙에 라이브 연주를 실제 오디오 파일로
  녹음하고, 타임라인에서 클립을 드래그로 옮기거나 컨텍스트 메뉴로 자르기/복제.
- **GUI 화면(미검증)** — 눌린 건반이 하이라이트되는 시각적 건반, GM 카탈로그 버튼으로
  악기 전환, 드럼 패드 그리드, 이펙트 랙, 트랙 목록·타임라인·믹서, MIDI 메시지 로그 패널.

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
│   │   ├── MIDIMessage.swift          ← MIDIMessage enum
│   │   ├── MIDIParser.swift           ← 바이트 스트림 파서 (running status 포함)
│   │   ├── MIDIMessageDescription.swift ← 메시지 → 콘솔/로그 한 줄
│   │   ├── NoteName.swift             ← 노트 번호 → 음이름(C4 등)
│   │   ├── GMInstrument.swift         ← General MIDI 악기 카탈로그
│   │   ├── DrumKit.swift              ← 타악기 종류 + 건반 배치(DrumMap)
│   │   ├── Project.swift              ← 프로젝트(트랙 목록)
│   │   ├── Track.swift                ← 트랙(악기·볼륨·팬·뮤트·솔로·클립)
│   │   └── AudioClip.swift            ← 타임라인 위의 오디오 클립(이동/자르기/복제)
│   ├── DAWEngine/                 ← CLI·GUI가 공유하는 엔진 (CoreMIDI/AVFoundation)
│   │   ├── MIDIListener.swift    ← CoreMIDI 입력 → MIDIMessage
│   │   ├── GMSoundBank.swift     ← 내장 GM 사운드뱅크 로딩(경로·뱅크 상수, 공용)
│   │   ├── Synth.swift           ← (CLI용) AVAudioEngine + Sampler 발음, 악기/드럼 전환
│   │   ├── EffectsChain.swift    ← AU 이펙트 체인(플러그인 스캔·로드·연결)
│   │   ├── TrackEngine.swift     ← (GUI용) 트랙 하나의 발음·이펙트·녹음·재생
│   │   ├── Transport.swift       ← 재생/녹음 상태·재생헤드 시간
│   │   └── ProjectEngine.swift   ← 트랙 그래프 관리 + 라이브 입력 라우팅
│   ├── MidiKeyPrinter/            ← CLI 실행 파일
│   │   └── main.swift            ← 배선(listener → 콘솔 출력 + synth)
│   └── MidiKeyPrinterUI/          ← GUI 실행 파일(SwiftUI, 미검증)
│       ├── MidiKeyPrinterUIApp.swift ← 진입점
│       ├── AppState.swift            ← Project+ProjectEngine을 감싼 화면 상태
│       ├── ContentView.swift         ← 메인 창 레이아웃
│       ├── TransportBarView.swift    ← 재생/녹음/정지
│       ├── TrackListView.swift       ← 트랙 추가/삭제·헤더 컨트롤
│       ├── TimelineView.swift        ← 클립 배치·이동·자르기·복제
│       ├── MixerView.swift           ← 채널 스트립(볼륨/팬/뮤트/솔로)
│       ├── PianoKeyboardView.swift   ← 시각적 건반
│       ├── InstrumentPickerView.swift ← 악기 선택 버튼
│       ├── DrumPadView.swift         ← 드럼 패드 그리드
│       ├── EffectsRackView.swift     ← 이펙트 체인 화면(플러그인 추가/삭제/순서)
│       ├── AudioUnitPluginView.swift ← AU 플러그인 네이티브 설정 화면 끼워 넣기
│       └── LogView.swift             ← MIDI 로그 패널
└── Tests/
    └── MIDICoreTests/            ← 순수 로직 단위 테스트
```
