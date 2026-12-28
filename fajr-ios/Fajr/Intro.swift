import SwiftUI

/// Intro «حروف الفجر» (preview scene 3): the name arrives in three
/// vertical slices from different directions, a light sweep crosses
/// it, then the underline and tagline settle. Timings and order are
/// the website's: slices at 0 / 0.12 / 0.24s (0.75s back.out(1.7)),
/// sweep at 0.7s (0.8s), underline at 0.85s, tagline at 1.05s,
/// then a short hold. Tap skips; a hard timeout always finishes.
struct FajrIntroView: View {
    @EnvironmentObject var store: Store
    let onFinish: () -> Void

    @State private var assembled = false
    @State private var swept = false
    @State private var underlined = false
    @State private var tagged = false
    @State private var finished = false
    @State private var timeoutTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            RadialGradient(colors: [DS.green700, hexColor(0x04160F)],
                           center: UnitPoint(x: 0.5, y: 0.42),
                           startRadius: 40, endRadius: 520)
                .ignoresSafeArea()
            stars
            VStack(spacing: 0) {
                slicedWord
                underline
                Text(store.tr("رفيقك من الفجر إلى العشاء"))
                    .font(store.font(15, .medium))
                    .foregroundColor(hexColor(0xCFE3D6))
                    .padding(.top, 16)
                    .opacity(tagged ? 1 : 0)
                    .offset(y: tagged ? 0 : 16)
            }
            .padding(.horizontal, 30)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityLabel(store.tr("فجر"))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(store.tr("اضغط للتخطي"))
        .onAppear { play() }
        .onDisappear { timeoutTask?.cancel() }
    }

    private var stars: some View {
        GeometryReader { geo in
            let points: [(CGFloat, CGFloat, CGFloat, Bool)] = [
                (0.12, 0.14, 3.2, false), (0.28, 0.08, 2.6, true),
                (0.46, 0.18, 3.6, false), (0.63, 0.09, 2.4, false),
                (0.79, 0.16, 3.2, true), (0.90, 0.07, 2.6, false),
                (0.36, 0.27, 2.4, false), (0.71, 0.29, 2.8, true)
            ]
            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                Circle()
                    .fill(point.3 ? hexColor(0xFBE3AE) : Color.white)
                    .frame(width: point.2, height: point.2)
                    .position(x: geo.size.width * point.0,
                              y: geo.size.height * point.1)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var slicedWord: some View {
        ZStack {
            slice(offset: CGSize(width: 130, height: -44), rotation: 9,
                  delay: 0, maskX: 100)
            slice(offset: CGSize(width: 0, height: -105), rotation: 0,
                  delay: 0.12, maskX: 0)
            slice(offset: CGSize(width: -130, height: 44), rotation: -9,
                  delay: 0.24, maskX: -100)
            sweep
        }
        .frame(width: 300, height: 190)
        .clipped()
    }

    private func slice(offset: CGSize, rotation: Double,
                       delay: Double, maskX: CGFloat) -> some View {
        Text("فجر")
            .font(.system(size: 128, weight: .bold, design: .serif))
            .foregroundColor(.white)
            .shadow(color: DS.amber.opacity(0.4), radius: 22, y: 10)
            .frame(width: 300, height: 190)
            .mask(Rectangle().frame(width: 100, height: 190).offset(x: maskX))
            .offset(x: assembled ? 0 : offset.width,
                    y: assembled ? 0 : offset.height)
            .rotationEffect(.degrees(assembled ? 0 : rotation))
            .opacity(assembled ? 1 : 0)
            .animation(store.motionActive
                       ? .spring(response: 0.75, dampingFraction: 0.62)
                            .delay(delay * store.speedFactor)
                       : nil,
                       value: assembled)
    }

    private var sweep: some View {
        Rectangle()
            .fill(LinearGradient(
                colors: [.clear, hexColor(0xFBE3AE).opacity(0.55), .clear],
                startPoint: .leading, endPoint: .trailing))
            .frame(width: 132, height: 230)
            .rotationEffect(.degrees(16))
            .offset(x: swept ? 230 : -190)
            .opacity(swept ? 1 : 0)
            .animation(store.motionActive
                       ? .easeInOut(duration: 0.8 * store.speedFactor)
                            .delay(0.7 * store.speedFactor)
                       : nil,
                       value: swept)
            .allowsHitTesting(false)
    }

    private var underline: some View {
        Capsule()
            .fill(LinearGradient(colors: [.clear, DS.amberLight, .clear],
                                 startPoint: .leading, endPoint: .trailing))
            .frame(width: 150, height: 5)
            .padding(.top, 6)
            .scaleEffect(x: underlined ? 1 : 0, y: 1)
            .opacity(underlined ? 1 : 0)
            .animation(store.motionActive
                       ? .easeOut(duration: 0.55 * store.speedFactor)
                            .delay(0.85 * store.speedFactor)
                       : nil,
                       value: underlined)
    }

    private func play() {
        guard store.motionActive else {
            assembled = true; swept = true; underlined = true; tagged = true
            timeoutTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 450_000_000)
                finish()
            }
            return
        }
        // One state flip drives every part; each part carries its own
        // website delay, so the order survives any frame rate.
        DispatchQueue.main.async {
            assembled = true
            swept = true
            underlined = true
            withAnimation(.easeOut(duration: 0.5 * store.speedFactor)
                .delay(1.05 * store.speedFactor)) { tagged = true }
        }
        timeoutTask = Task { @MainActor in
            // Scene ends near 1.95s at normal speed; the cap is a
            // guard, never the normal path.
            let cap = UInt64(2_600_000_000 * store.speedFactor)
            try? await Task.sleep(nanoseconds: cap)
            finish()
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        timeoutTask?.cancel()
        onFinish()
    }
}
