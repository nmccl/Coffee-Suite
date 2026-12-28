import SwiftUI

enum Page: String, CaseIterable, Identifiable {
    case today, menu, brew, journal, beans, settings

    var id: String { rawValue }

    var title: String { rawValue.capitalized }

    var symbol: String {
        switch self {
        case .today: "sun.horizon"
        case .menu: "menucard"
        case .brew: "drop"
        case .journal: "book.closed"
        case .beans: "bag"
        case .settings: "gearshape"
        }
    }
}

/// Hosts the top-level pages and the dial used to switch between them.
///
/// Drag from the left edge and a half-circle dial rolls out. Without lifting,
/// slide up or down to turn it; pages pass a fixed notch at 3 o'clock like radio
/// stations. Lift to commit: the dial spins to the nearest page (with momentum
/// from a flick), rolls back into the edge and the new page comes into focus.
/// Tapping the handle on the edge opens the dial without a drag.
struct DialNavigator<Content: View>: View {
    @Binding var selection: Page
    @ViewBuilder var content: Content

    private enum Phase { case closed, dragging, open, settling }

    @State private var phase: Phase = .closed
    /// 0 = hidden in the edge, 1 = fully rolled out.
    @State private var reveal: CGFloat = 0
    /// Degrees. Page `i` sits at the notch when `rotation == i * step`.
    @State private var rotation: Double = 0
    @State private var dragStartRotation: Double = 0
    @State private var reachedFullReveal = false
    /// The page currently at the notch. Drives the selection haptic.
    @State private var notchIndex = 0
    @State private var commits = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    private let pages = Page.allCases
    private let step: Double = 30
    private let degreesPerPoint: Double = 0.5
    private let revealDistance: CGFloat = 110
    private let edgeWidth: CGFloat = 24

    var body: some View {
        ZStack {
            // Seen around the page as it shrinks back.
            (colorScheme == .dark ? Color.black : Color(white: 0.86))
                .ignoresSafeArea()

            content
                .scaleEffect(1 - 0.04 * reveal)
                .blur(radius: 8 * reveal)
                .overlay {
                    Color.black
                        .opacity((colorScheme == .dark ? 0.45 : 0.12) * reveal)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
                .allowsHitTesting(phase == .closed)
                .accessibilityHidden(phase != .closed)

            GeometryReader { proxy in
                dialLayer(size: proxy.size)
            }
            // Center the dial on the physical screen, not the safe area.
            .ignoresSafeArea()
        }
        .sensoryFeedback(.selection, trigger: notchIndex)
        .sensoryFeedback(.impact(weight: .medium), trigger: commits)
    }

    // MARK: Layers

    private func dialLayer(size: CGSize) -> some View {
        let radius = min(size.width * 0.6, size.height * 0.4)

        return ZStack(alignment: .topLeading) {
            if phase == .open {
                // Tap outside the dial to put it away without changing pages.
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture { close() }
            }

            if phase != .closed || reveal > 0 {
                DialFace(
                    pages: pages,
                    rotation: rotation,
                    step: step,
                    radius: radius,
                    notchIndex: notchIndex,
                    onSelect: select
                )
                .frame(width: radius * 2, height: radius * 2)
                .contentShape(Circle())
                .gesture(dialDrag)
                .rotationEffect(.degrees(reduceMotion ? 0 : -80 * Double(1 - reveal)))
                .offset(x: reduceMotion ? 0 : -(radius + 12) * (1 - reveal))
                .opacity(reduceMotion ? reveal : 1)
                .position(x: 0, y: size.height / 2)
                .accessibilityHidden(true)
            }

            edgeHandle(size: size)
        }
        .frame(width: size.width, height: size.height)
    }

    private func edgeHandle(size: CGSize) -> some View {
        ZStack {
            Color.clear
                .frame(width: edgeWidth, height: size.height)
                .contentShape(.rect)

            Capsule()
                .fill(Color.primary.opacity(0.3))
                .frame(width: 3, height: 40)
                .offset(x: -edgeWidth / 2 + 5)
                .opacity(1 - reveal)
        }
        .onTapGesture(coordinateSpace: .local) { location in
            // Only the handle itself opens the dial on tap, not the whole edge.
            if abs(location.y - size.height / 2) < 50 { openFromTap() }
        }
        .gesture(edgeDrag)
        .accessibilityElement()
        .accessibilityLabel("Page")
        .accessibilityValue(selection.title)
        .accessibilityHint("Swipe up or down to change pages")
        .accessibilityAdjustableAction { direction in
            let current = index(of: selection)
            switch direction {
            case .increment: selection = pages[min(current + 1, pages.count - 1)]
            case .decrement: selection = pages[max(current - 1, 0)]
            @unknown default: break
            }
        }
        .accessibilityActions {
            ForEach(pages) { page in
                Button(page.title) { selection = page }
            }
        }
    }

    // MARK: Gestures

    /// One continuous gesture from the edge: pull right to reveal, slide vertically to turn.
    private var edgeDrag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if phase == .closed {
                    rotation = Double(index(of: selection)) * step
                    dragStartRotation = rotation
                    notchIndex = index(of: selection)
                    reachedFullReveal = false
                    phase = .dragging
                } else if phase == .open {
                    beginTurning()
                }
                guard phase == .dragging else { return }

                if !reachedFullReveal {
                    reveal = min(max(value.translation.width / revealDistance, 0), 1)
                    if reveal >= 1 { reachedFullReveal = true }
                }
                turn(by: value.translation.height)
            }
            .onEnded(finishDrag)
    }

    /// Turning the dial directly once it's open.
    private var dialDrag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if phase == .open { beginTurning() }
                guard phase == .dragging else { return }
                turn(by: value.translation.height)
            }
            .onEnded(finishDrag)
    }

    private func beginTurning() {
        dragStartRotation = rotation
        reachedFullReveal = true
        phase = .dragging
    }

    private func turn(by verticalTranslation: CGFloat) {
        let raw = dragStartRotation + Double(verticalTranslation) * degreesPerPoint
        let upper = Double(pages.count - 1) * step

        // Rubber-band past the first and last page.
        if raw < 0 {
            rotation = raw * 0.3
        } else if raw > upper {
            rotation = upper + (raw - upper) * 0.3
        } else {
            rotation = raw
        }

        let nearest = clampedIndex(rotation / step)
        if nearest != notchIndex { notchIndex = nearest }
    }

    private func finishDrag(_ value: DragGesture.Value) {
        guard phase == .dragging else { return }

        // A short peek that never really opened: put it away.
        if !reachedFullReveal && reveal < 0.4 && abs(value.translation.height) < 24 {
            close()
            return
        }

        // Carry a flick's momentum forward, then snap to the nearest page.
        let momentum = Double(value.predictedEndTranslation.height - value.translation.height) * degreesPerPoint
        settle(on: clampedIndex((rotation + momentum) / step))
    }

    // MARK: Transitions

    private func settle(on target: Int) {
        phase = .settling
        notchIndex = target
        let spin: Animation = reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.4, bounce: 0.2)
        withAnimation(spin) {
            rotation = Double(target) * step
        } completion: {
            commit(target)
        }
    }

    private func commit(_ target: Int) {
        commits += 1
        let roll: Animation = reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.4)
        withAnimation(roll) {
            selection = pages[target]
            reveal = 0
        } completion: {
            phase = .closed
        }
    }

    private func select(_ target: Int) {
        guard phase == .open else { return }
        settle(on: target)
    }

    private func openFromTap() {
        guard phase == .closed else { return }
        rotation = Double(index(of: selection)) * step
        notchIndex = index(of: selection)
        phase = .open
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.45, bounce: 0.2)) {
            reveal = 1
        }
    }

    private func close() {
        phase = .settling
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.35)) {
            rotation = Double(index(of: selection)) * step
            reveal = 0
        } completion: {
            notchIndex = index(of: selection)
            phase = .closed
        }
    }

    // MARK: Helpers

    private func index(of page: Page) -> Int {
        pages.firstIndex(of: page) ?? 0
    }

    private func clampedIndex(_ value: Double) -> Int {
        min(max(Int(value.rounded()), 0), pages.count - 1)
    }
}

// MARK: - Dial face

/// The dial itself, centered on the left screen edge so only its right half shows.
private struct DialFace: View {
    let pages: [Page]
    let rotation: Double
    let step: Double
    let radius: CGFloat
    let notchIndex: Int
    let onSelect: (Int) -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var pageAngles: [Double] { pages.indices.map { -Double($0) * step } }

    private var minorAngles: [Double] {
        stride(from: 0.0, to: 360.0, by: step / 5).filter { angle in
            !pageAngles.contains { abs(($0 + 360).truncatingRemainder(dividingBy: 360) - angle) < 0.01 }
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Paper.raised(colorScheme))
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.6 : 0.18), radius: 24, x: 6)
            Circle()
                .strokeBorder(.primary, lineWidth: 2)

            // Everything that turns: ticks and page "stations".
            ZStack {
                DialTicks(angles: minorAngles, length: 10)
                    .stroke(Color.primary.opacity(0.4), lineWidth: 1)
                DialTicks(angles: pageAngles, length: 20)
                    .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))

                ForEach(pages.indices, id: \.self) { index in
                    station(index)
                }
            }
            .rotationEffect(.degrees(rotation))

            // Fixed selection notch at 3 o'clock.
            NotchShape()
                .fill(.primary)
                .frame(width: 10, height: 14)
                .offset(x: radius + 9)

            hub
        }
    }

    private func station(_ index: Int) -> some View {
        let page = pages[index]
        let isAtNotch = index == notchIndex
        let labelWidth = radius * 0.62

        return HStack(spacing: 10) {
            Image(systemName: page.symbol)
                .fontWeight(.regular)
            Text(page.title)
        }
        .font(.system(.body, weight: .semibold))
        .foregroundStyle(isAtNotch ? Color.primary : Color.secondary)
        .frame(width: labelWidth, alignment: .trailing)
        .contentShape(.rect)
        .onTapGesture { onSelect(index) }
        // Push out toward the rim, then rotate into place around the dial's center.
        .offset(x: radius - 32 - labelWidth / 2)
        .rotationEffect(.degrees(-Double(index) * step))
    }

    private var hub: some View {
        ZStack {
            Circle().fill(Paper.raised(colorScheme))
            Circle().strokeBorder(.primary, lineWidth: 2)
            // Only the right half of the hub is on screen, so the icon sits off-center.
            Image(systemName: pages[notchIndex].symbol)
                .font(.system(size: 18, weight: .regular))
                .contentTransition(.symbolEffect(.replace))
                .offset(x: 22)
        }
        .frame(width: 92, height: 92)
    }
}

/// Radial tick marks along the rim.
private struct DialTicks: Shape {
    let angles: [Double]
    let length: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2 - 6
        var path = Path()
        for angle in angles {
            let radians = angle * .pi / 180
            let direction = CGPoint(x: cos(radians), y: sin(radians))
            path.move(to: CGPoint(x: center.x + direction.x * (outer - length), y: center.y + direction.y * (outer - length)))
            path.addLine(to: CGPoint(x: center.x + direction.x * outer, y: center.y + direction.y * outer))
        }
        return path
    }
}

/// A small triangle pointing left, into the dial.
private struct NotchShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
