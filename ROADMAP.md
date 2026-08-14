# DAW 프로젝트 로드맵

마스터 키보드 입력을 받아 소리를 내는 나만의 미니 DAW/샘플러를 만드는 것이 최종 목표다.
키보드는 소리를 만들지 않고, 어떤 건반을 얼마나 세게 눌렀는지(note, velocity)와 on/off만
MIDI 메시지로 보낸다. 소리를 만드는 것은 전적으로 이 프로그램의 몫이다.

## 단계별 목표

1. **건반 입력을 터미널에 출력** — 현재 단계
   - CoreMIDI로 입력을 받아 Note On/Off, velocity, channel을 콘솔에 출력.
   - 구현 위치: `Sources/MidiKeyPrinter/main.swift`

2. **실제 피아노 소리 출력**
   - `AVAudioEngine` + `AVAudioUnitSampler`로 받은 note/velocity를 발음.
   - 무료 SoundFont(.sf2) 또는 macOS 내장 신디로 피아노 음색부터 시작.

3. **밴드 악기 사운드**
   - 클래식 기타, 일렉 기타, 베이스, 드럼 등.
   - 음색은 SoundFont/샘플 교체로 확장. 드럼은 건반마다 다른 소리를 배정(드럼 패드 방식).

4. **클래식 현악** — 바이올린, 비올라, 첼로, 콘트라베이스 등

5. **관악** — 브라스, 플룻, 클라리넷 등

6. **그 외 타악** — 팀파니, 마림바 등

7. **일상 소리 (커스텀 샘플러)**
   - 파도, 박수, 말소리 등 임의의 오디오 파일을 악기로 사용.
   - 원리: 샘플을 루트 노트(예: C4)에 얹고, 다른 건반은 재생 속도를 바꿔 피치 이동.
     - 재생 속도 = `2^((누른note - 루트note) / 12)` (12반음 = 1옥타브 = 속도 2배)
   - 구현: `AVAudioUnitSampler`에 파일 로드(쉬움) 또는
     `AVAudioPlayerNode` + rate 계산으로 직접 구현(자유도 높음).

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

## 진행 현황 메모 (코드 작성 완료, Mac 빌드 검증 전)

- **1단계 파서 정리 완료**: 파싱 로직을 순수 `MIDICore` 타깃으로 분리. 한 패킷의 여러
  메시지 전부 파싱(화음/빠른 연주 누락 해결), running status 처리, SysEx/시스템 메시지
  건너뛰기. 단위 테스트로 검증(`swift test`).
- **2단계 피아노 완료**: `Synth`(AVAudioEngine + AVAudioUnitSampler)가 내장 GM
  사운드뱅크에서 피아노(program 0)를 로드해 발음.
- **3~6단계 기반 마련**: `GMInstrument` 카탈로그에 기타/베이스/드럼/현악/관악/타악의
  GM program 번호 정리. `Synth.loadInstrument(_:)`로 program만 바꾸면 같은 사운드뱅크로
  악기 교체. 키보드의 Program Change 버튼을 누르면 라이브로 악기가 바뀐다.
  드럼 킷은 타악 뱅크(usesPercussionBank)에서 로드.
- **미검증**: AVAudioUnitSampler API 시그니처, 내장 사운드뱅크 경로, 프레임워크 링크는
  Mac `swift build`로 확인 필요.
