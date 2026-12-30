import SwiftUI

/// Brush the rock away with a finger to see which letters are left.
struct DigView: View {
    private static let brushWidth: CGFloat = 54

    let id: Stratum.ID

    @Environment(GroundStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var field = BrushField(columns: 16, rows: 20)
    @State private var strokes: [[CGPoint]] = []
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
            // Capped so the memory itself keeps most of the screen.
            Group {
                caption(stratum)
                actions
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        // Keeps the slab close to the size of the words on an iPad.
        .frame(maxWidth: 640, maxHeight: 820)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            .font(.system(.largeTitle, design: .serif))
            .lineSpacing(10)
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
                for (i, stroke) in strokes.enumerated() {
                    layer.fill(chips(along: stroke, seed: stratum.seed &+ UInt64(i)), with: .color(.black))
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

    /// Small bites out of the rock on either side of a stroke, so its edge looks broken, not cut.
    private func chips(along stroke: [CGPoint], seed: UInt64) -> Path {
        var random = SeededRandom(seed: seed)
        return stroke.reduce(into: Path()) { path, point in
            for _ in 0..<3 {
                let angle = Double.random(in: 0...(2 * .pi), using: &random)
                let distance = Self.brushWidth / 2 * Double.random(in: 0.85...1.1, using: &random)
                let radius = Double.random(in: 1.5...6, using: &random)
                path.addEllipse(in: CGRect(
                    x: point.x + cos(angle) * distance - radius,
                    y: point.y + sin(angle) * distance - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
            }
        }
    }

    private func brush(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let points: [CGPoint]
                if let stroke = strokes.last, stroke.first == value.startLocation, let last = stroke.last {
                    points = BrushField.path(from: last, to: value.location, spacing: 8)
                    strokes[strokes.count - 1] += points
                } else {
                    points = [value.startLocation]
                    strokes.append(points)
                }
                for point in points {
                    field.brush(
                        x: point.x / size.width,
                        y: point.y / size.height,
                        radiusX: Self.brushWidth / 2 / size.width,
                        radiusY: Self.brushWidth / 2 / size.height
                    )
                }
            }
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
        .fixedSize(horizontal: false, vertical: true)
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
