import SwiftUI


enum DS {
    static let green950 = hexColor(0x06231A)
    static let green900 = hexColor(0x0A3527)
    static let green800 = hexColor(0x0E4A36)
    static let green700 = hexColor(0x14614A)
    static let green600 = hexColor(0x1B7A5C)
    static let amber = hexColor(0xE39A2D)
    static let amberLight = hexColor(0xF0B04A)
    static let amberPale = hexColor(0xFBEED3)
    static let orange = hexColor(0xD95D0E)
    static let orangeDark = hexColor(0xF59A4E)
}

struct Theme {
    let scheme: ColorScheme
    var dark: Bool { scheme == .dark }
    var bg: Color { dark ? hexColor(0x081F16) : hexColor(0xFAF7F0) }
    var surface: Color { dark ? hexColor(0x0D2A20) : hexColor(0xFFFDF8) }
    var surface2: Color { dark ? hexColor(0x123528) : hexColor(0xF6F1E6) }
    var border: Color { dark ? hexColor(0x1E4636) : hexColor(0xE7DFCD) }
    var ink: Color { dark ? hexColor(0xEEF3EC) : hexColor(0x14231D) }
    var ink2: Color { dark ? hexColor(0xB9C9BE) : hexColor(0x4C5D55) }
    var ink3: Color { dark ? hexColor(0x7E9688) : hexColor(0x84948B) }
    var chipSelected: Color { dark ? DS.green600 : DS.green800 }
    var lens: Color { dark ? Color.white.opacity(0.17) : hexColor(0xE3E6E2) }
    var googleLens: Color { dark ? hexColor(0x1D4D38) : hexColor(0xDCEFE4) }
    var googleSelected: Color { dark ? hexColor(0xA8E0C2) : DS.green800 }
    var barSelected: Color { dark ? DS.orangeDark : DS.orange }
    var barIdle: Color { dark ? Color.white.opacity(0.62) : hexColor(0x5D6E64) }
}

private struct FajrInterfaceStyleKey: EnvironmentKey {
    static let defaultValue = "classic"
}

extension EnvironmentValues {
    var fajrInterfaceStyle: String {
        get { self[FajrInterfaceStyleKey.self] }
        set { self[FajrInterfaceStyleKey.self] = newValue }
    }
}

private struct FajrTabIndexKey: EnvironmentKey {
    static let defaultValue = -1
}

extension EnvironmentValues {
    var fajrTabIndex: Int {
        get { self[FajrTabIndexKey.self] }
        set { self[FajrTabIndexKey.self] = newValue }
    }
}

private struct FajrLiquidTintKey: EnvironmentKey {
    static let defaultValue = "dawn"
}

extension EnvironmentValues {
    var fajrLiquidTint: String {
        get { self[FajrLiquidTintKey.self] }
        set { self[FajrLiquidTintKey.self] = newValue }
    }
}

/// Colour identities for the Liquid Glass interface (packages preview
/// colour choice, transferred natively). Each tint drives the dawn
/// background in light and dark.
enum LiquidTint {
    static let all: [(String, String, Color)] = [
        ("dawn", "فجر", hexColor(0x2A9D8F)),
        ("emerald", "زمردي", hexColor(0x1B7A5C)),
        ("violet", "بنفسجي", hexColor(0x7C6BD9)),
        ("amber", "كهرماني", hexColor(0xE39A2D)),
        ("rose", "وردي", hexColor(0xD96C85))
    ]
    static func accent(_ id: String) -> Color {
        all.first { $0.0 == id }?.2 ?? hexColor(0x2A9D8F)
    }
    static func lightColors(_ id: String) -> [Color] {
        switch id {
        case "emerald": return [hexColor(0xD9F2E4), hexColor(0xEAF6F1), hexColor(0xFFF3DC), hexColor(0xD8EFE9)]
        case "violet": return [hexColor(0xE4DEFF), hexColor(0xF0EBFF), hexColor(0xFFE9F3), hexColor(0xDCEEFF)]
        case "amber": return [hexColor(0xFFF0D6), hexColor(0xFFF7E8), hexColor(0xFFE4C4), hexColor(0xEAF6F1)]
        case "rose": return [hexColor(0xFFE3EC), hexColor(0xFFF0F3), hexColor(0xFFF3DC), hexColor(0xE4DEFF)]
        default: return [hexColor(0xDCEEFF), hexColor(0xEAF6F1), hexColor(0xFFF3DC), hexColor(0xE9E4FF)]
        }
    }
    static func darkColors(_ id: String) -> [Color] {
        switch id {
        case "emerald": return [hexColor(0x06231A), hexColor(0x0A3527), hexColor(0x123528), hexColor(0x081F16)]
        case "violet": return [hexColor(0x171233), hexColor(0x241A4D), hexColor(0x2E1A3D), hexColor(0x100C26)]
        case "amber": return [hexColor(0x2A1C05), hexColor(0x3D2A0A), hexColor(0x2E2110), hexColor(0x1D1406)]
        case "rose": return [hexColor(0x2E1220), hexColor(0x3D1A2C), hexColor(0x2A1A33), hexColor(0x1F0D18)]
        default: return [hexColor(0x0A1E2E), hexColor(0x0D2A20), hexColor(0x2A2110), hexColor(0x171233)]
        }
    }
}

/// The second Fajr interface. Its translucent layers sit over a dawn
/// gradient so cards, the header and the bar read as one glass system
/// instead of a recoloured copy of the classic interface.
struct LiquidGlassBackground: View {
    let scheme: ColorScheme
    var tint: String = "dawn"
    var animated: Bool = false
    @State private var drift = false

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            // The interface follows the chosen appearance (device /
            // light / dark) and the chosen Liquid Glass colour.
            LinearGradient(
                colors: dark ? LiquidTint.darkColors(tint)
                             : LiquidTint.lightColors(tint),
                startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .fill(DS.amber.opacity(dark ? 0.30 : 0.46))
                .frame(width: 280, height: 280)
                .blur(radius: 52)
                .offset(x: drift ? 118 : 150, y: drift ? -282 : -310)
            Circle()
                .fill(LiquidTint.accent(tint).opacity(dark ? 0.34 : 0.38))
                .frame(width: 320, height: 320)
                .blur(radius: 58)
                .offset(x: drift ? -138 : -170, y: drift ? 112 : 80)
            Circle()
                .fill(hexColor(0x7C6BD9).opacity(dark ? 0.26 : 0.30))
                .frame(width: 260, height: 260)
                .blur(radius: 56)
                .offset(x: drift ? 132 : 165, y: drift ? 330 : 360)
        }
        .ignoresSafeArea()
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
        .onChange(of: animated) { on in
            if on {
                withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                    drift = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.4)) { drift = false }
            }
        }
    }
}

/// Gives inner screens (search, assistant, studio, focus) the Liquid
/// Glass identity instead of the classic flat background.
struct LiquidSheetBackground: ViewModifier {
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    @Environment(\.fajrLiquidTint) private var tint
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        if interfaceStyle == "liquidGlass" {
            content.background(LiquidGlassBackground(scheme: scheme, tint: tint))
        } else {
            content
        }
    }
}

extension View {
    func liquidSheetBackground() -> some View { modifier(LiquidSheetBackground()) }
}

struct LiquidGlassSurface: ViewModifier {
    let radius: CGFloat
    let scheme: ColorScheme

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular,
                                in: RoundedRectangle(cornerRadius: radius,
                                                     style: .continuous))
        } else {
            content
                .background(.ultraThinMaterial,
                            in: RoundedRectangle(cornerRadius: radius,
                                                 style: .continuous))
                .background(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(LinearGradient(
                            colors: scheme == .dark
                                ? [Color.white.opacity(0.16), Color.white.opacity(0.06)]
                                : [Color.white.opacity(0.62), Color.white.opacity(0.28)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(Color.white.opacity(scheme == .dark ? 0.28 : 0.88),
                                lineWidth: 1))
                .shadow(color: hexColor(0x315C6B).opacity(0.16),
                        radius: 18, y: 9)
        }
    }
}

extension View {
    func liquidGlassSurface(radius: CGFloat, scheme: ColorScheme) -> some View {
        modifier(LiquidGlassSurface(radius: radius, scheme: scheme))
    }
}

private struct DSCardModifier: ViewModifier {
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    let theme: Theme
    let radius: CGFloat

    func body(content: Content) -> some View {
        if interfaceStyle == "liquidGlass" {
            // Real Apple Liquid Glass on iOS 26 for every card, not
            // only header/bar; material fallback below that.
            content
                .liquidGlassSurface(radius: radius, scheme: theme.scheme)
                .overlay(alignment: .top) {
                    Capsule().fill(Color.white.opacity(theme.dark ? 0.30 : 0.55))
                        .frame(height: 1).padding(.horizontal, radius)
                }
                .shadow(color: hexColor(0x315C6B).opacity(theme.dark ? 0.30 : 0.15),
                        radius: 16, y: 8)
        } else {
            content.background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(theme.border, lineWidth: 1))
                    .shadow(color: Color.black.opacity(theme.dark ? 0.25 : 0.05),
                            radius: 10, x: 0, y: 4)
            )
        }
    }
}

extension View {
    func dsCard(_ theme: Theme, radius: CGFloat = 20) -> some View {
        modifier(DSCardModifier(theme: theme, radius: radius))
    }
}

struct SectionHead: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    let title: String
    var badge: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        let theme = Theme(scheme: scheme)
        HStack(spacing: 8) {
            Text(title).font(store.font(17, .bold)).foregroundColor(theme.ink)
            Spacer()
            if let badge {
                Text(badge).font(store.font(12, .semibold)).foregroundColor(theme.ink2)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(interfaceStyle == "liquidGlass"
                                               ? Color.white.opacity(theme.dark ? 0.14 : 0.48)
                                               : theme.surface2))
                    .overlay(Capsule().stroke(interfaceStyle == "liquidGlass"
                                              ? Color.white.opacity(theme.dark ? 0.22 : 0.68)
                                              : Color.clear, lineWidth: 1))
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(store.font(14, .bold)).foregroundColor(DS.green700)
            }
        }
    }
}

struct FajrButton: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    enum Kind { case primary, amber, soft, glass }
    let title: String
    var icon: String? = nil
    var kind: Kind = .primary
    let action: () -> Void
    var body: some View {
        let theme = Theme(scheme: scheme)
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(store.font(15, .bold)).lineLimit(1)
            }
            .foregroundColor(foreground(theme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(Capsule().fill(background(theme)))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
    }
    private func background(_ theme: Theme) -> Color {
        switch kind {
        case .primary: return DS.green800
        case .amber: return DS.amber
        case .soft:
            return interfaceStyle == "liquidGlass"
                ? Color.white.opacity(theme.dark ? 0.16 : 0.52) : theme.surface2
        case .glass: return Color.white.opacity(0.18)
        }
    }
    private func foreground(_ theme: Theme) -> Color {
        switch kind {
        case .primary, .glass: return .white
        case .amber: return hexColor(0x2A1C05)
        case .soft: return theme.ink
        }
    }
}

struct ChipRow: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    let options: [(String, String)]
    @Binding var selection: String
    var body: some View {
        let theme = Theme(scheme: scheme)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.0) { option in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            selection = option.0
                        }
                        store.haptic()
                    } label: {
                        Text(option.1).font(store.font(14, .semibold))
                            .foregroundColor(selection == option.0 ? .white : theme.ink2)
                            .padding(.horizontal, 16).padding(.vertical, 9)
                            .background(Capsule().fill(selection == option.0
                                                       ? theme.chipSelected
                                                       : (interfaceStyle == "liquidGlass"
                                                          ? Color.white.opacity(theme.dark ? 0.14 : 0.48)
                                                          : theme.surface2)))
                            .overlay(Capsule().stroke(interfaceStyle == "liquidGlass"
                                                      ? Color.white.opacity(theme.dark ? 0.22 : 0.66)
                                                      : Color.clear, lineWidth: 1))
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .padding(.vertical, 2)
        }
    }
}

struct Segmented2: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    let options: [(String, String)]
    @Binding var selection: String
    var onChange: (() -> Void)? = nil
    var body: some View {
        let theme = Theme(scheme: scheme)
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { option in
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
                        selection = option.0
                    }
                    store.haptic()
                    onChange?()
                } label: {
                    Text(option.1).font(store.font(14, .bold)).lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundColor(selection == option.0 ? theme.ink : theme.ink2)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(Capsule().fill(selection == option.0
                                                   ? (interfaceStyle == "liquidGlass"
                                                      ? Color.white.opacity(theme.dark ? 0.22 : 0.72)
                                                      : theme.surface)
                                                   : Color.clear)
                            .shadow(color: selection == option.0
                                    ? Color.black.opacity(0.08) : Color.clear,
                                    radius: 4, y: 2))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(interfaceStyle == "liquidGlass"
                                   ? Color.white.opacity(theme.dark ? 0.12 : 0.40)
                                   : theme.surface2))
        .overlay(Capsule().stroke(interfaceStyle == "liquidGlass"
                                  ? Color.white.opacity(theme.dark ? 0.20 : 0.62)
                                  : Color.clear, lineWidth: 1))
    }
}

struct DSProgress: View {
    var value: Double
    var color: Color = DS.amber
    var track: Color = Color.black.opacity(0.10)
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(color)
                    .frame(width: geo.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.7, dampingFraction: 0.9), value: value)
    }
}

struct DSRing: View {
    @EnvironmentObject var store: Store
    var value: Double
    var size: CGFloat = 104
    var lineWidth: CGFloat = 10
    var color: Color = DS.amber
    var track: Color = Color.white.opacity(0.22)
    var labelColor: Color = .white
    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle().trim(from: 0, to: min(max(value, 0), 1))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.8, dampingFraction: 0.9), value: value)
            Text(store.tr("\(Int((min(max(value, 0), 1) * 100).rounded()))٪"))
                .font(store.font(size * 0.24, .bold)).foregroundColor(labelColor)
                .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
        }
        .frame(width: size, height: size)
    }
}

struct DiamondNumber: View {
    @EnvironmentObject var store: Store
    let number: Int
    var filled: Bool = false
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(filled ? DS.amber : DS.amberPale)
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(45))
            Text("\(number)")
                .font(store.font(14, .bold))
                .foregroundColor(filled ? .white : hexColor(0x8A5A10))
        }
        .frame(width: 46, height: 46)
    }
}

/// Gradient icon tile (website settings icons): light top corner,
/// deep base, soft shadow, and — in Settings rows — a light press
/// motion where the tile shrinks and tilts while the glyph grows.
struct IconTile: View {
    @EnvironmentObject var store: Store
    let icon: String
    let color: Color
    var size: CGFloat = 38
    var pressMotion = false
    @State private var pressed = false

    var body: some View {
        let active = pressed && pressMotion && store.motionActive
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .fill(LinearGradient(colors: [color.opacity(0.78), color],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: size * 0.32,
                                          style: .continuous)
                    .stroke(Color.white.opacity(0.32), lineWidth: 1))
                .shadow(color: color.opacity(0.34), radius: 7, y: 4)
            Image(systemName: icon)
                .font(.system(size: size * 0.47, weight: .semibold))
                .foregroundColor(.white)
                .scaleEffect(active ? 1.18 : 1)
                .rotationEffect(.degrees(active ? 6 : 0))
        }
        .frame(width: size, height: size)
        .scaleEffect(active ? 0.84 : 1)
        .rotationEffect(.degrees(active ? -9 : 0))
        .animation(.spring(response: 0.42, dampingFraction: 0.62), value: pressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if pressMotion { pressed = true } }
                .onEnded { _ in pressed = false }
        )
    }
}

struct ScreenScroll<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) { content }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 118)
        }
        .background(interfaceStyle == "liquidGlass"
                    ? Color.clear : Theme(scheme: scheme).bg)
    }
}
