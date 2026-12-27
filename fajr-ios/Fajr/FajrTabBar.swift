import SwiftUI

// Fajr custom bar — explicit user request from the approved preview
// (fjr-m-yn-lbr-ljdyd) and his video: floating transparent glass
// capsule over the content, sliding grey oval lens, living icons
// that animate once on selection, orange only on the selected tab.
// No opaque layer over or under the glass; content shows through.

struct FajrTabBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme

    private let items: [(key: String, icon: String)] = [
        ("home", "sunrise.fill"),
        ("times", "clock.fill"),
        ("mushaf", "book.fill"),
        ("adhkar", "hands.sparkles.fill"),
        ("settings", "gearshape.fill")
    ]
    private let orange = Color(red: 0.95, green: 0.55, blue: 0.24)

    var body: some View {
        GeometryReader { geo in
            let itemWidth = geo.size.width / CGFloat(items.count)
            ZStack(alignment: .leading) {
                // Sliding grey oval lens (RTL: tab 0 sits at the right).
                Capsule()
                    .fill(Color.gray.opacity(scheme == .dark ? 0.34 : 0.20))
                    .frame(width: itemWidth - 10, height: 54)
                    .offset(x: CGFloat(items.count - 1 - store.tab) * itemWidth + 5)
                    .animation(store.motionActive && store.mBar
                               ? .spring(response: 0.42 * store.speedFactor,
                                         dampingFraction: 0.82)
                               : nil,
                               value: store.tab)
                HStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        Button {
                            if store.tab != index {
                                withAnimation(store.motionActive && store.mBar
                                              ? .spring(response: 0.42 * store.speedFactor,
                                                        dampingFraction: 0.82)
                                              : nil) {
                                    store.tab = index
                                }
                            }
                        } label: {
                            VStack(spacing: 3) {
                                AnimatedTabIcon(icon: item.icon, index: index,
                                                selected: store.tab == index,
                                                active: store.motionActive && store.mBar)
                                    .font(.system(size: 21, weight: .semibold))
                                Text(store.t(item.key))
                                    .font(store.font(10.5, .semibold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(store.tab == index
                                             ? orange
                                             : (scheme == .dark
                                                ? Color.white.opacity(0.62)
                                                : Color.black.opacity(0.48)))
                            .frame(width: itemWidth, height: 62)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(store.t(item.key))
                        .accessibilityAddTraits(store.tab == index ? .isSelected : [])
                    }
                }
            }
            .frame(height: 68)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().stroke(
                        Color.white.opacity(scheme == .dark ? 0.22 : 0.55),
                        lineWidth: 1))
                    .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.14),
                            radius: 18, y: 8)
            )
        }
        .frame(height: 68)
        .padding(.horizontal, 18)
    }
}

/// One-shot living icon motion on selection, then it stops:
/// home sun rises, clock hand turns, mushaf ribbon flips,
/// adhkar hands sparkle, settings gear rotates.
struct AnimatedTabIcon: View {
    let icon: String
    let index: Int
    let selected: Bool
    let active: Bool
    @State private var phase = false

    var body: some View {
        Image(systemName: icon)
            .scaleEffect(phase && active ? scale : 1)
            .rotationEffect(.degrees(phase && active ? rotation : 0))
            .offset(y: phase && active ? offsetY : 0)
            .animation(active
                       ? .spring(response: 0.38, dampingFraction: 0.55)
                       : nil,
                       value: phase)
            .onChange(of: selected) { isSelected in
                guard isSelected, active else { return }
                phase = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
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
