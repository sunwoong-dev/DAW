# MidiKeyPrinter

DAW 프로젝트의 첫 단계: 마스터 MIDI 키보드에서 건반을 누르면 콘솔에
Note On/Off, 벨로시티, 채널을 출력하는 최소 예제입니다.

CoreMIDI를 사용하며, 순수 Swift Package(SPM)로 만들어져 있어 VS Code로
편집하고 Mac에서 Xcode로 열어 바로 빌드/실행할 수 있습니다.

## 집에서 (Mac) 이어서 하기

1. 이 폴더를 Mac으로 복사하거나 git으로 pull/clone
2. USB 또는 블루투스로 마스터 키보드 연결
3. 다음 둘 중 편한 방법으로 실행

   **터미널에서 바로 실행**
   ```bash
   cd MidiKeyPrinter
   swift run
   ```

   **Xcode에서 실행**
   - Xcode 실행 → File > Open... → 이 폴더 안의 `Package.swift` 선택
   - 좌상단 스킴이 `MidiKeyPrinter`인지 확인 후 Run (⌘R)
   - 하단 콘솔(⇧⌘Y로 표시)에서 출력 확인

4. 건반을 누르면 아래처럼 출력됩니다.
   ```
   MIDI 입력 연결됨: Your Keyboard Name
   MIDI 키보드 입력 대기 중... (Ctrl+C로 종료)
   Note ON  - channel: 1, note: 60, velocity: 100
   Note OFF - channel: 1, note: 60
   ```

## 참고

- 첫 실행 시 macOS가 "터미널이 MIDI를 사용하려 합니다" 같은 권한 요청을
  띄우면 허용해 주세요.
- 연결된 MIDI 장치가 없으면 "연결된 MIDI 입력 장치가 없습니다" 메시지가 뜹니다.
  이 경우 키보드 연결 상태를 오디오 MIDI 설정(Audio MIDI Setup.app)에서 확인하세요.
- 다음 단계: 여기서 받은 note 값을 AVAudioEngine + AVAudioUnitSampler에 넘겨서
  실제 소리를 내는 것으로 확장하면 됩니다.

## 프로젝트 구조

```
MidiKeyPrinter/
├── Package.swift
└── Sources/
    └── MidiKeyPrinter/
        └── main.swift
```
