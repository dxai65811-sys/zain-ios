import SwiftUI


struct TabItem {
    let key: String
    let icon: String
    let color: Color
}

enum FajrTabs {
    static let items: [TabItem] = [
        TabItem(key: "home", icon: "house.fill", color: hexColor(0xD95D0E)),
        TabItem(key: "times", icon: "clock.fill", color: hexColor(0x0B5CAD)),
        TabItem(key: "mushaf", icon: "book.fill", color: hexColor(0x14614A)),
        TabItem(key: "adhkar", icon: "moon.stars.fill", color: hexColor(0x5B5EA6)),
        TabItem(key: "settings", icon: "slider.horizontal.3", color: hexColor(0x1D5A6E))
    ]
}

struct GoogleNavBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Namespace private var pillSpace

    var body: some View {
        let theme = Theme(scheme: scheme)
        HStack(spacing: 4) {
            ForEach(Array(FajrTabs.items.enumerated()), id: \.offset) { index, item in
                let selected = store.tab == index
                Button {
                    guard !selected else { return }
                    if store.motionActive && store.mBar { store.haptic() }
                    withAnimation(store.motionActive && store.mBar
                                  ? .spring(response: 0.45, dampingFraction: 0.78) : nil) {
                        store.tab = index
                    }
                } label: {
                    HStack(spacing: 7) {
                        AnimatedTabIcon(icon: item.icon, index: index,
                                        selected: selected,
                                        active: store.motionActive && store.mBar)
                            .font(.system(size: 21, weight: .semibold))
                        if selected {
                            Text(store.t(item.key))
                                .font(store.font(14, .bold))
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .transition(.opacity.combined(with: .scale(scale: 0.75)))
                        }
                    }
                    .foregroundColor(selected ? .white : theme.barIdle)
                    .padding(.horizontal, selected ? 18 : 13)
                    .padding(.vertical, 13)
                    .background {
                        if selected {
                            Capsule().fill(item.color)
                                .matchedGeometryEffect(id: "googlePill", in: pillSpace)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.t(item.key))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(6)
        .background(
            Capsule()
                .fill(theme.surface.opacity(0.92))
                .overlay(Capsule().stroke(theme.border, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.18), radius: 18, y: 8)
        )
        .padding(.horizontal, 14)
    }
}

struct FajrTabBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Namespace private var lensSpace

    var body: some View {
        let theme = Theme(scheme: scheme)
        HStack(spacing: 0) {
            ForEach(Array(FajrTabs.items.enumerated()), id: \.offset) { index, item in
                let selected = store.tab == index
                Button {
                    guard !selected else { return }
                    if store.motionActive && store.mBar { store.haptic() }
                    withAnimation(store.motionActive && store.mBar
                                  ? .spring(response: 0.45, dampingFraction: 0.78) : nil) {
                        store.tab = index
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            AnimatedTabIcon(icon: item.icon, index: index,
                                            selected: selected,
                                            active: store.motionActive && store.mBar)
                                .font(.system(size: 24, weight: selected ? .bold : .regular))
                            if index == 3 && !store.adhkarVisited {
                                Circle().fill(DS.amber).frame(width: 8, height: 8)
                                    .offset(x: 6, y: -3)
                            }
                        }
                        Text(store.t(item.key))
                            .font(store.font(11.5, selected ? .bold : .semibold))
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .foregroundColor(selected ? theme.barSelected : theme.barIdle)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(theme.lens)
                                .padding(.horizontal, 4)
                                .matchedGeometryEffect(id: "fajrLens", in: lensSpace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.t(item.key))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .modifier(FajrGlassCapsule(scheme: scheme))
        .padding(.horizontal, 14)
    }
}

/// Bar for the second interface: a floating glass capsule with a
/// moving lens behind the selected section. On iOS 26 the capsule
/// uses Apple's real Liquid Glass effect; older systems get the
/// same geometry over ultra-thin material.
struct LiquidGlassTabBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Namespace private var pillSpace

    var body: some View {
        // Transferred from the packages preview after its bar correction:
        // a floating glass capsule carrying the Google Nav Bar shape —
        // the selected section expands into its coloured pill with the
        // label beside the icon, inactive sections stay icon-only.
        HStack(spacing: 4) {
            ForEach(Array(FajrTabs.items.enumerated()), id: \.offset) { index, item in
                let selected = store.tab == index
                Button {
                    guard !selected else { return }
                    if store.motionActive && store.mBar { store.haptic() }
                    withAnimation(store.motionActive && store.mBar
                                  ? .spring(response: 0.45, dampingFraction: 0.78) : nil) {
                        store.tab = index
                    }
                } label: {
                    HStack(spacing: 7) {
                        ZStack(alignment: .topTrailing) {
                            AnimatedTabIcon(icon: item.icon, index: index,
                                            selected: selected,
                                            active: store.motionActive && store.mBar)
                                .font(.system(size: 21, weight: .semibold))
                            if index == 3 && !store.adhkarVisited {
                                Circle().fill(DS.amber).frame(width: 8, height: 8)
                                    .offset(x: 6, y: -3)
                            }
                        }
                        if selected {
                            Text(store.t(item.key))
                                .font(store.font(14, .bold))
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .transition(.opacity.combined(with: .scale(scale: 0.75)))
                        }
                    }
                    .foregroundColor(selected ? .white
                                 : (scheme == .dark ? Color.white.opacity(0.72)
                                                    : hexColor(0x5D6E64)))
                    .padding(.horizontal, selected ? 18 : 13)
                    .padding(.vertical, 13)
                    .background {
                        if selected {
                            Capsule().fill(item.color)
                                .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                                .shadow(color: item.color.opacity(0.35), radius: 10, y: 5)
                                .matchedGeometryEffect(id: "liquidGlassPill", in: pillSpace)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.t(item.key))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(6)
        .liquidGlassSurface(radius: 34, scheme: scheme)
        .padding(.horizontal, 14)
    }
}

struct FajrGlassCapsule: ViewModifier {
    let scheme: ColorScheme
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content.background(
                Capsule()
                    .fill(scheme == .dark
                          ? Color(red: 13/255, green: 42/255, blue: 32/255).opacity(0.55)
                          : Color(red: 1, green: 253/255, blue: 248/255).opacity(0.72))
                    .background(Capsule().fill(.ultraThinMaterial))
                    .overlay(Capsule().stroke(Color.white.opacity(scheme == .dark ? 0.18 : 0.65),
                                              lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.2), radius: 20, y: 9)
            )
        }
    }
}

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

struct AnimatedTabIcon: View {
    let icon: String
    let index: Int
    let selected: Bool
    let active: Bool
    @State private var phase = false

    var body: some View {
        Image(systemName: icon)
            .scaleEffect(phase ? 1.22 : 1)
            .rotationEffect(.degrees(phase ? -7 : 0))
            .offset(y: phase ? -7 : 0)
            .task(id: "\(selected)-\(active)") {
                guard selected, active else { phase = false; return }
                withAnimation(.easeOut(duration: 0.16)) { phase = true }
                try? await Task.sleep(nanoseconds: 160_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.45)) {
                    phase = false
                }
            }
    }
}
