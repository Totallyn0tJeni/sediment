import SwiftUI

/// Where a memory is written, once.
struct BuryView: View {
    @Environment(GroundStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var mineral = Mineral.clay
    @State private var weight = Weight.medium
    @State private var didBury = false
    @FocusState private var isWriting: Bool

    private var count: Int { Stratum.normalized(text).count }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What happened?", text: $text, axis: .vertical)
                        .font(.system(.title3, design: .serif))
                        .lineLimit(4...8)
                        .focused($isWriting)
                        .onChange(of: text) { _, new in
                            if new.count > Stratum.characterLimit {
                                text = String(new.prefix(Stratum.characterLimit))
                            }
                        }
                } footer: {
                    HStack(alignment: .top) {
                        Text("Letters will be lost for good. No copy is kept.")
                        Spacer()
                        Text("\(Stratum.characterLimit - text.count)")
                            .monospacedDigit()
                            .accessibilityLabel("\(Stratum.characterLimit - text.count) characters left")
                    }
                }

                Section("Made of") {
                    Picker("Made of", selection: $mineral) {
                        ForEach(Mineral.allCases) { mineral in
                            Label {
                                Text("\(mineral.name): \(mineral.feeling.lowercased())")
                            } icon: {
                                Image(systemName: "circle.fill").foregroundStyle(mineral.color)
                            }
                            .tag(mineral)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Picker("Weight", selection: $weight) {
                        ForEach(Weight.allCases) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Weight")
                } footer: {
                    Text("Heavier layers shelter more of what lies beneath them.")
                }
            }
            .navigationTitle("Bury a memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bury") {
                        if store.bury(text, as: mineral, weight: weight) {
                            didBury = true
                            dismiss()
                        }
                    }
                    .disabled(count == 0)
                }
            }
            .alert("Couldn’t save", isPresented: Binding(
                get: { store.saveError != nil },
                set: { if !$0 { store.saveError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your words are still here. \(store.saveError ?? "")")
            }
        }
        .interactiveDismissDisabled(count > 0)
        .sensoryFeedback(.impact(weight: .heavy), trigger: didBury)
        .onAppear { isWriting = true }
    }
}
