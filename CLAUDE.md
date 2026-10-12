# CLAUDE.md — MidiKeyPrinter (DAW) 작업 지침

이 프로젝트에서 Claude가 따라야 할 지침이다. 전역 `~/.claude/CLAUDE.md`보다 이 파일이 우선한다.

## 프로젝트 개요

- 마스터 키보드 MIDI 입력을 받아 소리를 내는 나만의 미니 DAW/샘플러.
- 최종 목표와 단계별 계획은 `ROADMAP.md` 참조. 현재 1단계(건반 입력을 터미널에 출력).
- GitHub: https://github.com/sunwoong-dev/DAW.git
- **프로젝트 이름은 "DAW"다.** 로컬 폴더명(`MidiKeyPrinter`)은 코드 저장소일 뿐, Obsidian
  노트·frontmatter의 `project` 값·태그는 항상 `DAW`로 쓴다.

## 커밋/푸시 후 Obsidian 노트 작성

- 커밋·푸시 후 활동/코딩 로그 노트는 `C:\Users\A\Obsidian Vault\Projects\DAW\04_활동로그\코딩로그\`
  에 작성한다. `Projects\MidiKeyPrinter\` 폴더는 만들지 않는다(과거 실수로 갈라졌다가 병합됨).
- frontmatter: `project: DAW`, 태그는 `["#project/DAW", ...]` 형식.
- 새 노트를 만들면 `DAW 코딩로그.md`와(단계 완료 시) `00_개요.md`의 목록에도 링크를 추가한다.

## 개발 환경

- **편집은 Windows(PowerShell)**, **빌드/실행은 Mac**에서 한다.
- CoreMIDI, AVFoundation은 Apple 전용이라 Windows에서는 컴파일/실행/테스트가 불가능하다.
  Windows에서는 코드 작성·구조 설계·문서화까지만 하고, 실행 확인은 Mac 몫으로 남긴다.
- Swift Package Manager(SPM) 프로젝트다. Mac에서 `swift build`, `swift run`, `swift test`.
- Mac에서 Xcode로 열 때는 `Package.swift`를 File > Open으로 연다.

## 응답 스타일

- 모든 자연어 출력은 한국어.
- 사용자는 MIDI/오디오/DAW 도메인을 배워가는 중이다. 새 개념(MIDI 메시지, 샘플링, 피치
  시프트 등)은 원리부터 짚어 설명하고, 코드만 던지지 않는다.
- 불확실하면 단정하지 말고 근거와 함께 설명한다. 특히 "이 기기에서만 그렇다" 같은
  표준/비표준 구분을 분명히 한다.

## 코딩 규칙

- 기존 코드의 스타일(한국어 주석, 명명, 들여쓰기)을 그대로 따른다.
- 새 기능은 한 파일에 몰아넣지 말고 역할별로 파일을 나눈다
  (예: MIDI 파싱, MIDI 입력, 오디오 엔진 분리).
- 순수 로직(예: MIDI 바이트 파싱, 피치 계산)은 부수효과에서 떼어내 `swift test`로
  검증 가능하게 짠다. Mac 없이도 Windows에서 로직 검증이 되도록.
- 매직 넘버(status 바이트 0x90 등)는 의미를 주석이나 상수로 남긴다.

## 코드 구조 (현재)

- `Sources/MIDICore/` — 순수 로직 타깃(Apple 의존 없음, `swift test` 대상):
  `MIDIMessage`(메시지 타입), `parseMIDIMessages`(파서), `noteName`(음이름),
  `describe`(메시지 → 콘솔/로그 한 줄), `GMInstrument`(GM 악기 카탈로그), `DrumKit`(타악기 배치).
- `Sources/DAWEngine/` — CLI·GUI가 공유하는 엔진 타깃(CoreMIDI/AVFoundation 의존):
  `MIDIListener`(CoreMIDI 입력 → MIDIMessage), `Synth`(AVAudioEngine + Sampler 발음,
  악기/드럼 전환).
- `Sources/MidiKeyPrinter/` — CLI 실행 파일: `main`만 있음(배선·콘솔 출력).
- `Sources/MidiKeyPrinterUI/` — GUI 실행 파일(SwiftUI): `MidiKeyPrinterUIApp`(진입점),
  `AppState`(엔진을 감싼 화면 상태), `ContentView`/`PianoKeyboardView`/
  `InstrumentPickerView`/`DrumPadView`/`LogView`(화면 구성 요소).
- `Tests/MIDICoreTests/` — 순수 로직 테스트.

## 진행 현황

- 1단계(파서 정리)와 2단계(피아노 발음)는 **Mac에서 실행 확인 완료**(소리·입력 정상, CLI 기준).
- 3~6단계는 `GMInstrument` + `Synth.loadInstrument`로 GM program을 바꿔 악기를 교체하는
  구조로 진행 중. 드럼은 소리는 되지만 CLI에서는 진입 트리거가 없었음 — GUI 드럼 킷
  버튼/패드로 해결.
- **GUI 착수**: `MidiKeyPrinterUI` 타깃 신설. 시각적 건반, 악기 선택 버튼, 드럼 패드
  그리드, MIDI 로그 패널까지 코드 작성. **Mac 빌드/실행 미검증** — SwiftUI는 레이아웃을
  화면으로만 확인할 수 있어 CLI보다 왕복이 잦을 수 있다. 트랙/타임라인/믹서는 미착수.
  자세한 내용은 `ROADMAP.md`의 "GUI 로드맵" 참조.

## Git 워크플로

- 커밋 메시지·PR 설명은 한국어, UTF-8 인코딩 확인.
- 커밋 메시지는 `type: 설명` 형식(feat/fix/docs/refactor 등).
- push, force-push, 원격 브랜치 삭제 등 되돌리기 어려운 작업은 실행 전 확인받는다.
- 사용자가 명령어를 직접 실행하는 경우가 많으니, 요청 시 명령어를 알려주고
  Claude가 임의로 실행하지 않는다.
