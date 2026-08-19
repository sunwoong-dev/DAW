import Foundation
import AVFoundation
import AudioToolbox

/// 시스템에 설치된 오디오 유닛(AU) 이펙트 플러그인 하나를 가리키는 정보.
/// macOS 내장 이펙트뿐 아니라 사용자가 설치한 서드파티 AU 플러그인(앰프 시뮬레이터 등)도 포함된다.
public struct AudioUnitPluginInfo: Identifiable, Equatable {
    public let name: String
    public let manufacturerName: String
    public let componentDescription: AudioComponentDescription

    public var id: String {
        "\(componentDescription.componentType)-\(componentDescription.componentSubType)-\(componentDescription.componentManufacturer)"
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }
}

/// 악기 하나에 딸린 이펙트 체인(페달보드).
///
/// 인스트루먼트별로 서로 다른 `EffectsChain` 인스턴스를 두므로(`Synth`가 관리), 예를 들어
/// 일렉기타에는 디스토션+리버브, 베이스에는 컴프레서만 거는 식으로 세팅이 따로 유지된다.
/// 다만 `AVAudioEngine` 그래프에는 항상 "현재 로드된 악기"의 체인 하나만 실제로 연결
/// (active)된다 — 공유 샘플러 하나를 여러 체인이 번갈아 쓰기 때문.
///
/// `isActive == false`인 동안에도 이펙트 유닛은 엔진에 attach된 채로 남아있다(세팅 보존).
/// 그래프에서 빠질 뿐 파괴되지 않으므로, 다시 activate하면 이전 설정 그대로 소리가 이어진다.
///
/// - Note: 서드파티 AU는 로드가 비동기다(`AVAudioUnit.instantiate`). 완료 콜백은
///   메인 스레드로 넘겨서 엔진/그래프를 건드린다(AVAudioEngine은 스레드 안전하지 않음).
public final class EffectsChain {
    private let engine: AVAudioEngine
    private let source: AVAudioNode
    private let destination: AVAudioNode
    public private(set) var units: [AVAudioUnit] = []
    public private(set) var isActive = false

    public init(engine: AVAudioEngine, source: AVAudioNode, destination: AVAudioNode) {
        self.engine = engine
        self.source = source
        self.destination = destination
    }

    /// 시스템에 등록된 AU 이펙트 플러그인 목록. type/subtype/manufacturer에 0을 주면
    /// "아무거나"라는 뜻이라(AudioComponent 와일드카드 규칙), 설치된 이펙트 AU를 전부 훑는다.
    /// 악기(instrument)나 MIDI 이펙트가 아니라 오디오 이펙트만 걸러서 보여준다.
    public static func availablePlugins() -> [AudioUnitPluginInfo] {
        var description = AudioComponentDescription()
        description.componentType = kAudioUnitType_Effect
        description.componentSubType = 0
        description.componentManufacturer = 0
        description.componentFlags = 0
        description.componentFlagsMask = 0
        return AVAudioUnitComponentManager.shared().components(matching: description).map {
            AudioUnitPluginInfo(
                name: $0.name,
                manufacturerName: $0.manufacturerName,
                componentDescription: $0.audioComponentDescription
            )
        }
    }

    /// 체인 끝에 플러그인 하나를 추가한다. 로드가 끝나면(성공/실패) completion을 메인 스레드에서 부른다.
    /// 이 체인이 지금 비활성이면(다른 악기가 재생 중) 그래프는 안 건드리고 목록에만 추가해둔다.
    public func addEffect(_ plugin: AudioUnitPluginInfo, completion: @escaping (Result<AVAudioUnit, Error>) -> Void) {
        AVAudioUnit.instantiate(with: plugin.componentDescription, options: []) { [weak self] avAudioUnit, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    completion(.failure(error))
                    return
                }
                guard let avAudioUnit else { return }
                self.engine.attach(avAudioUnit)
                self.units.append(avAudioUnit)
                if self.isActive { self.reconnect() }
                completion(.success(avAudioUnit))
            }
        }
    }

    /// 체인에서 플러그인 하나를 뺀다. 인덱스는 `units` 순서 기준.
    public func removeEffect(at index: Int) {
        guard units.indices.contains(index) else { return }
        let unit = units.remove(at: index)
        engine.disconnectNodeInput(unit)
        engine.detach(unit)
        if isActive { reconnect() }
    }

    /// 체인 순서를 바꾼다(페달보드 순서 = 소리 순서).
    public func moveEffect(from oldIndex: Int, to newIndex: Int) {
        guard units.indices.contains(oldIndex) else { return }
        let unit = units.remove(at: oldIndex)
        let insertIndex = min(max(newIndex, 0), units.count)
        units.insert(unit, at: insertIndex)
        if isActive { reconnect() }
    }

    /// 이 체인을 엔진 그래프에 연결한다(source → units → destination). 다른 악기의 체인이
    /// 먼저 활성 상태였다면 `Synth`가 그 체인의 `deactivate()`를 먼저 불러야 한다 —
    /// 안 그러면 공유 샘플러의 출력 연결이 이 체인으로 덮어써진다.
    public func activate() {
        isActive = true
        reconnect()
    }

    /// 이 체인 자체가 더 이상 안 쓰일 때(트랙 삭제 등) 유닛을 전부 엔진에서 뗀다.
    /// `deactivate()`와 달리 되돌릴 수 없다 — 세팅을 보존할 필요가 없을 때만 쓴다.
    public func detachAll() {
        if isActive { deactivate() }
        for unit in units {
            engine.detach(unit)
        }
        units.removeAll()
    }

    /// 그래프에서 이 체인을 뗀다. 유닛은 attach 상태로 남아 세팅을 유지한다(소리만 안 남).
    public func deactivate() {
        guard isActive else { return }
        let wasRunning = engine.isRunning
        if wasRunning { engine.pause() }
        engine.disconnectNodeOutput(source)
        for unit in units {
            engine.disconnectNodeOutput(unit)
        }
        isActive = false
        if wasRunning { try? engine.start() }
    }

    /// source → units[0] → units[1] → ... → destination 순서로 그래프를 다시 연결한다.
    /// `isActive`일 때만 불러야 한다.
    private func reconnect() {
        let wasRunning = engine.isRunning
        if wasRunning { engine.pause() }

        engine.disconnectNodeOutput(source)
        for unit in units {
            engine.disconnectNodeOutput(unit)
        }

        var previous: AVAudioNode = source
        for unit in units {
            engine.connect(previous, to: unit, format: nil)
            previous = unit
        }
        engine.connect(previous, to: destination, format: nil)

        if wasRunning {
            try? engine.start()
        }
    }
}
