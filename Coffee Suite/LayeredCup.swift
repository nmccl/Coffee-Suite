import SwiftUI

/// Line-art cross-section of the drink in its vessel, with each layer drawn to scale
/// and labeled with a callout.
///
/// Everything is derived from the recipe, so changing the drink inside `withAnimation`
/// morphs the vessel's silhouette, the layers and the callouts together.
struct LayeredCup: View {
    let recipe: Recipe

    @Environment(\.colorScheme) private var colorScheme

    private let canvas = CGSize(width: 320, height: 236)

    var body: some View {
        let cup = CupGeometry(recipe: recipe, canvas: canvas)

        ZStack(alignment: .topLeading) {
            saucerAndHandle(cup)
            cupBody(cup)
            iceAndStraw(cup)
            callouts(cup)
        }
        .frame(width: canvas.width, height: canvas.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(recipe.vessel.title), bottom to top: " + recipe.layers.map(\.name).joined(separator: ", ") + (recipe.isIced ? ", over ice" : ""))
    }

    // MARK: Vessel and layers

    private func cupBody(_ cup: CupGeometry) -> some View {
        let profile = cup.profile

        return ZStack(alignment: .bottom) {
            // Thick glass base for glassware.
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: profile.base + CupGeometry.wall)

            VStack(spacing: 0) {
                ForEach(cup.slots) { slot in
                    LayerFill(kind: slot.layer.kind)
                        .frame(height: slot.height)
                        .clipped()
                        // A fine line between layers, like a technical drawing.
                        .overlay(alignment: .top) {
                            Rectangle().fill(Color.primary.opacity(0.55)).frame(height: 1)
                        }
                        .transition(.opacity)
                }
            }
            .padding(.bottom, profile.base + CupGeometry.wall)
            .padding(.horizontal, CupGeometry.wall)
        }
        .frame(width: cup.rect.width, height: cup.rect.height, alignment: .bottom)
        .clipShape(CupShape(taper: profile.taper, belly: profile.belly).inset(by: 2))
        .overlay {
            CupShape(taper: profile.taper, belly: profile.belly, closed: false)
                .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .position(x: cup.rect.midX, y: cup.rect.midY)
    }

    // MARK: Handle and saucer

    private func saucerAndHandle(_ cup: CupGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            SaucerShape()
                .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: cup.saucer.width, height: cup.saucer.height)
                .position(x: cup.saucer.midX, y: cup.saucer.midY)
                .opacity(cup.profile.hasSaucer ? 1 : 0)

            HandleShape()
                .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: cup.handle.width, height: cup.handle.height)
                .position(x: cup.handle.midX, y: cup.handle.midY)
                .opacity(cup.profile.hasHandle ? 1 : 0)
        }
    }

    // MARK: Iced details

    private func iceAndStraw(_ cup: CupGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(cup.cubes.indices, id: \.self) { index in
                let cube = cup.cubes[index]
                RoundedRectangle(cornerRadius: cube.size * 0.2)
                    .fill(Palette.raised(colorScheme).opacity(0.85))
                    .overlay {
                        RoundedRectangle(cornerRadius: cube.size * 0.2).stroke(.primary, lineWidth: 1.5)
                    }
                    .frame(width: cube.size, height: cube.size)
                    .rotationEffect(.degrees(cube.angle))
                    .position(cube.center)
            }

            // A hollow straw: a thick dark stroke with a paper-colored core.
            ZStack {
                StrawShape().stroke(.primary, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                StrawShape().stroke(Palette.raised(colorScheme), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
            .frame(width: cup.straw.width, height: cup.straw.height)
            .position(x: cup.straw.midX, y: cup.straw.midY)
        }
        .opacity(recipe.isIced ? 1 : 0)
    }

    // MARK: Callouts

    private func callouts(_ cup: CupGeometry) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(cup.callouts) { callout in
                LeaderLine(start: callout.anchor, end: CGPoint(x: cup.labelX - 6, y: callout.labelY))
                    .stroke(Palette.mute, lineWidth: 1)
                    .frame(width: canvas.width, height: canvas.height)
                    .transition(.opacity)
            }
            ForEach(cup.callouts) { callout in
                Circle()
                    .fill(.primary)
                    .frame(width: 4, height: 4)
                    .position(callout.anchor)
                    .transition(.opacity)
            }
            ForEach(cup.callouts) { callout in
                Subtext(callout.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: canvas.width - cup.labelX, alignment: .leading)
                    .position(x: cup.labelX + (canvas.width - cup.labelX) / 2, y: callout.labelY)
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - Vessel profiles

/// The silhouette of each vessel.
struct VesselProfile {
    var size: CGSize
    /// Bottom width relative to the rim.
    var taper: CGFloat
    /// 0 = straight walls, 1 = a round porcelain bowl.
    var belly: CGFloat
    /// Thickness of a heavy glass base.
    var base: CGFloat = 0
    var hasHandle = false
    var hasSaucer = false
    /// Handle width relative to the vessel's height.
    var handleReach: CGFloat = 0.25

    static func of(_ vessel: Vessel) -> VesselProfile {
        switch vessel {
        case .demitasse:
            VesselProfile(size: CGSize(width: 80, height: 60), taper: 0.6, belly: 0.9, hasHandle: true, hasSaucer: true, handleReach: 0.3)
        case .gibraltar:
            VesselProfile(size: CGSize(width: 78, height: 94), taper: 0.88, belly: 0.1, base: 10)
        case .smallCup:
            VesselProfile(size: CGSize(width: 120, height: 82), taper: 0.58, belly: 0.85, hasHandle: true, hasSaucer: true, handleReach: 0.3)
        case .cup:
            VesselProfile(size: CGSize(width: 148, height: 106), taper: 0.56, belly: 0.85, hasHandle: true, hasSaucer: true, handleReach: 0.27)
        case .mug:
            VesselProfile(size: CGSize(width: 112, height: 132), taper: 0.96, belly: 0.12, hasHandle: true, handleReach: 0.26)
        case .tallGlass:
            VesselProfile(size: CGSize(width: 96, height: 196), taper: 0.8, belly: 0.1, base: 12)
        }
    }
}

// MARK: - Geometry

/// All of the drawing's measurements, in canvas coordinates.
private struct CupGeometry {
    struct Slot: Identifiable {
        let id: String
        let layer: DrinkLayer
        let height: CGFloat
        let midY: CGFloat
    }

    struct Callout: Identifiable {
        let id: String
        let text: String
        let anchor: CGPoint
        var labelY: CGFloat
    }

    struct Cube {
        let center: CGPoint
        let size: CGFloat
        let angle: Double
    }

    static let wall: CGFloat = 3

    let profile: VesselProfile
    let rect: CGRect
    let labelX: CGFloat = 200
    /// Top to bottom, for a VStack.
    let slots: [Slot]
    let callouts: [Callout]
    let cubes: [Cube]
    let handle: CGRect
    let saucer: CGRect
    let straw: CGRect

    init(recipe: Recipe, canvas: CGSize) {
        profile = VesselProfile.of(recipe.vessel)
        let size = profile.size
        let bottom = canvas.height - 22
        rect = CGRect(x: 96 - size.width / 2, y: bottom - size.height, width: size.width, height: size.height)

        let interiorBottom = rect.maxY - Self.wall - profile.base
        let interiorHeight = interiorBottom - rect.minY

        // Ice pushes the liquid up, so iced drinks fill higher than their volume alone.
        let totalOz = recipe.volume
        let fill = totalOz > 0 ? min(totalOz / recipe.vessel.capacity + (recipe.isIced ? 0.25 : 0), 0.9) : 0
        let liquidHeight = interiorHeight * fill

        // Stack layers bottom-up. Thin layers get a minimum height so they stay visible.
        var built: [Slot] = []
        var seen: [LayerKind: Int] = [:]
        var y = interiorBottom
        for layer in recipe.layers {
            let height = max(CGFloat(layer.ounces / totalOz) * liquidHeight, 6)
            let occurrence = seen[layer.kind, default: 0]
            seen[layer.kind] = occurrence + 1
            built.append(Slot(id: "\(layer.kind.rawValue)\(occurrence)", layer: layer, height: height, midY: y - height / 2))
            y -= height
        }
        slots = built.reversed()
        let liquidTop = y

        let curve = CupCurve(rect: rect, taper: profile.taper, belly: profile.belly)

        // Ice cubes float in the liquid.
        let cubeSize: CGFloat = 20
        let spots: [(x: CGFloat, y: CGFloat, angle: Double)] = [(0.3, 0.08, 12), (0.62, 0.04, -18), (0.46, 0.3, 28), (0.32, 0.55, -8)]
        cubes = spots.map { spot in
            let cy = min(liquidTop + spot.y * (interiorBottom - liquidTop) + cubeSize / 2, interiorBottom - cubeSize / 2)
            let left = curve.leftX(at: cy) + 4
            let right = curve.rightX(at: cy) - 4 - cubeSize
            return Cube(center: CGPoint(x: left + spot.x * max(right - left, 0) + cubeSize / 2, y: cy), size: cubeSize, angle: spot.angle)
        }

        // Handle on the left wall.
        let handleHeight = size.height * (recipe.vessel == .mug ? 0.52 : 0.42)
        let handleTop = rect.minY + size.height * (recipe.vessel == .mug ? 0.18 : 0.14)
        let handleWidth = size.height * profile.handleReach + 8
        let wallAtHandle = curve.leftX(at: handleTop + handleHeight / 2)
        handle = CGRect(x: wallAtHandle - handleWidth + 3, y: handleTop, width: handleWidth, height: handleHeight)

        // Saucer under porcelain cups.
        let saucerWidth = size.width * 1.4
        saucer = CGRect(x: rect.midX - saucerWidth / 2, y: rect.maxY - 2, width: saucerWidth, height: 8)

        // Straw leans out over the left rim.
        let strawBottom = CGPoint(x: rect.midX + size.width * 0.14, y: rect.maxY - size.height * 0.2)
        let strawTop = CGPoint(x: rect.minX + size.width * 0.1, y: rect.minY - 22)
        straw = CGRect(x: strawTop.x, y: strawTop.y, width: strawBottom.x - strawTop.x, height: strawBottom.y - strawTop.y)

        // Callouts, top to bottom, pushed apart so labels never overlap.
        var items = slots.map { slot in
            Callout(id: slot.id, text: slot.layer.name, anchor: CGPoint(x: curve.rightX(at: slot.midY) + 6, y: slot.midY), labelY: slot.midY)
        }
        if recipe.isIced, let cube = cubes.dropFirst().first {
            let anchor = CGPoint(x: cube.center.x + cube.size / 2 + 2, y: cube.center.y)
            items.append(Callout(id: "ice", text: "ice", anchor: anchor, labelY: anchor.y))
        }
        items.sort { $0.anchor.y < $1.anchor.y }

        let gap: CGFloat = 19
        for index in items.indices.dropFirst() {
            items[index].labelY = max(items[index].labelY, items[index - 1].labelY + gap)
        }
        let lowest = canvas.height - 8
        if let last = items.indices.last, items[last].labelY > lowest {
            items[last].labelY = lowest
            for index in items.indices.dropLast().reversed() {
                items[index].labelY = min(items[index].labelY, items[index + 1].labelY - gap)
            }
        }
        callouts = items
    }
}

/// The left wall of a vessel as a cubic curve; the right wall mirrors it.
/// Shared by the shape and the geometry so callouts land exactly on the glass.
struct CupCurve {
    let rect: CGRect
    let start: CGPoint
    let control1: CGPoint
    let control2: CGPoint
    let end: CGPoint

    init(rect: CGRect, taper: CGFloat, belly: CGFloat) {
        self.rect = rect
        let inset = rect.width * (1 - taper) / 2
        start = CGPoint(x: rect.minX, y: rect.minY)
        end = CGPoint(x: rect.minX + inset, y: rect.maxY)

        // Blend between a straight wall and a round bowl.
        let straight1 = CGPoint(x: start.x + (end.x - start.x) / 3, y: start.y + (end.y - start.y) / 3)
        let straight2 = CGPoint(x: start.x + (end.x - start.x) * 2 / 3, y: start.y + (end.y - start.y) * 2 / 3)
        let bowl1 = CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.6)
        let bowl2 = CGPoint(x: end.x - inset * 0.7, y: rect.maxY)
        control1 = Self.mix(straight1, bowl1, belly)
        control2 = Self.mix(straight2, bowl2, belly)
    }

    func point(_ t: CGFloat) -> CGPoint {
        let u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return CGPoint(
            x: a * start.x + b * control1.x + c * control2.x + d * end.x,
            y: a * start.y + b * control1.y + c * control2.y + d * end.y
        )
    }

    /// x of the left wall at a height, found by sampling the curve.
    func leftX(at y: CGFloat) -> CGFloat {
        var previous = point(0)
        for step in 1...32 {
            let next = point(CGFloat(step) / 32)
            if next.y >= y {
                let span = next.y - previous.y
                let t = span > 0 ? (y - previous.y) / span : 0
                return previous.x + (next.x - previous.x) * t
            }
            previous = next
        }
        return end.x
    }

    func rightX(at y: CGFloat) -> CGFloat {
        rect.maxX - (leftX(at: y) - rect.minX)
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}

// MARK: - Shapes

/// A vessel silhouette, from straight tumbler to round porcelain bowl. Open at the
/// top (with a small lip) when used as an outline.
struct CupShape: InsettableShape {
    var taper: CGFloat
    var belly: CGFloat
    var closed = true
    var insetAmount: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(taper, belly) }
        set {
            taper = newValue.first
            belly = newValue.second
        }
    }

    func inset(by amount: CGFloat) -> CupShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let left = CupCurve(rect: rect, taper: taper, belly: belly)
        let mirror = { (point: CGPoint) in CGPoint(x: rect.maxX - (point.x - rect.minX), y: point.y) }

        var path = Path()
        if closed {
            path.move(to: left.start)
        } else {
            path.move(to: CGPoint(x: rect.minX - 5, y: rect.minY))
            path.addLine(to: left.start)
        }
        path.addCurve(to: left.end, control1: left.control1, control2: left.control2)
        path.addLine(to: mirror(left.end))
        path.addCurve(to: mirror(left.start), control1: mirror(left.control2), control2: mirror(left.control1))
        if closed {
            path.closeSubpath()
        } else {
            path.addLine(to: CGPoint(x: rect.maxX + 5, y: rect.minY))
        }
        return path
    }
}

struct HandleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control1: CGPoint(x: rect.minX - rect.width * 0.3, y: rect.minY - rect.height * 0.08),
            control2: CGPoint(x: rect.minX - rect.width * 0.3, y: rect.maxY + rect.height * 0.08)
        )
        return path
    }
}

/// A shallow dish: a rim line with a short foot beneath it.
struct SaucerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 1.1))
        path.move(to: CGPoint(x: rect.midX - rect.width * 0.22, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX + rect.width * 0.22, y: rect.maxY))
        return path
    }
}

struct StrawShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        return path
    }
}

/// A callout line: horizontal from the cup, then angled to its label.
struct LeaderLine: Shape {
    var start: CGPoint
    var end: CGPoint

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(start.x, start.y), AnimatablePair(end.x, end.y)) }
        set {
            start = CGPoint(x: newValue.first.first, y: newValue.first.second)
            end = CGPoint(x: newValue.second.first, y: newValue.second.second)
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let elbow = max(start.x, end.x - 18)
        path.move(to: start)
        path.addLine(to: CGPoint(x: elbow, y: start.y))
        path.addLine(to: end)
        return path
    }
}

/// Repeating line-art fills, so layers read apart in pure monochrome.
struct PatternShape: Shape {
    enum Kind {
        case horizontal(spacing: CGFloat)
        case hatch(spacing: CGFloat)
        case dots(spacing: CGFloat, radius: CGFloat)
    }

    let kind: Kind

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch kind {
        case .horizontal(let spacing):
            for y in stride(from: rect.minY + spacing / 2, to: rect.maxY, by: spacing) {
                path.move(to: CGPoint(x: rect.minX, y: y))
                path.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
        case .hatch(let spacing):
            let height = rect.height
            for x in stride(from: rect.minX - height, through: rect.maxX, by: spacing) {
                path.move(to: CGPoint(x: x, y: rect.maxY))
                path.addLine(to: CGPoint(x: x + height, y: rect.minY))
            }
        case .dots(let spacing, let radius):
            var row = 0
            for y in stride(from: rect.minY + spacing / 2, to: rect.maxY, by: spacing) {
                let shift = row.isMultiple(of: 2) ? 0 : spacing / 2
                for x in stride(from: rect.minX + shift, through: rect.maxX, by: spacing) {
                    path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                }
                row += 1
            }
        }
        return path
    }
}

/// The monochrome fill for each kind of layer.
struct LayerFill: View {
    let kind: LayerKind

    var body: some View {
        switch kind {
        case .espresso, .ristretto, .moka:
            Rectangle().fill(Color.primary)
        case .brewed, .frenchPress:
            Rectangle().fill(Color.primary.opacity(0.75))
        case .coldBrew:
            Rectangle().fill(Color.primary.opacity(0.62))
        case .water:
            PatternShape(kind: .horizontal(spacing: 6)).stroke(Color.primary.opacity(0.3), lineWidth: 1)
        case .milk, .skimMilk, .oatMilk:
            Rectangle().fill(Color.primary.opacity(0.09))
        case .halfAndHalf:
            Rectangle().fill(Color.primary.opacity(0.16))
        case .foam:
            ZStack {
                Rectangle().fill(Color.primary.opacity(0.04))
                PatternShape(kind: .dots(spacing: 6, radius: 1.1)).fill(Color.primary.opacity(0.45))
            }
        case .syrup:
            PatternShape(kind: .hatch(spacing: 5)).stroke(Color.primary.opacity(0.6), lineWidth: 1.2)
        }
    }
}

#Preview {
    @Previewable @State var index = 7
    let menu = CoffeeDrink.starterMenu()

    VStack(spacing: 30) {
        LayeredCup(recipe: menu[index].recipe)
        Text(menu[index].name).boldLabel()
        Button("Next") {
            withAnimation(.spring(duration: 0.6, bounce: 0.15)) { index = (index + 1) % menu.count }
        }
        .buttonStyle(OutlineButtonStyle())
        .padding(.horizontal, 80)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .paperBackground()
}
