# DAW 프로젝트 로드맵

마스터 키보드 입력을 받아 소리를 내는 나만의 미니 DAW/샘플러를 만드는 것이 최종 목표다.
키보드는 소리를 만들지 않고, 어떤 건반을 얼마나 세게 눌렀는지(note, velocity)와 on/off만
MIDI 메시지로 보낸다. 소리를 만드는 것은 전적으로 이 프로그램의 몫이다.

## 단계별 목표

상태 표시: ✅ 코드 완료(Mac 검증됨) · 🚧 기반은 됐지만 마무리 필요 · ⏳ 착수 전.

1. **건반 입력을 터미널에 출력** — ✅ **Mac에서 실행 확인됨**(입력값 콘솔 출력 정상)
   - CoreMIDI로 입력을 받아 Note On/Off, velocity, channel, 음이름을 콘솔에 출력.
   - 구현 위치: `Sources/MIDICore/`(파서), `Sources/MidiKeyPrinter/MIDIListener.swift`, `main.swift`

2. **실제 피아노 소리 출력** — ✅ **Mac에서 실행 확인됨**(소리 정상)
   - `AVAudioEngine` + `AVAudioUnitSampler`가 macOS 내장 GM 사운드뱅크로 발음.
   - 구현 위치: `Sources/MidiKeyPrinter/Synth.swift`

3. **밴드 악기 사운드** — 🚧
   - 기타(나일론/스틸/클린/디스토션)·베이스: ✅ `GMInstrument` 카탈로그 + Program Change로
     라이브 전환 가능.
   - 드럼: ✅ 타악기 13종 + 건반 배치(`DrumMap`)까지 코드 완료. 소리는 나게 돼 있음.
   - ⚠️ **TODO — 드럼 모드 진입 트리거 미정.** 지금은 `Synth.loadInstrument(.drumKit)`을
     코드에서 직접 불러야만 드럼으로 바뀐다. 실제 연주 중 전환할 방법이 없다. 후보:
     1. 특정 건반/패드 하나를 "드럼 모드 토글"로 예약
     2. MIDI 채널 10(표준 드럼 채널) — 키보드가 특정 패드를 ch10으로 보내도록 설정
     3. 어사이너블 CC 버튼
     → 키보드에 패드/어사이너블 버튼이 있는지에 따라 결정.
   - 🚧 **이펙트 체인(AU 플러그인 호스팅, 2026-08-19 착수)** — macOS 내장 GM 사운드뱅크가
     기타/베이스는 음질이 떨어져서(피아노만 그나마 쓸만함), 서드파티 AU 이펙트
     플러그인(디스토션·앰프 시뮬레이터 등)을 오디오 체인에 걸어 보완하기로 함.
     `Sources/DAWEngine/EffectsChain.swift`: `AVAudioUnitComponentManager`로 설치된
     AU 이펙트 스캔 → `AVAudioUnit.instantiate`로 비동기 로드 → 샘플러 뒤에 체인으로 연결.
     **악기별로 별도 체인**을 가진다(일렉기타는 디스토션+리버브, 베이스는 컴프레서만 거는
     식으로 서로 다른 세팅 유지) — `Synth`가 인스트루먼트 키(program+뱅크)별로
     `EffectsChain`을 등록해두고, 악기 전환 시 이전 체인은 `deactivate()`(연결만 해제,
     세팅 보존), 새 체인은 `activate()`. GUI는 `EffectsRackView`(이펙트 탭)에서 플러그인
     추가/삭제/순서 변경 + `requestViewController`로 플러그인 네이티브 UI 열람. **코드
     완료, Mac 미검증** — 아래 "미검증 항목" 참고.
     (2026-08-19 추가: GUI에 트랙 시스템이 들어오면서, GUI 쪽 `EffectsChain`은 이제
     "악기별"이 아니라 `TrackEngine`이 트랙 하나당 하나씩 직접 소유한다 — 아래 "트랙/
     타임라인/믹서" 참고. `Synth`(CLI)는 여기 설명대로 악기별 체인 그대로 유지.)
   - **범위 축소(2026-08-19 결정)**: 실제로 쓸 악기를 피아노/기타(어쿠스틱+일렉)/베이스/
     드럼으로 한정하기로 함. 아래 4~6단계(현악/관악/멜로딕 타악)는 **범위에서 제외됨** —
     `GMInstrument` 카탈로그에서도 삭제함.

4~6. ~~클래식 현악 / 관악 / 그 외 타악(멜로딕)~~ — **범위에서 제외됨(2026-08-19)**.
   바이올린·트럼펫·마림바 등은 `GMInstrument` 카탈로그에서 삭제했다. 필요해지면
   `GMInstrument(program:)`로 GM program 번호만 알면 언제든 다시 추가 가능(3단계와 같은
   Program Change 메커니즘 그대로 재사용).

7. **일상 소리 (커스텀 샘플러)** — ⏳ 착수 전.
   - 파도, 박수, 말소리 등 임의의 오디오 파일을 악기로 사용.
   - 원리: 샘플을 루트 노트(예: C4)에 얹고, 다른 건반은 재생 속도를 바꿔 피치 이동.
     - 재생 속도 = `2^((누른note - 루트note) / 12)` (12반음 = 1옥타브 = 속도 2배)
   - 구현: `AVAudioUnitSampler`에 파일 로드(쉬움) 또는
     `AVAudioPlayerNode` + rate 계산으로 직접 구현(자유도 높음).

## GUI 로드맵

큐베이스/로직/에이블톤처럼 화면·버튼으로 조작하는 형태로 확장한다. 새 실행 타깃
`MidiKeyPrinterUI`(SwiftUI)를 추가했고, CLI가 쓰던 `MIDIListener`/`Synth`를
`DAWEngine` 라이브러리로 뽑아 CLI·GUI가 공유한다.
**원칙: 되는 기능부터 만들고, 안 되는 기능은 로드맵에 명시적으로 "미착수"로 남긴다.**

- 🚧 시각적 건반(눌린 건반 하이라이트) + MIDI 로그 패널 — 코드 완료, **Mac 미검증**
- 🚧 악기 전환 버튼(GMInstrument 카탈로그 기반) — 코드 완료, **Mac 미검증**.
  3~6단계 악기 전환이 여기서 버튼으로 붙음.
- 🚧 드럼 패드 그리드 — 코드 완료, **Mac 미검증**. 3단계에서 미정이던 "드럼 모드 진입
  트리거"가 카탈로그의 Drum Kit 버튼 + 패드 클릭으로 해결됨(키보드로만 하던 걸
  마우스로도 가능하게).
- 🚧 이펙트 랙(`EffectsRackView`, AU 플러그인 호스팅) — 코드 완료, **Mac 미검증**.
  설치된 AU 이펙트 목록에서 추가 → 현재 악기 체인에 순서대로 쌓임(삭제·순서 변경) →
  플러그인 네이티브 설정 화면은 `requestViewController`로 시트에 띄움. 3단계 "이펙트
  체인" 항목 참고.
- 🚧 **트랙/타임라인/믹서(2026-08-19 착수)** — 라이브 연주기에서 진짜 멀티트랙 DAW로
  확장. **코드 완료, Mac 미검증.**
  - 모델(`Sources/MIDICore/`): `Project`(트랙 목록), `Track`(악기·볼륨·팬·뮤트·솔로·
    레코드암·클립 목록), `AudioClip`(파일 구간 + 타임라인 위치, 이동/자르기/복제가
    전부 순수 함수 — `Tests/MIDICoreTests/AudioClipTests.swift`로 검증됨, `swift test`
    가능).
  - 엔진(`Sources/DAWEngine/`): `TrackEngine`(트랙 하나 = 샘플러+이펙트체인+
    믹서노드+플레이어노드, 녹음은 `installTap`으로 트랙 출력을 파일에 받아 적음 —
    이펙트까지 통과한 소리 그대로 녹음됨), `Transport`(재생/녹음 상태·재생헤드 시간,
    `mach_absolute_time` 기반), `ProjectEngine`(공유 엔진에 트랙별 그래프를 붙이고,
    라이브 MIDI를 "레코드 암"된 트랙 하나로 라우팅). 사운드뱅크 로딩은 `GMSoundBank`로
    뽑아내 `Synth`(CLI)와 공용.
  - 화면(`Sources/MidiKeyPrinterUI/`): `TransportBarView`(재생/녹음/정지),
    `TrackListView`(트랙 추가/삭제, 악기·뮤트·솔로·레코드암·볼륨), `TimelineView`
    (클립 드래그 이동, 컨텍스트 메뉴로 자르기/복제 — 가장자리 드래그 트림·스냅은
    후속), `MixerView`(채널 스트립, 볼륨/팬/뮤트/솔로).
  - **범위 밖(후속 과제)**: 샘플 단위로 정확한 재생 동기화(지금은 재생헤드가 클립
    중간에서 시작하는 경우 처리 안 함), 프로젝트 저장/불러오기, undo/redo, 타임라인
    스냅/그리드, 가장자리 드래그로 정밀 트림.

### GUI 관련 알려진 제약 (v1, 의도적으로 단순화)

- `Synth`의 상태(현재 악기·드럼 모드)는 MIDI 콜백 스레드와 화면 버튼(메인 스레드)
  양쪽에서 바뀔 수 있어 완벽한 스레드 동기화는 아니다. 지금은 문제 생길 가능성 낮게
  보고 단순하게 둠 — 실제로 문제 보이면 그때 손본다.
- 창 하나에 탭(악기/드럼 패드/이펙트/로그)으로 나눈 제일 단순한 레이아웃. 도킹 패널이나
  다중 창 같은 건 아직 없다.
- 이펙트 체인 전환(`EffectsChain.activate`/`deactivate`)도 `AVAudioEngine.pause()`→
  재연결→`start()` 방식이라, 악기를 빠르게 연달아 바꾸면 짧은 끊김(클릭 노이즈)이
  날 수 있다. Mac에서 체감 확인 필요.

## 기술 배경 메모

### MIDI 메시지 구조
- 보통 3바이트: `[status] [data1] [data2]`
- status 상위 4비트 = 메시지 종류, 하위 4비트 = 채널(0~15).
- 주요 메시지:
  - Note On `0x90`: data1 = note number, data2 = velocity(0~127). velocity 0은 관례상 Note Off.
  - Note Off `0x80`: data1 = note, data2 = release velocity.
  - Control Change `0xB0`: 모듈레이션(CC1), 볼륨(CC7), 서스테인 페달(CC64) 등.
  - Pitch Bend `0xE0`, Program Change `0xC0`, Aftertouch `0xD0`/`0xA0`.
- note 60 = 가운데 도(C4). 전 세계 동일.
- 음이름/리듬/템포는 키보드가 보내지 않는다. 받는 쪽이 도착 시각을 기록해 해석한다.

### MIDI 표준성
- Note On/Off, note number, velocity는 완전 표준 — 브랜드 무관하게 동일 동작.
- 반쯤 표준: CC 번호(일부만 고정, 노브/슬라이더는 기기별 배정).
- 기기별: SysEx(`0xF0`, 제조사 전용), velocity 곡선 차이.
- 확장 규격: MPE, MIDI 2.0(신형 기기).
- 결론: note/velocity 기반 발음 앱은 어떤 키보드/신디를 꽂아도 동작한다.

### 소리를 만드는 방식
- **샘플 기반**: 실제 악기 소리를 녹음해 재생. SoundFont(.sf2), DLS, 상용 샘플 라이브러리.
  - 전 건반을 녹음하지 않고 몇 개만 녹음 후 피치 시프트로 중간 음을 채운다(멀티샘플).
  - 고품질일수록 velocity 레이어(세기별 녹음), 라운드 로빈(반복 방지)으로 용량이 커진다(수십 GB).
- **신디사이스**: 파형을 실시간 계산해 합성. 용량 작고 전자음에 강함.

### 플러그인/오디오 포맷
- AU(Audio Unit): macOS/iOS 표준, Swift/AVFoundation과 직결. 이 프로젝트의 핵심.
- VST3: 크로스플랫폼, 가장 널리 쓰임. AAX: Pro Tools 전용.

### 사운드 소스 구하기
- 무료: macOS 내장 신디(`AVAudioUnitSampler`, `DLSMusicDevice`), 무료 SoundFont(FluidR3 등),
  무료 AU/VST 플러그인(Spitfire LABS, Vital 등).
- 유료: Native Instruments Kontakt 라이브러리, 로직/스팀버그 사운드팩 등 고품질 대용량 샘플.
- 직접 만들 필요 없이 완성된 SoundFont/샘플을 로드해 사용하면 된다.

## 미검증 항목 (Mac에서 확인)

- `AVAudioUnitSampler` API 시그니처(`sendPressure(forKey:)` 등 버전별로 이름이 다를 수 있음)
- 내장 사운드뱅크 경로(`gs_instruments.dls`) 존재 여부
- `AVFoundation`/`AudioToolbox` 프레임워크 링크
- 파서/음이름/드럼 순수 로직은 `swift test`로 코드 자체는 검증됨(33케이스). Mac에서
  같은 결과가 나오는지만 확인하면 됨.
- **AU 이펙트 체인 관련(신규)**:
  - `AVAudioUnitComponentManager.shared().components(matching:)`이 실제로 설치된 서드파티
    AU 이펙트를 다 훑는지, 목록이 비어있으면(플러그인 미설치) 안내가 자연스러운지.
  - `AVAudioUnit.instantiate(with:options:)` 비동기 로드 성공/실패, 로드 시간.
  - 악기 전환 시 `EffectsChain.activate()`/`deactivate()`로 그래프를 갈아끼우는 동안
    클릭 노이즈나 짧은 끊김이 들리는지.
  - `AUAudioUnit.requestViewController`가 실제 설치된 플러그인들에서 네이티브 UI를
    잘 돌려주는지(플러그인마다 없을 수 있음 — 그때는 안내 문구로 대체됨).
- **트랙/타임라인/믹서 관련(신규)**:
  - 트랙 추가/삭제 시 `TrackEngine`이 공유 엔진에 attach/detach하는 동안(engine.pause↔
    start) 다른 트랙 재생이 끊기는지.
  - 녹음(`installTap`)→정지→재생(`scheduleSegment`) 왕복이 실제로 들리는지, 녹음
    파일(.caf)이 제대로 만들어지는지.
  - `Transport.currentTime`(`mach_absolute_time` 기반) 정확도 — 오래 재생할 때 밀리는지.
  - 뮤트/솔로 로직(`AppState.syncTrackAudioState`)이 볼륨을 0으로 밀어버리는 방식이라
    페이드 없이 뚝 끊기듯 들릴 수 있음 — 거슬리면 램프(fade) 추가 검토.
  - 타임라인 클립 드래그(`TimelineView`)가 SwiftUI `DragGesture` + 좌표 계산으로 짠
    프로토타입이라 픽셀 단위 정밀도·스크롤 중 드래그 등은 다듬어야 할 수 있음.
