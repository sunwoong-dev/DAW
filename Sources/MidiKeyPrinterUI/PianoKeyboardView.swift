import SwiftUI

/// 눌린 건반을 실시간으로 보여주는 시각적 피아노 건반.
/// 88건반 전부는 너무 넓어지니 5옥타브(C2~C7)만 그리고 가로로 스크롤한다.
struct PianoKeyboardView: View {
    let pressedNotes: Set<UInt8>

    private let lowestNote: UInt8 = 36  // C2
    private let highestNote: UInt8 = 96 // C7

    private let whiteKeyWidth: CGFloat = 26
    private let whiteKeyHeight: CGFloat = 120
    private let blackKeyWidth: CGFloat = 16
    private let blackKeyHeight: CGFloat = 74
    private let keySpacing: CGFloat = 1

    // C, D, E, F, G, A, B의 옥타브 내 위치(반음 기준).
    private let whitePitchClasses: Set<Int> = [0, 2, 4, 5, 7, 9, 11]

    private var whiteNotes: [UInt8] {
        (lowestNote...highestNote).filter { whitePitchClasses.contains(Int($0) % 12) }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            ZStack(alignment: .topLeading) {
                HStack(spacing: keySpacing) {
                    ForEach(whiteNotes, id: \.self) { note in
                        keyView(note: note, isBlack: false)
                    }
                }
                ForEach(whiteNotes.indices, id: \.self) { index in
                    let whiteNote = whiteNotes[index]
                    let blackNote = whiteNote + 1
                    if whitePitchClasses.contains(Int(blackNote) % 12) == false, blackNote <= highestNote {
                        keyView(note: blackNote, isBlack: true)
                            .offset(x: CGFloat(index) * (whiteKeyWidth + keySpacing) + whiteKeyWidth - blackKeyWidth / 2)
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private func keyView(note: UInt8, isBlack: Bool) -> some View {
        let isPressed = pressedNotes.contains(note)
        RoundedRectangle(cornerRadius: 3)
            .fill(isPressed ? Color.accentColor : (isBlack ? Color.black : Color.white))
            .frame(
                width: isBlack ? blackKeyWidth : whiteKeyWidth,
                height: isBlack ? blackKeyHeight : whiteKeyHeight
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3).stroke(Color.gray.opacity(0.6), lineWidth: 1)
            )
    }
}
