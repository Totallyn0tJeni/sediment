import SwiftUI

/// The cliff face: every memory, newest at the top.
struct GroundView: View {
    @Environment(GroundStore.self) private var store
    @State private var isBurying = false
    @State private var digging: Stratum?

    var body: some View {
        Group {
            if store.isUnreadable {
                unreadable
            } else {
                cliff
            }
        }
        .background(Palette.bedrock.ignoresSafeArea())
        .sheet(isPresented: $isBurying) { BuryView() }
        .fullScreenCover(item: $digging) { DigView(id: $0.id) }
        .onOpenURL { url in
            // Tapped in the widget. Never interrupts something already under way.
            guard !isBurying, digging == nil, let id = Fragment.stratumID(from: url) else { return }
            digging = store.ground[id]
        }
        .alert("Couldn’t save", isPresented: Binding(
            get: { store.saveError != nil && !isBurying && digging == nil },
            set: { if !$0 { store.saveError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.saveError ?? "")
        }
    }

    private var cliff: some View {
        let ground = store.ground
        let layers = Array(zip(ground.strata, ground.overburdens).enumerated())

        return ScrollView {
            LazyVStack(spacing: 0) {
                sky
                ForEach(layers, id: \.element.0.id) { index, layer in
                    Button { digging = layer.0 } label: {
                        StratumRow(stratum: layer.0, overburden: layer.1)
                    }
                    .buttonStyle(.plain)
                    .zIndex(Double(index + 1))
                }
                Text("Bedrock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 160)
                    .background {
                        RockFace(color: Palette.bedrock, seed: 4_540)
                            .overlay {
                                LinearGradient(colors: [.clear, Palette.bedrock], startPoint: .center, endPoint: .bottom)
                                    .padding(.bottom, -RockFace.relief)
                            }
                    }
                    .zIndex(Double(layers.count + 1))
            }
            .animation(.spring(duration: 0.7), value: ground.strata.map(\.id))
        }
        .background(alignment: .top) {
            Palette.skyTop.frame(height: 400).ignoresSafeArea()
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            // Keeps scrolled text from running into the clock. Matches the sky, so it can't be seen at rest.
            Color.clear.frame(height: 0).background(Palette.skyTop.opacity(0.9))
        }
        .safeAreaInset(edge: .bottom) {
            Button { isBurying = true } label: {
                Text("Bury a memory")
                    .font(.headline)
                    .foregroundStyle(Palette.bedrock)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: 480)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            // Any larger and the button would hide the ground it stands on.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .background(.ultraThinMaterial)
        }
    }

    private var sky: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sediment")
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text("What you bury wears away, a letter at a time. The more you lay on top, the longer it lasts.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            #if DEBUG
            Button("Let 30 days pass") { store.skip(days: 30) }
                .font(.footnote)
                .buttonStyle(.bordered)
                .padding(.top, 8)
            #endif
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.top, 32)
        .padding(.bottom, 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // Reaches behind the dips in the first layer.
            LinearGradient(
                colors: [Palette.skyTop, Palette.skyBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .padding(.bottom, -2 * RockFace.relief)
        }
    }

    private var unreadable: some View {
        ContentUnavailableView {
            Label("Your ground can’t be read", systemImage: "exclamationmark.triangle")
        } description: {
            Text("The saved file didn’t open. Starting new ground keeps the old file on this device.")
        } actions: {
            Button("Try again") { store.load() }
            Button("Start new ground") { store.startOver() }
        }
    }
}
