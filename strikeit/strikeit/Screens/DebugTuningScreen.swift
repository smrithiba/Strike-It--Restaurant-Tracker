#if DEBUG
import SwiftUI
import UIKit

/// Measures the lookup queue's numbers on a real phone (tasks.md 2.6 and 2.7). No design.
struct DebugTuningScreen: View {
    @State private var model = DebugTuningModel.onThisPhone()
    @State private var size = 200
    @State private var atOnce = 3
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        List {
            if let message = model.message {
                Text(message).foregroundStyle(.red)
            }
            Section("Test IDs (\(model.placeIDs.count))") {
                Button("Collect test IDs") {
                    Task { await model.collectIDs() }
                }
                .disabled(model.isBusy || model.hasEveryID)
                Text("Collecting asks Apple Maps too, so wait a while before the first run.")
                    .font(.caption)
            }
            Section("Run") {
                Picker("Places", selection: $size) {
                    ForEach(DebugTuningModel.sizes, id: \.self) { Text("\($0)").tag($0) }
                }
                Picker("At once", selection: $atOnce) {
                    ForEach(DebugTuningModel.levels, id: \.self) { Text("\($0)").tag($0) }
                }
                Button("Start run") {
                    Task { await model.run(size: size, atOnce: atOnce) }
                }
                .disabled(!model.canRun(size: size))
                Button("Look up again slowly (\(model.recheckIDs.count))") {
                    Task { await model.recheck() }
                }
                .disabled(!model.canRecheck)
                Text("Asks again for the last run's \"not found\" IDs, one a second.")
                    .font(.caption)
                if let activity = model.activity {
                    Text(activity)
                }
            }
            Section("Results") {
                Button("Copy all as text") { UIPasteboard.general.string = model.resultsText }
                    .disabled(model.results.isEmpty)
                Button("Copy failed IDs") { UIPasteboard.general.string = model.failedIDsText }
                    .disabled(model.failedIDsText.isEmpty)
                ForEach(model.results.indices.reversed(), id: \.self) { index in
                    Text(model.text(at: index)).font(.caption)
                }
            }
        }
        .navigationTitle("Lookup tuning")
        // Leaving or locking the phone would spoil a run.
        .navigationBarBackButtonHidden(model.isBusy)
        .interactiveDismissDisabled(model.isBusy)
        .onChange(of: model.isBusy) { _, busy in UIApplication.shared.isIdleTimerDisabled = busy }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { model.leftForeground() }
        }
    }
}
#endif
