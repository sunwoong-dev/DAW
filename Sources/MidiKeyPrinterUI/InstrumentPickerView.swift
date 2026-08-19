import SwiftUI
import MIDICore

/// GM 악기 카탈로그를 그룹별로 늘어놓은 선택 화면.
/// "Drum Kit"도 이 목록 안에 있어서, 드럼 킷 버튼을 누르면 드럼 모드로도 들어간다.
struct InstrumentPickerView: View {
    let currentInstrument: GMInstrument
    let onSelect: (GMInstrument) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(GMInstrument.catalog, id: \.name) { group in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(group.name)
                            .font(.headline)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 6)], spacing: 6) {
                            ForEach(group.instruments, id: \.name) { instrument in
                                Button(instrument.name) {
                                    onSelect(instrument)
                                }
                                .buttonStyle(.bordered)
                                .tint(instrument == currentInstrument ? .accentColor : nil)
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }
}
