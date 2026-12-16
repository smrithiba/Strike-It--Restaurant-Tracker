#if DEBUG
import StrikeItRules
import SwiftUI

/// Makes chosen saved restaurants answer "not found" (tasks.md 2.6, for check 2.8). No design.
struct DebugNotFoundScreen: View {
    let restaurants: [RestaurantRecord]

    @State private var model = DebugNotFoundModel()

    var body: some View {
        List {
            Section {
                Text("""
                    A switched-on place answers "not found" on this phone without asking Apple, until \
                    switched off. Close and reopen the app to look places up again. After switching \
                    one off, reopen the app too.
                    """)
                Button("Turn all off") { model.turnAllOff() }
                    .disabled(model.placeIDs.isEmpty)
            }
            Section("Place IDs") {
                ForEach(model.rows(for: restaurants), id: \.placeID) { row in
                    Toggle(isOn: Binding {
                        model.placeIDs.contains(row.placeID)
                    } set: {
                        model.set($0, for: row.placeID)
                    }) {
                        VStack(alignment: .leading) {
                            Text(row.placeID)
                            if let days = row.notFoundDays {
                                Text("\"Not found\" days: \(days.isEmpty ? "none" : days.joined(separator: ", "))")
                            } else {
                                Text("No saved restaurant has this ID")
                            }
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .navigationTitle("\"Not found\" switch")
    }
}
#endif
