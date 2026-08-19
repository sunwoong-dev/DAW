import SwiftUI

/// DAW GUI의 진입점. `ContentView` 하나짜리 창을 띄운다.
@main
struct MidiKeyPrinterUIApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup("MidiKeyPrinter") {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 720, minHeight: 560)
        }
    }
}
