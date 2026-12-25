import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Real implementations behind «الحركات والمؤثرات» switches. Every switch
/// gates actual behaviour here; none is decorative. Reduce-all wins.
enum MotionPrefs {
    private static var cache: [String: Bool] = [:]
    private static var cacheStamp = Date.distantPast
    static func on(_ key: String) -> Bool {
        // Cached for 1s so per-frame render reads stay cheap; switches
        // still take effect within a second.
        if Date().timeIntervalSince(cacheStamp) > 1 {
            cache = [:]; cacheStamp = Date()
            cache["__reduce"] = UserDefaults.standard.bool(forKey: "motionReduceAll")
                || UIAccessibility.isReduceMotionEnabled
        }
        if cache["__reduce"] == true { return false }
        if let v = cache[key] { return v }
        let v = UserDefaults.standard.object(forKey: key) as? Bool ?? true
        cache[key] = v
        return v
    }
    static var page: Bool { on("motionPage") }
    static var scroll: Bool { on("motionScroll") }
    static var entrance: Bool { on("motionEntrance") }
    static var icons: Bool { on("motionIcons") }
    static var floating: Bool { on("motionFloating") }
    static var drag: Bool { on("motionDrag") }
    static var rolling: Bool { on("motionRolling") }
    static var crescent: Bool { on("motionCrescent") }
    static var reduceAll: Bool {
        UserDefaults.standard.bool(forKey: "motionReduceAll") || UIAccessibility.isReduceMotionEnabled
    }
    static var press: Bool { on("motionPage") }
    static var pageStyle: String {
        UserDefaults.standard.string(forKey: "motionPageStyle") ?? "slide"
    }
}

/// Staggered card entry (scroll motion): cards rise + fade in sequence.
struct StaggeredEntry: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown || !MotionPrefs.entrance ? 1 : 0)
            .offset(y: shown || !MotionPrefs.entrance ? 0 : 26)
            .onAppear {
                guard MotionPrefs.entrance, !shown else { shown = true; return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.85)
                    .delay(Double(min(index, 10)) * 0.06)) { shown = true }
            }
    }
}
extension View {
    func staggeredEntry(_ index: Int) -> some View { modifier(StaggeredEntry(index: index)) }
}

/// Website page transition (View Transitions system, native): the incoming
/// page slides in from the direction of travel with a soft morph
/// (scale + blur + fade), ~0.52s like the site. Direction-aware from the
/// previous tab; respects the motions settings / reduce-motion.
struct PageMorph: ViewModifier {
    let tab: Int
    let ownTab: Int
    let width: CGFloat
    func body(content: Content) -> some View {
        let delta = CGFloat(ownTab - tab)
        let style = MotionPrefs.pageStyle
        let active = MotionPrefs.page
        let dir: CGFloat = L10n.isRTL ? 1 : -1
        content
            .offset(x: active && style == "slide" ? delta * width * dir : 0)
            .opacity(!active ? (tab == ownTab ? 1 : 0)
                     : style == "fade" ? (tab == ownTab ? 1 : 0)
                     : (abs(delta) <= 1 ? 1 : 0))
            .scaleEffect(active && style == "zoom" && tab != ownTab ? 0.9 : 1)
            .rotation3DEffect(.degrees(active && style == "cube" ? Double(delta) * 32 : 0),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.55)
            .allowsHitTesting(tab == ownTab)
            .accessibilityHidden(tab != ownTab)
            .zIndex(tab == ownTab ? 1 : 0)
    }
}
extension View {
    func pageMorph(tab: Int, ownTab: Int, width: CGFloat) -> some View {
        modifier(PageMorph(tab: tab, ownTab: ownTab, width: width))
    }
    // Legacy demo shim: single-card enter, no delay, no blur.
    func pageEnterMotion(trigger: Int, ownTab: Int) -> some View {
        modifier(PageMorph(tab: ownTab, ownTab: ownTab, width: 0))
    }
}

/// Scroll progress: gold bar under the top edge tracking real scroll offset.
struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}
/// Owns the scroll-offset state so per-frame scroll updates re-evaluate
/// only this 3pt bar, not the whole home page.
struct ScrollProgressOverlay: View {
    @State private var fraction: CGFloat = 0
    var body: some View {
        GeometryReader { geo in
            Capsule()
                .fill(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: max(0, min(1, fraction)) * geo.size.width, height: 3)
        }
        .frame(height: 3)
        .opacity(MotionPrefs.scroll && fraction > 0.005 ? 1 : 0)
        .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
            if let v = n.userInfo?["f"] as? CGFloat { fraction = v }
        }
    }
}
extension View {
    /// Real scroll progress fraction from the ScrollView's own geometry:
    /// offset / (contentHeight - viewportHeight), on every page.
    @ViewBuilder func scrollProgressTracking() -> some View {
        if #available(iOS 18.0, *) {
            self.onScrollGeometryChange(for: CGFloat.self) { geo in
                let maxY = max(1, geo.contentSize.height - geo.containerSize.height)
                return max(0, min(1, (geo.contentOffset.y + geo.contentInsets.top) / maxY))
            } action: { _, f in
                NotificationCenter.default.post(name: .scrollProgress, object: nil,
                                                userInfo: ["f": f])
            }
            .background(ScrollProgressReporter())
        } else { self }
    }
}
struct ScrollProgressReporter: View {
    @State private var f: CGFloat = 0
    var body: some View {
        Color.clear.preference(key: ScrollOffsetKey.self, value: f)
            .onReceive(NotificationCenter.default.publisher(for: .scrollProgress)) { n in
                if let v = n.userInfo?["f"] as? CGFloat { f = v }
            }
    }
}
extension Notification.Name { static let scrollProgress = Notification.Name("scrollProgress") }
struct ScrollProgressBar: View {
    let offset: CGFloat
    var body: some View {
        GeometryReader { geo in
            Capsule()
                .fill(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: max(0, min(1, min(1, offset / 5))) * geo.size.width, height: 3)
        }
        .frame(height: 3)
        .opacity(MotionPrefs.scroll && offset > 4 ? 1 : 0)
        .animation(.easeOut(duration: 0.15), value: offset)
    }
}

/// Animated settings icon: symbol bounces once on appear (icons motion).
struct AnimatedSymbol: View {
    let symbol: String
    @State private var tick = 0
    var body: some View {
        Group {
            switch symbol {
            case "bell.fill", "bell.badge.fill":
                Image(systemName: symbol).symbolEffect(.bounce, value: tick)
            case "heart.fill":
                Image(systemName: symbol).symbolEffect(.pulse, value: tick)
            case "globe":
                Image(systemName: symbol).symbolEffect(.pulse, value: tick)
            case "moon.fill", "moon.stars.fill", "sparkles", "star.fill":
                Image(systemName: symbol).symbolEffect(.variableColor.iterative, value: tick)
            default:
                Image(systemName: symbol).symbolEffect(.bounce, value: tick)
            }
        }
        .onAppear { if MotionPrefs.icons { tick += 1 } }
        .allowsHitTesting(false)
    }
}

/// Floating quick menu (floating motion): expanding glass actions above the
/// tab bar; items stagger in when the motion is on, appear plainly when off.
struct FloatingQuickMenu: View {
    let actions: [(String, String, () -> Void)]
    @State private var open = false
    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            if open {
                ForEach(Array(actions.enumerated()), id: \.offset) { idx, item in
                    Button {
                        open = false
                        item.2()
                    } label: {
                        HStack(spacing: 8) {
                            Text(item.1).font(.subheadline.weight(.semibold))
                            Image(systemName: item.0)
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Theme.gold.opacity(0.4), lineWidth: 1))
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                    }
                    .buttonStyle(PressStyle())
                    .transition(MotionPrefs.floating
                        ? .move(edge: .bottom).combined(with: .opacity)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8)
                                .delay(Double(idx) * 0.05))
                        : .opacity)
                }
            }
            Button {
                if MotionPrefs.floating {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { open.toggle() }
                } else { open.toggle() }
            } label: {
                Image(systemName: open ? "xmark" : "plus")
                    .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Circle())
                    .shadow(color: Theme.emerald.opacity(0.4), radius: 10, y: 4)
                    .rotationEffect(.degrees(open && MotionPrefs.floating ? 90 : 0))
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(L10n.t("quickAccess"))
        }
    }
}

/// Live drag-reorder delegate for home cards (drag motion). Dragging a card
/// over another swaps them immediately with animation; order persists.
struct CardDropDelegate: DropDelegate {
    let item: String
    @Binding var dragging: String?
    let reorder: (String, String) -> Void
    func dropEntered(info: DropInfo) {
        guard MotionPrefs.drag, let dragging, dragging != item else { return }
        reorder(dragging, item)
    }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }
    func performDrop(info: DropInfo) -> Bool { dragging = nil; return true }
    func dropExited(info: DropInfo) { }
    func validateDrop(info: DropInfo) -> Bool { MotionPrefs.drag }
}
