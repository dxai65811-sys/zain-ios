import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Real implementations behind «الحركات والمؤثرات» switches. Every switch
/// gates actual behaviour here; none is decorative. Reduce-all wins.
enum MotionPrefs {
    static func on(_ key: String) -> Bool {
        if UserDefaults.standard.bool(forKey: "motionReduceAll") || UIAccessibility.isReduceMotionEnabled { return false }
        return UserDefaults.standard.object(forKey: key) as? Bool ?? true
    }
    static var page: Bool { on("motionPage") }
    static var scroll: Bool { on("motionScroll") }
    static var entrance: Bool { on("motionEntrance") }
    static var icons: Bool { on("motionIcons") }
    static var floating: Bool { on("motionFloating") }
    static var drag: Bool { on("motionDrag") }
    static var rolling: Bool { on("motionRolling") }
    static var crescent: Bool { on("motionCrescent") }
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
struct PageEnterMotion: ViewModifier {
    let trigger: Int
    let ownTab: Int
    @State private var entered = false
    @State private var direction: CGFloat = 1
    @State private var lastTrigger: Int? = nil
    func body(content: Content) -> some View {
        content
            .opacity(entered || !MotionPrefs.page ? 1 : 0)
            .offset(x: entered || !MotionPrefs.page || MotionPrefs.pageStyle != "slide"
                    ? 0 : direction * 120)
            .scaleEffect(entered || !MotionPrefs.page ? 1
                         : (MotionPrefs.pageStyle == "zoom" ? 0.92 : 0.96))
            .blur(radius: entered || !MotionPrefs.page ? 0 : 2)
            .rotation3DEffect(.degrees(entered || !MotionPrefs.page || MotionPrefs.pageStyle != "cube" ? 0 : 14),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .onAppear { animateIn() }
            .onChange(of: trigger) { old, new in
                if new == ownTab {
                    // RTL bar: higher tab sits further left, so the page
                    // enters from the left when moving forward.
                    direction = new >= old ? -1 : 1
                    entered = false
                    animateIn()
                }
                lastTrigger = new
            }
    }
    private func animateIn() {
        guard MotionPrefs.page else { entered = true; return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.88)) { entered = true }
        }
    }
}
extension View {
    func pageEnterMotion(trigger: Int, ownTab: Int) -> some View {
        modifier(PageEnterMotion(trigger: trigger, ownTab: ownTab))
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
    @State private var offset: CGFloat = 0
    var body: some View {
        ScrollProgressBar(offset: offset)
            .onPreferenceChange(ScrollOffsetKey.self) { offset = $0 }
    }
}
struct ScrollProgressBar: View {
    let offset: CGFloat
    var body: some View {
        GeometryReader { geo in
            Capsule()
                .fill(LinearGradient(colors: [Theme.emerald, Theme.gold],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: max(0, min(1, offset / 1400)) * geo.size.width, height: 3)
        }
        .frame(height: 3)
        .opacity(MotionPrefs.scroll && offset > 4 ? 1 : 0)
        .animation(.easeOut(duration: 0.15), value: offset)
    }
}

/// Animated settings icon: symbol bounces once on appear (icons motion).
struct AnimatedSymbol: View {
    let symbol: String
    @State private var bounce = 0
    var body: some View {
        Image(systemName: symbol)
            .symbolEffect(.bounce, value: bounce)
            .onAppear {
                if MotionPrefs.icons {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { bounce += 1 }
                }
            }
            .onTapGesture { if MotionPrefs.icons { bounce += 1 } }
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
