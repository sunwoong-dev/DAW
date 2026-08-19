import SwiftUI
import MIDICore

/// 마우스로 눌러 타악기 소리를 낼 수 있는 패드 그리드. `DrumMap.standard` 배치를 그대로 보여준다.
/// 실제 건반으로도 같은 배치가 울린다(드럼 모드일 때).
struct DrumPadView: View {
    let onTrigger: (DrumVoice) -> Void

    private let entries = DrumMap.standard.entries

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 8)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(entries, id: \.note) { entry in
                Button {
                    onTrigger(entry.voice)
                } label: {
                    Text(entry.voice.displayName)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }
}
