import SwiftUI

/// Brush the rock away with a finger to see which letters are left.
struct DigView: View {
    private static let brushWidth: CGFloat = 54

    let id: Stratum.ID

    @Environment(GroundStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var field = BrushField(columns: 16, rows: 20)
    @State private var strokes: [[CGPoint]] = []
    @State private var isStroking = false
    @State private var isCleared = false
    @State private var wasRestored = false
    @State private var isRestoring = false
    @State private var isConfirmingRemoval = false

    private var isOpen: Bool { isCleared || field.progress > 0.45 }

    var body: some View {
        NavigationStack {
            Group {
                if let stratum = store.ground[id] {
                    dig(stratum)
                } else {
                    Color.clear
                }
            }
            .background(Palette.bedrock.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Remove layer", systemImage: "trash") { isConfirmingRemoval = true }
                }
            }
            .confirmationDialog(
                "Remove this layer?",
                isPresented: $isConfirmingRemoval,
                titleVisibility: .visible
            ) {
                Button("Remove layer", role: .destructive) {
                    if store.remove(id) { dismiss() }
                }
            } message: {
                Text("It can’t be brought back, and the layers below lose its shelter.")
            }
        }
        .sheet(isPresented: $isRestoring) {
            if let stratum = store.ground[id] {
                RestoreView(stratum: stratum) {
                    wasRestored = true
                    isCleared = true
                }
            }
        }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.5), trigger: field.progress)
        .sensoryFeedback(.success, trigger: wasRestored)
        .onDisappear {
            // Seeing any of it without restoring it costs a few letters.
            if !wasRestored && (isCleared || !strokes.isEmpty) { store.expose(id) }
        }
    }

    private func dig(_ stratum: Stratum) -> some View {
        VStack(spacing: 20) {
            slab(stratum)
            caption(stratum)
            actions
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .navigationTitle(stratum.wasFound ? "Already here" : stratum.buriedAt.formatted(date: .abbreviated, time: .omitted))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func slab(_ stratum: Stratum) -> some View {
        GeometryReader { proxy in
            ZStack {
                Palette.bed
                ViewThatFits(in: .vertical) {
                    fossil(stratum)
                    ScrollView { fossil(stratum) }
                }
                .accessibilityHidden(!isOpen)
                if !isCleared {
                    rock(stratum)
                        .contentShape(Rectangle())
                        .gesture(brush(in: proxy.size))
                        .accessibilityElement()
                        .accessibilityLabel("Rock covering the memory")
                        .accessibilityHidden(isOpen)
                        .transition(.opacity)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func fossil(_ stratum: Stratum) -> some View {
        FossilText(glyphs: stratum.glyphs)
            .font(.system(.title, design: .serif))
            .lineSpacing(8)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rock(_ stratum: Stratum) -> some View {
        Canvas { context, size in
            // The layer keeps the eraser from cutting through to anything behind the rock.
            context.drawLayer { layer in
                layer.fill(Path(CGRect(origin: .zero, size: size)), with: .color(stratum.mineral.color))
                layer.drawGrit(seed: stratum.seed, in: size, density: 0.008)
                layer.blendMode = .destinationOut
                for stroke in strokes {
                    var path = Path()
                    path.addLines(stroke.count == 1 ? [stroke[0], stroke[0]] : stroke)
                    layer.stroke(
                        path,
                        with: .color(.black),
                        style: StrokeStyle(lineWidth: Self.brushWidth, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
    }

    private func brush(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if isStroking {
                    strokes[strokes.count - 1].append(value.location)
                } else {
                    strokes.append([value.location])
                    isStroking = true
                }
                field.brush(
                    x: value.location.x / size.width,
                    y: value.location.y / size.height,
                    radiusX: Self.brushWidth / 2 / size.width,
                    radiusY: Self.brushWidth / 2 / size.height
                )
            }
            .onEnded { _ in isStroking = false }
    }

    @ViewBuilder
    private func caption(_ stratum: Stratum) -> some View {
        Group {
            if isOpen {
                let share = stratum.originalRemaining.formatted(.percent.precision(.fractionLength(0)))
                if stratum.castings == 0 {
                    Text("\(share) of the letters are left.")
                } else {
                    Text("\(share) of the first letters are left. Slanted blue letters are your plaster. Restored \(stratum.castings) \(stratum.castings == 1 ? "time" : "times").")
                }
            } else {
                Text("Brush the rock away with your finger. Letting in air costs a few letters, unless you restore the memory.")
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var actions: some View {
        if wasRestored {
            EmptyView()
        } else if isOpen {
            Button { isRestoring = true } label: {
                Text("Restore from memory")
                    .font(.headline)
                    .foregroundStyle(Palette.bedrock)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.borderedProminent)
        } else {
            Button {
                withAnimation(.easeOut(duration: 0.8)) {
                    isCleared = true
                    field.clearAll()
                }
            } label: {
                Text("Clear all the rock").frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.bordered)
        }
    }
}
