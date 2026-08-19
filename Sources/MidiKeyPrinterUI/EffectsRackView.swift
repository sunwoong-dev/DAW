import SwiftUI
import MIDICore
import DAWEngine

/// 선택된 트랙의 이펙트 체인(페달보드)을 관리하는 화면.
/// 왼쪽: 시스템에 설치된 AU 이펙트 플러그인 목록(추가). 오른쪽: 그 트랙에 걸린 체인
/// (순서/삭제/네이티브 설정 화면 열기). 트랙 목록·믹서에서 선택 트랙을 바꾸면 자동으로 갱신된다.
struct EffectsRackView: View {
    @EnvironmentObject private var appState: AppState
    @State private var availablePlugins: [AudioUnitPluginInfo] = []
    @State private var selectedForSettings: EffectUnitDisplay?

    var body: some View {
        HSplitView {
            pluginList
            currentChain
        }
        .onAppear { availablePlugins = appState.availablePlugins() }
        .sheet(item: $selectedForSettings) { effect in
            VStack(spacing: 8) {
                Text(effect.name)
                    .font(.headline)
                    .padding(.top)
                AudioUnitPluginView(audioUnit: effect.audioUnit)
                Button("닫기") { selectedForSettings = nil }
                    .padding(.bottom)
            }
            .frame(width: 520, height: 400)
        }
    }

    private var pluginList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("설치된 AU 이펙트")
                .font(.headline)
                .padding([.top, .horizontal])

            if availablePlugins.isEmpty {
                Text("설치된 이펙트 플러그인이 없습니다.")
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                List(availablePlugins) { plugin in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(plugin.name)
                            Text(plugin.manufacturerName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("추가") { appState.addEffect(plugin) }
                    }
                }
            }
        }
        .frame(minWidth: 260)
    }

    private var selectedTrackName: String {
        appState.project.tracks.first { $0.id == appState.selectedTrackID }?.name ?? "트랙 선택 안 됨"
    }

    private var currentChain: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(selectedTrackName) 체인")
                .font(.headline)
                .padding([.top, .horizontal])

            if appState.effectUnits.isEmpty {
                Text("이펙트가 없습니다. 원음 그대로 재생됩니다.")
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                List {
                    ForEach(Array(appState.effectUnits.enumerated()), id: \.element.id) { index, unit in
                        HStack {
                            Text("\(index + 1). \(unit.name)")
                            Spacer()
                            Button("설정") { selectedForSettings = unit }
                            Button(role: .destructive) {
                                appState.removeEffect(at: index)
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                    .onMove { offsets, newOffset in
                        guard let from = offsets.first else { return }
                        appState.moveEffect(from: from, to: newOffset)
                    }
                }
            }
        }
        .frame(minWidth: 280)
    }
}
