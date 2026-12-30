import SwiftUI

/// Rewrite a memory while watching which of its letters still fit.
struct RestoreView: View {
    let stratum: Stratum
    let onRestore: () -> Void

    @Environment(GroundStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isWriting: Bool

    var body: some View {
        let cast = stratum.casting(of: text)

        NavigationStack {
            Form {
                Section("What’s left") {
                    FossilText(glyphs: stratum.glyphs)
                        .font(.system(.title3, design: .serif))
                }

                Section("As you remember it") {
                    TextField("It went like this…", text: $text, axis: .vertical)
                        .font(.system(.title3, design: .serif))
                        .lineLimit(1...8)
                        .focused($isWriting)
                        .onChange(of: text) { _, new in
                            if new.count > Stratum.characterLimit {
                                text = String(new.prefix(Stratum.characterLimit))
                            }
                        }
                }

                if let cast {
                    Section {
                        FossilText(glyphs: cast)
                            .font(.system(.title3, design: .serif))
                    } header: {
                        Text("How it will set")
                    } footer: {
                        Text(verdict(for: cast))
                    }
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Restore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Set in plaster") {
                        if store.restore(stratum.id, as: text) {
                            onRestore()
                            dismiss()
                        }
                    }
                    .disabled(cast == nil)
                }
            }
            .alert("Couldn’t save", isPresented: Binding(
                get: { store.saveError != nil },
                set: { if !$0 { store.saveError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.saveError ?? "")
            }
        }
        .onAppear { isWriting = true }
    }

    private func verdict(for cast: [Glyph]) -> String {
        let before = stratum.glyphs.filter { $0.survives && $0.material == .bone }.count
        let after = cast.filter { $0.survives && $0.material == .bone }.count
        let lost = before - after
        if before == 0 { return "None of the first letters are left to check against." }
        if lost == 0 { return "Every surviving letter fits. That doesn’t prove you’re right." }
        return "\(lost) surviving \(lost == 1 ? "letter doesn’t" : "letters don’t") fit and will be lost."
    }
}
