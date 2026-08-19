import SwiftUI
import AppKit
import AVFoundation

/// AU 플러그인이 제공하는 네이티브 설정 화면(있으면)을 SwiftUI 안에 끼워 넣는다.
///
/// `requestViewController`는 비동기다(플러그인 쪽에서 뷰를 준비하는 데 시간이 걸릴 수 있음).
/// 플러그인에 따라 자체 화면이 아예 없을 수도 있다(nil) — 그때는 안내 문구만 보여준다.
struct AudioUnitPluginView: NSViewControllerRepresentable {
    let audioUnit: AVAudioUnit

    func makeNSViewController(context: Context) -> NSViewController {
        let placeholder = NSViewController()
        placeholder.view = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 320))

        audioUnit.auAudioUnit.requestViewController { viewController in
            DispatchQueue.main.async {
                guard let viewController else {
                    let label = NSTextField(labelWithString: "이 플러그인은 자체 화면을 제공하지 않습니다.")
                    label.frame = placeholder.view.bounds
                    label.alignment = .center
                    label.autoresizingMask = [.width, .height]
                    placeholder.view.addSubview(label)
                    return
                }
                placeholder.addChild(viewController)
                viewController.view.frame = placeholder.view.bounds
                viewController.view.autoresizingMask = [.width, .height]
                placeholder.view.addSubview(viewController.view)
            }
        }
        return placeholder
    }

    func updateNSViewController(_ nsViewController: NSViewController, context: Context) {}
}
