import SwiftUI

// Fajr custom bar — explicit user request from the approved preview
// (fjr-m-yn-lbr-ljdyd) and his video: floating transparent glass
// capsule over the content, sliding grey oval lens, living icons
// that animate once on selection, orange only on the selected tab.
// 1.2 fixes: lens follows the selected button itself (matched
// geometry, so RTL cannot invert it), one animation owner, icon
// motion in a cancellable task, real Liquid Glass on iOS 26 with a
// layered-material fallback below it, hidden on inner pages,
// labels that scale instead of truncating, haptics only on a real
// tap while motion is on.

struct FajrTabBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Namespace private var lensSpace
    @ScaledMetric(relativeTo: .caption) private var iconSize: CGFloat = 21
    @ScaledMetric(relativeTo: .caption2) private var labelSize: CGFloat = 11

    private let items: [(key: String, icon: String)] = [
        ("home", "sunrise.fill"),
        ("times", "clock.fill"),
        ("mushaf", "book.fill"),
        ("adhkar", "hands.sparkles.fill"),
        ("settings", "gearshape.fill")
    ]
    private let orange = Color(red: 0.95, green: 0.55, blue: 0.24)

    private var barAnimation: Animation? {
        store.motionActive && store.mBar
            ? .spring(response: 0.42 * store.speedFactor, dampingFraction: 0.82)
            : nil
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                Button {
                    guard store.tab != index else { return }
                    if store.motionActive && store.mBar { store.haptic() }
                    withAnimation(barAnimation) { store.tab = index }
                } label: {
                    VStack(spacing: 3) {
                        AnimatedTabIcon(icon: item.icon, index: index,
                                        selected: store.tab == index,
                                        active: store.motionActive && store.mBar)
                            .font(.system(size: iconSize, weight: .semibold))
                        Text(store.t(item.key))
                            .font(.system(size: labelSize, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .allowsTightening(true)
                    }
                    .foregroundColor(store.tab == index
                                     ? orange
                                     : (scheme == .dark
                                        ? Color.white.opacity(0.72)
                                        : Color.black.opacity(0.58)))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background {
                        if store.tab == index {
                            Capsule()
                                .fill(Color.gray.opacity(scheme == .dark ? 0.36 : 0.20))
                                .padding(.horizontal, 5)
                                .matchedGeometryEffect(id: "fajrLens", in: lensSpace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.t(item.key))
                .accessibilityAddTraits(store.tab == index ? .isSelected : [])
            }
        }
        .padding(.vertical, 3)
        .modifier(FajrGlassCapsule(scheme: scheme))
        .padding(.horizontal, 18)
    }
}

/// Real Liquid Glass where the system offers it (iOS 26), layered
/// material with edge highlight and soft shadow below that. The
/// fallback imitates the look; it is not system refraction.
struct FajrGlassCapsule: ViewModifier {
    let scheme: ColorScheme
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content
                .background(
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            Capsule().fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(scheme == .dark ? 0.14 : 0.38),
                                             Color.white.opacity(0.02)],
                                    startPoint: .top, endPoint: .bottom)))
                        .overlay(Capsule().stroke(
                            Color.white.opacity(scheme == .dark ? 0.24 : 0.55),
                            lineWidth: 1))
                        .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.14),
                                radius: 18, y: 8)
                )
        }
    }
}

/// Marks an inner (pushed) page: the floating bar steps aside while
/// any such page is on screen and returns on the section roots.
struct HideFajrBar: ViewModifier {
    @EnvironmentObject var store: Store
    func body(content: Content) -> some View {
        content
            .onAppear { store.innerPageCount += 1 }
            .onDisappear { store.innerPageCount = max(0, store.innerPageCount - 1) }
    }
}

extension View {
    func hideFajrBar() -> some View { modifier(HideFajrBar()) }
}

/// One-shot living icon motion on selection, then it stops:
/// home sun rises, clock hand turns, mushaf ribbon flips,
/// adhkar hands sparkle, settings gear rotates. The wait lives in
/// a task keyed to selection, so rapid taps cancel it cleanly and
/// the icon always settles back.
struct AnimatedTabIcon: View {
    let icon: String
    let index: Int
    let selected: Bool
    let active: Bool
    @State private var phase = false

    var body: some View {
        Image(systemName: icon)
            .scaleEffect(phase ? scale : 1)
            .rotationEffect(.degrees(phase ? rotation : 0))
            .offset(y: phase ? offsetY : 0)
            .task(id: "\(selected)-\(active)") {
                guard selected, active else { phase = false; return }
                withAnimation(.spring(response: 0.38, dampingFraction: 0.55)) {
                    phase = true
                }
                try? await Task.sleep(nanoseconds: 420_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) {
                    phase = false
                }
            }
    }
    private var scale: CGFloat {
        switch index {
        case 0: return 1.22   // sun grows as it rises
        case 2: return 1.14   // mushaf opens
        case 3: return 1.20   // beads sparkle
        default: return 1.12
        }
    }
    private var rotation: Double {
        switch index {
        case 1: return 32     // clock hand sweep
        case 4: return 70     // gear turn
        case 2: return -8     // ribbon flip
        default: return 0
        }
    }
    private var offsetY: CGFloat {
        index == 0 ? -5 : 0   // sunrise lift
    }
}
