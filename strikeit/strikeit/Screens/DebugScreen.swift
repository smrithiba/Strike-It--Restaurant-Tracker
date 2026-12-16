#if DEBUG
import StrikeItRules
import SwiftUI

/// A plain list for checking sync on real devices (tasks.md 1.12 and 1.13). No design.
struct DebugScreen: View {
    let model: DebugModel

    @Environment(\.dismiss) private var dismiss
    @State private var newBowlName = ""
    @State private var renaming: BowlRecord?
    @State private var newName = ""
    @State private var placeID = ""
    @State private var status = RestaurantStatus.wantToGo
    @State private var bowlID: UUID?

    var body: some View {
        NavigationStack {
            List {
                if let error = model.errorText {
                    Text(error).foregroundStyle(.red)
                }
                DebugCheckLinks(restaurants: model.restaurants)
                iCloudSection
                bowlSection
                addRestaurantSection
                restaurantSection
                eventSection
            }
            .navigationTitle("Debug")
            .toolbar { Button("Done") { dismiss() } }
            .refreshable { model.reload() }
            .alert("Rename bowl", isPresented: isRenaming, presenting: renaming) { bowl in
                TextField("Name", text: $newName)
                Button("Rename") { model.renameBowl(id: bowl.id, to: newName) }
                Button("Cancel", role: .cancel) {}
            }
        }
        .onAppear {
            model.reload()
            model.log.checkICloudNow()
        }
        // Downloads and cleanup runs change what is stored.
        .onChange(of: model.log.events.first?.id) { model.reload() }
        // So do lookups: a new place ID, "not found" days or a removal.
        .onChange(of: model.lookups?.answerCount) { model.reload() }
    }

    private var isRenaming: Binding<Bool> {
        Binding { renaming != nil } set: { if !$0 { renaming = nil } }
    }

    private var iCloudSection: some View {
        Section("iCloud and this phone") {
            if let check = model.log.iCloud {
                Text("iCloud at last check: \(check.status), \(time(check.time))")
            } else {
                Text("iCloud at last check: not checked")
            }
            ForEach(model.phoneOnlyValues, id: \.name) { value in
                LabeledContent(value.name, value: value.value)
            }
        }
    }

    private var bowlSection: some View {
        Section("Bowls (\(model.bowls.count))") {
            TextField("New bowl name", text: $newBowlName)
            Button("Add bowl") {
                model.addBowl(name: newBowlName)
                newBowlName = ""
            }
            ForEach(model.bowls) { bowl in
                VStack(alignment: .leading) {
                    Text(bowl.name).font(.headline)
                    Text("Key: \(bowl.startingKey ?? "none")\(color(of: bowl))")
                    Text("Created \(time(bowl.createdAt))")
                    Text("Renamed \(bowl.lastRenamedAt.map(time) ?? "never")")
                    HStack {
                        Button("Rename") {
                            newName = bowl.name
                            renaming = bowl
                        }
                        Button("Delete", role: .destructive) { model.deleteBowl(id: bowl.id) }
                    }
                    // Without this, a tap anywhere in the row presses both.
                    .buttonStyle(.borderless)
                }
                .font(.caption)
            }
        }
    }

    private var addRestaurantSection: some View {
        Section("Add a restaurant") {
            TextField("Place ID", text: $placeID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Picker("Status", selection: $status) {
                ForEach([RestaurantStatus.wantToGo, .wouldGoBack, .wouldntGoBack], id: \.self) {
                    Text($0.storedText).tag($0)
                }
            }
            Picker("Bowl", selection: $bowlID) {
                Text("Choose").tag(UUID?.none)
                ForEach(model.bowls) { Text($0.name).tag(UUID?.some($0.id)) }
            }
            Button("Add restaurant") {
                guard let bowlID else { return }
                model.addRestaurant(placeID: placeID, status: status, bowlID: bowlID)
                placeID = ""
            }
            .disabled(model.bowlName(bowlID) == nil)
        }
    }

    private var restaurantSection: some View {
        Section("Restaurants (\(model.restaurants.count))") {
            ForEach(model.restaurants) { restaurant in
                VStack(alignment: .leading) {
                    Text(restaurant.placeID).font(.headline)
                    Text("Status: \(restaurant.status.storedText)")
                    if let name = model.bowlName(restaurant.bowlID) {
                        Text("Bowl: \(name)")
                    } else {
                        Text("HIDDEN: its bowl isn't on this device").foregroundStyle(.red)
                    }
                    Text("Added \(time(restaurant.addedAt))")
                    Text("Edited \(time(restaurant.lastEditedAt))")
                    ForEach(model.lookupLines(for: restaurant), id: \.self) { Text($0) }
                }
                .font(.caption)
            }
        }
    }

    private var eventSection: some View {
        Section("Events, newest first") {
            ForEach(model.log.events) { event in
                VStack(alignment: .leading) {
                    Text(time(event.time)).foregroundStyle(.secondary)
                    Text(event.text)
                }
                .font(.caption)
            }
        }
    }

    private func color(of bowl: BowlRecord) -> String {
        guard let color = bowl.vesselColor, DebugModel.vesselColors.indices.contains(color) else { return "" }
        return ", \(DebugModel.vesselColors[color])"
    }

    private func time(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().hour().minute().second())
    }
}
#endif
