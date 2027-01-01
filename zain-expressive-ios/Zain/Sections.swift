import SwiftUI
import UIKit

// Zain 4.0 — Adhkar / Tasbeeh / Times+Qibla (same preview system as Home).

// MARK: - Adhkar
struct AdhkarView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var showResetConfirm = false
    @State private var currentIdx = 0
    @State private var advanceGeneration = 0

    private let cats: [(String, String)] = [
        ("الصباح", "sun.max.fill"), ("المساء", "moon.fill"),
        ("بعد الصلاة", "sparkles"), ("الأدعية", "heart.fill")
    ]

    var items: [DhikrItem] {
        switch store.adhkarCat {
        case 1: return AdhkarData.evening
        case 2: return AdhkarData.afterPrayer
        case 3: return AdhkarData.duas
        default: return AdhkarData.morning
        }
    }
    var current: [Int] {
        items.indices.map { store.adhkarCount(cat: store.adhkarCat, index: $0) }
    }
    /// Equal weight per dhikr inside the category too.
    var progress: Double { progressFor(cat: store.adhkarCat) }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("حصنك اليومي").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("الأذكار").zFont(32, .heavy).foregroundColor(pal.ink)
                Text(store.adhkarCat == 2
                     ? "أذكار بعد كل صلاة — خلّصها واضغط «إعادة من جديد» بعد الصلاة اللي بعدها. مختارات موثقة من حصن المسلم."
                     : "مختارات موثقة من حصن المسلم. اضغط على الذكر مع كل مرة تقوله، والعدد هيقل لحد ما يخلص.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)
            catTabs(pal).blurFade(1)
            currentCard(pal).blurFade(2)
            bentoRow(pal).blurFade(3)
            tasbeehMini(pal).blurFade(4)
            SectionTitle(title: "كل الأذكار", action: "إعادة من جديد") {
                showResetConfirm = true
            }.blurFade(5)
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                dhikrRow(pal, idx: idx, item: item).blurFade(idx + 6)
            }
        }
        .onAppear { currentIdx = firstUnfinished(cat: store.adhkarCat) }
        .onChange(of: store.adhkarCat) { _, cat in
            // Category can change from Home, a feature tile or a
            // notification: always land on its first unfinished dhikr.
            advanceGeneration += 1
            currentIdx = firstUnfinished(cat: cat)
        }
        .confirmationDialog("إعادة أذكار \(cats[min(max(store.adhkarCat, 0), 3)].0) من جديد؟",
                            isPresented: $showResetConfirm,
                            titleVisibility: .visible) {
            Button("إعادة من جديد", role: .destructive) {
                advanceGeneration += 1
                withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                    store.resetAdhkar(cat: store.adhkarCat)
                    currentIdx = 0
                }
            }
            Button("إلغاء", role: .cancel) {}
        } message: {
            Text("عدّات القسم ده هترجع صفر.")
        }
    }

    func catTabs(_ pal: Palette) -> some View {
        // Fixed budget like the nav bar: selected tab expands with
        // its label, the rest stay icon-only, total never overflows
        // a 320pt screen or large Dynamic Type.
        GeometryReader { geo in
            let inactive: CGFloat = 48
            let selectedWidth = max(geo.size.width - inactive * 3 - 24, 96)
            HStack(spacing: 8) {
                ForEach(Array(cats.enumerated()), id: \.offset) { idx, cat in
                    let selected = store.adhkarCat == idx
                    Button {
                        store.haptic()
                        advanceGeneration += 1
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                            store.adhkarCat = idx
                            currentIdx = firstUnfinished(cat: idx)
                        }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: cat.1)
                                .font(.system(size: 18, weight: .bold))
                            if selected {
                                Text(cat.0).zFont(14, .heavy).lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                        }
                        .foregroundColor(selected ? .black : pal.ink)
                        .frame(width: selected ? selectedWidth : inactive,
                               height: 50)
                        .background(Capsule().fill(selected ? store.accent : pal.tile))
                        .overlay(Capsule().stroke(selected ? Color.clear : pal.line,
                                                  lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(Pressable())
                    .accessibilityLabel(cat.0)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
        }
        .frame(height: 50)
    }

    func firstUnfinished(cat: Int) -> Int {
        let list: [DhikrItem]
        switch cat {
        case 1: list = AdhkarData.evening
        case 2: list = AdhkarData.afterPrayer
        case 3: list = AdhkarData.duas
        default: list = AdhkarData.morning
        }
        return list.indices.first {
            store.adhkarCount(cat: cat, index: $0) < list[$0].count
        } ?? 0
    }

    var safeIdx: Int { min(max(currentIdx, 0), max(items.count - 1, 0)) }

    /// Black "current dhikr" card with the big lime circular counter
    /// from the preview: tap the circle to count, it advances to the
    /// next unfinished dhikr by itself.
    func currentCard(_ pal: Palette) -> some View {
        let idx = safeIdx
        let item = items[idx]
        let done = current[idx]
        let remaining = max(item.count - done, 0)
        let fraction = min(Double(done) / Double(max(item.count, 1)), 1)
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("الذكر الحالي").zFont(13, .heavy).foregroundColor(store.accent)
                Spacer()
                Text("\(arNum(idx + 1)) من \(arNum(items.count))")
                    .zFont(12, .bold).foregroundColor(.white.opacity(0.55))
            }
            Text(item.text)
                .font(.system(size: 21 * store.fontScale, weight: .semibold, design: .serif))
                .foregroundColor(.white).lineSpacing(7)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                Button { tapCurrent() } label: {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.16), lineWidth: 10)
                        Circle().trim(from: 0, to: fraction)
                            .stroke(store.accent,
                                    style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text(remaining == 0 ? "✓" : arNum(remaining))
                                .font(.system(size: 34, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                            Text(remaining == 0 ? "تم" : "متبقّي")
                                .zFont(11, .bold).foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .frame(width: 106, height: 106)
                    .contentShape(Circle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel(remaining == 0 ? "الذكر مكتمل" : "عدّ الذكر، متبقّي \(remaining)")
                VStack(alignment: .leading, spacing: 10) {
                    Text(item.source).zFont(12, .bold)
                        .foregroundColor(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        if done > 0 {
                            Button {
                                store.haptic()
                                store.setAdhkarCount(cat: store.adhkarCat, index: idx,
                                                     value: done - 1)
                            } label: {
                                Label("تراجع", systemImage: "arrow.uturn.backward")
                                    .zFont(12.5, .heavy).foregroundColor(.white)
                                    .padding(.horizontal, 11).padding(.vertical, 8)
                                    .background(Capsule().fill(Color.white.opacity(0.14)))
                            }
                            .buttonStyle(Pressable())
                        }
                        Button {
                            UIPasteboard.general.string = item.text
                            store.haptic()
                            store.showToast("اتنسخ الذكر")
                        } label: {
                            Label("نسخ", systemImage: "doc.on.doc")
                                .zFont(12.5, .heavy).foregroundColor(.white)
                                .padding(.horizontal, 11).padding(.vertical, 8)
                                .background(Capsule().fill(Color.white.opacity(0.14)))
                        }
                        .buttonStyle(Pressable())
                    }
                    Button {
                        store.haptic()
                        advanceGeneration += 1
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                            currentIdx = (idx + 1) % max(items.count, 1)
                        }
                    } label: {
                        Label("الذكر اللي بعده", systemImage: "chevron.left")
                            .zFont(12.5, .heavy).foregroundColor(.black)
                            .padding(.horizontal, 11).padding(.vertical, 8)
                            .background(Capsule().fill(store.accent))
                    }
                    .buttonStyle(Pressable())
                }
                Spacer(minLength: 0)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
        .animation(store.motionOn ? .spring(response: 0.35, dampingFraction: 0.8) : nil,
                   value: done)
    }

    func tapCurrent() {
        let cat = store.adhkarCat
        let idx = safeIdx
        let item = items[idx]
        let done = current[idx]
        guard done < item.count else {
            withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                currentIdx = firstUnfinished(cat: store.adhkarCat)
            }
            return
        }
        store.haptic()
        let next = done + 1
        withAnimation(store.motionOn ? .spring(response: 0.35, dampingFraction: 0.8) : nil) {
            store.setAdhkarCount(cat: cat, index: idx, value: next)
        }
        if next >= item.count {
            store.haptic(.medium)
            let after = items.indices.first {
                $0 != idx && store.adhkarCount(cat: cat, index: $0) < items[$0].count
            }
            if let after {
                let generation = advanceGeneration
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    // Only advance if nothing else moved meanwhile:
                    // no category switch, reset or manual row tap.
                    guard generation == advanceGeneration,
                          store.adhkarCat == cat, currentIdx == idx else { return }
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        currentIdx = after
                    }
                }
            } else {
                store.showToast("أتممت أذكار \(cats[min(max(store.adhkarCat, 0), 3)].0) كلها — تقبل الله")
            }
        }
    }

    /// Bento: today's achievement (all four categories, equal
    /// weight) with an animated percent, beside this category.
    func bentoRow(_ pal: Palette) -> some View {
        let today = (0..<4).reduce(0.0) { $0 + progressFor(cat: $1) } / 4
        let doneCount = items.indices.filter { current[$0] >= items[$0].count }.count
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("إنجاز اليوم").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("\(arNum(Int((today * 100).rounded())))٪")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundColor(pal.ink)
                    .contentTransition(.numericText())
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(pal.bg)
                        Capsule().fill(store.accent).frame(width: geo.size.width * today)
                    }
                }
                .frame(height: 8)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            VStack(alignment: .leading, spacing: 6) {
                Text("أذكار \(cats[min(max(store.adhkarCat, 0), 3)].0)")
                    .zFont(13, .heavy).foregroundColor(pal.muted)
                Text("\(arNum(doneCount)) من \(arNum(items.count))")
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundColor(pal.ink)
                    .contentTransition(.numericText())
                Text(progress >= 1 ? "أتممتها كلها، تقبل الله"
                     : progress == 0 ? "لسه ما بدأتش — يلا بينا" : "كمّل، انت في الطريق")
                    .zFont(12.5, .semibold).foregroundColor(pal.muted)
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
        }
        .animation(store.motionOn ? .spring(response: 0.45, dampingFraction: 0.85) : nil,
                   value: today)
    }

    /// Inline tasbeeh from the preview: progress circle, phrase
    /// switcher and 33/100/500 targets, sharing the saved count.
    func tasbeehMini(_ pal: Palette) -> some View {
        let target = min(max(store.tasbeehTarget, 1), 10000)
        let phrase = AdhkarData.phrases[min(max(store.tasbeehPhrase, 0),
                                             AdhkarData.phrases.count - 1)]
        let fraction = min(Double(store.tasbeehCount) / Double(target), 1)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("السبحة").zFont(16, .heavy).foregroundColor(pal.ink)
                Spacer()
                Button {
                    store.haptic()
                    store.showTasbeeh = true
                } label: {
                    Label("افتح السبحة", systemImage: "arrow.up.left")
                        .zFont(12.5, .heavy).foregroundColor(pal.muted)
                }
                .buttonStyle(Pressable())
            }
            HStack(spacing: 14) {
                Button { tapTasbeehMini(target: target, phrase: phrase) } label: {
                    ZStack {
                        Circle().stroke(pal.bg, lineWidth: 9)
                        Circle().trim(from: 0, to: fraction)
                            .stroke(store.accent,
                                    style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text(arNum(store.tasbeehCount))
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundColor(pal.ink)
                            Text("من \(arNum(target))").zFont(11, .bold)
                                .foregroundColor(pal.muted)
                        }
                    }
                    .frame(width: 96, height: 96)
                    .contentShape(Circle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("عدّ التسبيح، \(store.tasbeehCount) من \(target)")
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        store.haptic()
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                            store.tasbeehPhrase =
                                (store.tasbeehPhrase + 1) % AdhkarData.phrases.count
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(phrase)
                                .font(.system(size: 17, weight: .bold, design: .serif))
                                .foregroundColor(pal.ink).lineLimit(1).minimumScaleFactor(0.8)
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(pal.muted)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Capsule().fill(pal.bg))
                    }
                    .buttonStyle(Pressable())
                    .accessibilityLabel("تغيير ذكر السبحة")
                    HStack(spacing: 8) {
                        ForEach([33, 100, 500], id: \.self) { t in
                            let selected = store.tasbeehTarget == t
                            Button {
                                store.haptic()
                                withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                                    store.tasbeehTarget = t
                                    if store.tasbeehCount >= t {
                                        store.tasbeehRounds += store.tasbeehCount / t
                                        store.tasbeehCount = store.tasbeehCount % t
                                    }
                                }
                            } label: {
                                Text(arNum(t)).zFont(14, .heavy)
                                    .foregroundColor(selected ? .black : pal.ink)
                                    .padding(.horizontal, 13).padding(.vertical, 9)
                                    .background(Capsule().fill(selected ? store.accent : pal.bg))
                            }
                            .buttonStyle(Pressable())
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
        .animation(store.motionOn ? .spring(response: 0.35, dampingFraction: 0.8) : nil,
                   value: store.tasbeehCount)
    }

    func tapTasbeehMini(target: Int, phrase: String) {
        store.haptic()
        store.rolloverIfNeeded()
        withAnimation(store.motionOn ? .spring(response: 0.3, dampingFraction: 0.65) : nil) {
            store.tasbeehCount += 1
        }
        store.tasbeehTotal += 1
        if store.tasbeehCount >= target {
            store.tasbeehRounds += 1
            store.haptic(.heavy)
            store.showToast("أتممت جولة كاملة من \(phrase)")
            store.tasbeehCount = 0
        }
    }

    func progressFor(cat: Int) -> Double {
        let list: [DhikrItem]
        switch cat {
        case 1: list = AdhkarData.evening
        case 2: list = AdhkarData.afterPrayer
        case 3: list = AdhkarData.duas
        default: list = AdhkarData.morning
        }
        guard !list.isEmpty else { return 0 }
        let sum = list.indices.reduce(0.0) {
            $0 + min(Double(store.adhkarCount(cat: cat, index: $1)) / Double(max(list[$1].count, 1)), 1)
        }
        return sum / Double(list.count)
    }

    func dhikrRow(_ pal: Palette, idx: Int, item: DhikrItem) -> some View {
        let doneCount = current[idx]
        let remaining = max(item.count - doneCount, 0)
        let finished = remaining == 0
        let isCurrent = idx == safeIdx
        return Button {
            store.haptic()
            advanceGeneration += 1
            withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                currentIdx = idx
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(item.text)
                            .font(.system(size: 16.5 * store.fontScale, weight: .semibold, design: .serif))
                            .foregroundColor(finished ? pal.muted : pal.ink)
                            .multilineTextAlignment(.leading).lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(item.source).zFont(11, .bold).foregroundColor(pal.muted)
                    }
                    Spacer(minLength: 0)
                    ZStack {
                        Circle().fill(finished ? store.accent
                                      : isCurrent ? pal.card : pal.bg)
                            .frame(width: 50, height: 50)
                        if finished {
                            Image(systemName: "checkmark")
                                .font(.system(size: 18, weight: .heavy)).foregroundColor(.black)
                        } else {
                            VStack(spacing: 0) {
                                Text(arNum(remaining)).zFont(16, .heavy)
                                    .foregroundColor(isCurrent ? .white : pal.ink)
                                Text("متبقّي").zFont(8.5, .bold)
                                    .foregroundColor(isCurrent ? .white.opacity(0.6) : pal.muted)
                            }
                        }
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(pal.bg)
                        Capsule().fill(store.accent)
                            .frame(width: geo.size.width
                                   * min(Double(doneCount) / Double(max(item.count, 1)), 1))
                    }
                }
                .frame(height: 6)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(pal.tile))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isCurrent ? store.accent : pal.line, lineWidth: isCurrent ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(finished ? "ذكر مكتمل" : "اختيار الذكر، متبقّي \(remaining)")
        .accessibilityAddTraits(isCurrent ? [.isSelected] : [])
    }
}

// MARK: - Tasbeeh
struct TasbeehView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var bursting = false
    @State private var showCustomTarget = false
    @State private var customTarget = 33
    var count: Int { store.tasbeehCount }
    var safeTarget: Int { min(max(store.tasbeehTarget, 1), 10000) }
    @State private var burstProgress = 0.0

    var phrase: String {
        AdhkarData.phrases[min(max(store.tasbeehPhrase, 0), AdhkarData.phrases.count - 1)]
    }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("ذكر لا ينقطع").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("السبحة").zFont(32, .heavy).foregroundColor(pal.ink)
                Text("اختر الذكر والهدف، واضغط على الدايرة الكبيرة.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)
            phrasesRow(pal).blurFade(1)
            bigCircle(pal).blurFade(2)
            targetsRow(pal).blurFade(3)
            statsRow(pal).blurFade(4)
        }
    }

    func phrasesRow(_ pal: Palette) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(AdhkarData.phrases.enumerated()), id: \.offset) { idx, p in
                    let selected = store.tasbeehPhrase == idx
                    Button {
                        store.haptic()
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                            store.tasbeehPhrase = idx
                            // Switching phrase keeps your current count.
                        }
                    } label: {
                        Text(p).zFont(15, .bold)
                            .foregroundColor(selected ? .black : pal.ink)
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(Capsule().fill(selected ? store.accent : pal.tile))
                    }
                    .buttonStyle(Pressable())
                }
            }
            .padding(.vertical, 2)
        }
    }

    func bigCircle(_ pal: Palette) -> some View {
        let fraction = Double(count) / Double(safeTarget)
        return GeometryReader { geo in
            let diameter = min(geo.size.width, 300)
            let scale = diameter / 300
            HStack {
            Spacer()
            ZStack {
                if bursting && store.motionFull && !UIAccessibility.isReduceMotionEnabled {
                    ForEach(0..<18, id: \.self) { i in
                        let radius = (112 + 28 * burstProgress) * scale
                        Circle()
                            .fill(i % 3 == 0 ? store.accent
                                  : (i % 3 == 1 ? hexColor(0xFF8A3D) : hexColor(0x93C5FD)))
                            .frame(width: 9, height: 9)
                            .offset(x: cos(Double(i) * .pi / 9) * radius,
                                    y: sin(Double(i) * .pi / 9) * radius)
                            .opacity(1 - burstProgress)
                    }
                }
                Circle().stroke(pal.line, lineWidth: 14 * scale).frame(width: diameter, height: diameter)
                Circle()
                    .trim(from: 0, to: min(fraction, 1))
                    .stroke(store.accent, style: StrokeStyle(lineWidth: 14 * scale, lineCap: .round))
                    .frame(width: diameter, height: diameter)
                    .rotationEffect(.degrees(-90))
                    .animation(store.motionOn ? .spring(response: 0.35, dampingFraction: 0.8) : nil,
                               value: count)
                Button { tap() } label: {
                    VStack(spacing: 4) {
                        Mascot(color: store.accent, eyeColor: .black, size: 52)
                        Text(phrase)
                            .font(.system(size: 24 * store.fontScale, weight: .bold, design: .serif))
                            .foregroundColor(.white).multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                        Text(arNum(count))
                            .font(.system(size: 60, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("من \(arNum(safeTarget))").zFont(15, .semibold)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .frame(width: 262 * scale, height: 262 * scale)
                    .background(Circle().fill(pal.card))
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("عدّ التسبيح، \(count) من \(safeTarget)")
            }
            Spacer()
            }
        }
        .frame(height: 300)
    }

    func tap() {
        store.haptic()
        store.rolloverIfNeeded()
        withAnimation(store.motionOn ? .spring(response: 0.3, dampingFraction: 0.65) : nil) {
            store.tasbeehCount += 1
        }
        store.tasbeehTotal += 1
        if count >= safeTarget {
            store.tasbeehRounds += 1
            store.haptic(.heavy)
            store.showToast("أتممت جولة كاملة من \(phrase)")
            store.tasbeehCount = 0
            if store.motionFull && !UIAccessibility.isReduceMotionEnabled {
                burstProgress = 0
                bursting = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
                    withAnimation(.easeOut(duration: 0.7)) { burstProgress = 1 }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.78) { bursting = false }
            }
        }
    }

    func targetsRow(_ pal: Palette) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ForEach([33, 99, 100, 500], id: \.self) { target in
                    let selected = store.tasbeehTarget == target
                    Button {
                        store.haptic()
                        withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                            store.tasbeehTarget = target
                            if count >= target {
                                store.tasbeehRounds += count / target
                                store.tasbeehCount = count % target
                            }
                        }
                    } label: {
                        Text("\(target)").zFont(17, .heavy)
                            .foregroundColor(selected ? .black : pal.ink)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(selected ? store.accent : pal.tile))
                    }
                    .buttonStyle(Pressable())
                }
            }
            HStack(spacing: 10) {
                Button {
                    store.haptic()
                    customTarget = store.tasbeehTarget
                    showCustomTarget = true
                } label: {
                    Label("هدف مخصص: \(arNum(safeTarget))", systemImage: "slider.horizontal.3")
                        .zFont(15, .heavy).foregroundColor(pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(pal.tile))
                }
                .buttonStyle(Pressable())
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        store.tasbeehCount = 0
                    }
                } label: {
                    Label("تصفير", systemImage: "arrow.counterclockwise")
                        .zFont(15, .heavy).foregroundColor(pal.ink)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(pal.tile))
                }
                .buttonStyle(Pressable())
            }
        }
        .sheet(isPresented: $showCustomTarget) {
            VStack(spacing: 20) {
                Text("هدف مخصص").zFont(24, .heavy)
                TextField("الهدف", value: $customTarget, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .accessibilityLabel("الهدف المخصص")
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("تم") {
                                UIApplication.shared.sendAction(
                                    #selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil)
                            }
                        }
                    }
                Text("من ١ إلى ١٠٠٠٠")
                    .zFont(13, .semibold).foregroundColor(pal.muted)
                Stepper("الهدف", value: $customTarget, in: 1...10000, step: 10)
                    .labelsHidden()
                HStack(spacing: 10) {
                    ForEach([10, 50, 200, 1000], id: \.self) { value in
                        Button("\(value)") { customTarget = value }
                            .zFont(15, .heavy)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Capsule().fill(pal.tile))
                    }
                }
                Button("حفظ الهدف") {
                    // Clamp before any division: 0 used to crash here.
                    let target = min(max(customTarget, 1), 10000)
                    store.tasbeehTarget = target
                    if count >= target {
                        store.tasbeehRounds += count / target
                        store.tasbeehCount = count % target
                    }
                    showCustomTarget = false
                    store.haptic()
                }
                .zFont(17, .heavy).foregroundColor(.black)
                .frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(Capsule().fill(store.accent))
                .buttonStyle(Pressable())
            }
            .padding(24)
            .environment(\.layoutDirection, .rightToLeft)
            .presentationDetents([.medium])
        }
    }

    func statsRow(_ pal: Palette) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 4) {
                Text(arNum(store.tasbeehTotal)).zFont(26, .heavy).foregroundColor(pal.ink)
                Text("مجموع اليوم").zFont(12, .bold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 18)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            VStack(spacing: 4) {
                Text(arNum(store.tasbeehRounds)).zFont(26, .heavy).foregroundColor(pal.ink)
                Text("جولات كاملة").zFont(12, .bold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 18)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
        }
    }
}

// MARK: - Times + Qibla
struct TimesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @StateObject private var location = LocationHelper()
    @State private var wasAligned = false
    @State private var showCalendar = false

    var effectiveCalculator: PrayerCalculator {
        if store.useCurrentLocation, let coordinate = location.coordinate {
            return PrayerCalculator(latitude: coordinate.latitude,
                                    longitude: coordinate.longitude,
                                    method: store.method, madhab: store.madhab,
                                    timeZone: .current,
                                    minuteAdjustment: store.minuteAdjustment)
        }
        return store.calculator
    }
    var bearing: Double { effectiveCalculator.qiblaBearing }
    var sourceName: String {
        store.useCurrentLocation && location.coordinate != nil ? "موقعك الحالي" : store.cityName
    }
    var heading: Double { location.heading }
    var diff: Double {
        var d = abs(bearing - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d = 360 - d }
        return d
    }
    var aligned: Bool { location.hasHeading && location.authorized && diff < 5
        && location.headingAccuracy >= 0 && location.headingAccuracy <= 15 }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.cityName).zFont(13, .heavy).foregroundColor(pal.muted)
                Text("المواقيت").zFont(32, .heavy).foregroundColor(pal.ink)
                Text("الجرس جنب كل صلاة بيتحكم في تنبيهها لوحده.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)
            heroCard(pal).blurFade(1)
            cityMethodRow(pal).blurFade(2)
            SectionTitle(title: "مواقيت اليوم").blurFade(3)
            timesCard(pal).blurFade(4)
            SectionTitle(title: "القبلة").blurFade(5)
            compass(pal).blurFade(6)
            qiblaInfo(pal).blurFade(7)
            calendarEntry(pal).blurFade(8)
        }
        .onAppear { if store.tab == 3 { location.startHeading() } }
        .onChange(of: store.tab) { _, tab in
            if tab == 3 { location.startHeading() } else { location.stopHeading() }
        }
        .onChange(of: aligned) { _, nowAligned in
            if nowAligned && !wasAligned { store.haptic(.medium) }
            wasAligned = nowAligned
        }
        .onChange(of: location.denied) { _, denied in
            // Denied after tapping "use my location": revert to the
            // chosen city instead of sticking in current-location
            // mode with old coordinates and no way back here.
            if denied && store.useCurrentLocation {
                store.cancelCurrentLocation()
                store.showToast("إذن الموقع مقفول — رجعنا لمدينتك المختارة")
            }
        }
        .onChange(of: location.coordinate?.latitude) { _, _ in syncCurrentLocation() }
        .onChange(of: location.coordinate?.longitude) { _, _ in syncCurrentLocation() }
        .sheet(isPresented: $showCalendar) {
            CalendarSheet().environmentObject(store)
        }
    }

    /// Black next-prayer hero with live countdown and progress
    /// ruler, as approved in the preview.
    func heroCard(_ pal: Palette) -> some View {
        TimelineView(.periodic(from: .now, by: store.tab == 3 ? 1 : 3600)) { context in
            let pair = store.calculator.nextAndPrevious(at: context.date)
            let next = pair.next
            let prevTime = pair.previous?.1 ?? next.1.addingTimeInterval(-3600)
            let total = max(next.1.timeIntervalSince(prevTime), 1)
            let elapsed = min(max(context.date.timeIntervalSince(prevTime) / total, 0), 1)
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("الصلاة القادمة").zFont(13, .heavy)
                            .foregroundColor(store.accent)
                        Text(next.0.name).zFont(34, .heavy).foregroundColor(.white)
                        Text(timeText(next.1, tz: store.city.timeZone))
                            .zFont(15, .semibold).foregroundColor(.white.opacity(0.65))
                    }
                    Spacer()
                    Mascot(color: store.accent, eyeColor: .black, size: 58)
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(countdownText(next.1.timeIntervalSince(context.date)))
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .monospacedDigit()
                    Text("متبقّي").zFont(13, .bold).foregroundColor(.white.opacity(0.6))
                }
                HStack(spacing: 3) {
                    ForEach(0..<28, id: \.self) { i in
                        let lit = Double(i + 1) / 28 <= elapsed
                        RoundedRectangle(cornerRadius: 2)
                            .fill(lit ? store.accent : Color.white.opacity(0.18))
                            .frame(maxWidth: .infinity)
                            .frame(height: i % 7 == 0 ? 20 : 13)
                    }
                }
                .frame(height: 20)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
        }
    }

    func cityMethodRow(_ pal: Palette) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "location.fill")
                .font(.system(size: 17, weight: .bold)).foregroundColor(store.accentText(scheme))
                .frame(width: 42, height: 42)
                .background(Circle().fill(pal.bg))
            VStack(alignment: .leading, spacing: 2) {
                Text(sourceName).zFont(16, .heavy).foregroundColor(pal.ink)
                Text(store.method.name).zFont(12.5, .semibold)
                    .foregroundColor(pal.muted).lineLimit(1)
            }
            Spacer()
            Button {
                store.haptic()
                store.go(4)
            } label: {
                Text("تغيير").zFont(13, .heavy).foregroundColor(.black)
                    .padding(.horizontal, 15).padding(.vertical, 9)
                    .background(Capsule().fill(store.accent))
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("تغيير المدينة وطريقة الحساب من الإعدادات")
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
    }

    func calendarEntry(_ pal: Palette) -> some View {
        Button {
            store.haptic()
            showCalendar = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.white).frame(width: 46, height: 46)
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(pal.line, lineWidth: 1))
                    VStack(spacing: 3) {
                        ForEach(0..<2, id: \.self) { _ in
                            HStack(spacing: 3) {
                                ForEach(0..<4, id: \.self) { _ in
                                    Circle().fill(hexColor(0xFF8A3D)).frame(width: 4, height: 4)
                                }
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("التقويم الهجري").zFont(16, .heavy).foregroundColor(pal.ink)
                    Text("الشهر الهجري ومواقيت أي يوم").zFont(12.5, .semibold)
                        .foregroundColor(pal.muted)
                }
                Spacer()
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .heavy)).foregroundColor(pal.muted)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("فتح التقويم الهجري")
    }

    func syncCurrentLocation() {
        guard store.useCurrentLocation, let coordinate = location.coordinate else { return }
        let moved = abs(store.latitude - coordinate.latitude) > 0.005
            || abs(store.longitude - coordinate.longitude) > 0.005
        store.latitude = coordinate.latitude
        store.longitude = coordinate.longitude
        store.cityName = "موقعي الحالي"
        store.timeZoneID = TimeZone.current.identifier
        if moved { store.applySettingsChange() } else { store.syncShared() }
    }

    func timesCard(_ pal: Palette) -> some View {
        // Rebuild exactly at the next prayer boundary so "next" flips
        // on time even while standing on this screen.
        return TimelineView(.periodic(from: .now, by: store.tab == 3 ? 5 : 3600)) { context in
        let today = store.prayerTimes(on: context.date)
        let next = store.calculator.nextAndPrevious(at: context.date).next.0
        VStack(spacing: 0) {
            ForEach(Array(today.ordered.enumerated()), id: \.element.prayer) { idx, item in
                let isNext = item.prayer == next
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(isNext ? Color.black.opacity(0.14) : pal.bg)
                            .frame(width: 44, height: 44)
                        Image(systemName: item.prayer.systemImage)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(isNext ? .black : pal.ink)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.prayer.name)
                            .zFont(17, isNext ? .heavy : .bold)
                            .foregroundColor(isNext ? .black
                                             : item.time <= context.date ? pal.muted : pal.ink)
                        if isNext {
                            Text("الصلاة القادمة").zFont(11, .bold)
                                .foregroundColor(Color.black.opacity(0.6))
                        } else if item.time <= context.date && item.prayer.isPrayer {
                            Text("عدّت").zFont(11, .bold).foregroundColor(pal.muted)
                        }
                    }
                    Spacer()
                    Text(timeText(item.time, tz: store.city.timeZone))
                        .zFont(16, isNext ? .heavy : .semibold)
                        .foregroundColor(isNext ? .black : pal.muted)
                    if item.prayer.isPrayer {
                        Button { bellTap(item.prayer) } label: {
                            Image(systemName: store.bellOn(item.prayer) && store.notifPrayer
                                  && store.notifAuthorized != false
                                  ? "bell.fill" : "bell.slash.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(store.bellOn(item.prayer) && store.notifPrayer
                                                 ? (isNext ? .black : store.accentText(scheme)) : pal.muted)
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(Pressable())
                        .accessibilityLabel(store.bellOn(item.prayer) && store.notifPrayer
                            ? "تنبيه \(item.prayer.name) شغال — اضغط للإقفال"
                            : "تنبيه \(item.prayer.name) مقفول — اضغط للتشغيل")
                    } else {
                        Color.clear.frame(width: 42, height: 42)
                    }
                }
                .padding(.vertical, 10).padding(.horizontal, 14)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isNext ? store.accent : Color.clear))
                if idx < today.ordered.count - 1 {
                    Divider().overlay(pal.line).padding(.leading, 70)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.tile))
        }
    }

    func bellTap(_ prayer: Prayer) {
        if store.notifAuthorized == false {
            store.showToast("إذن الإشعارات مقفول — فعّله من إعدادات الجهاز")
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        let turningOn = !store.bellOn(prayer) || !store.notifPrayer
        if turningOn {
            Notifications.requestAndReschedule(store: store) { granted in
                guard granted else {
                    store.showToast("إذن الإشعارات مقفول — فعّله من إعدادات الجهاز")
                    return
                }
                store.notifPrayer = true
                if !store.bellOn(prayer) { store.toggleBell(prayer) }
                Notifications.reschedule(store: store)
                store.showToast("تنبيه صلاة \(prayer.name) شغال")
            }
        } else {
            store.toggleBell(prayer)
            store.showToast("تنبيه صلاة \(prayer.name) مقفول")
        }
    }

    func compass(_ pal: Palette) -> some View {
        GeometryReader { geo in
        let diameter = min(geo.size.width, 320)
        let scale = diameter / 320
        HStack {
            Spacer()
            ZStack {
                Circle().fill(pal.card).frame(width: diameter, height: diameter)
                    .overlay(Circle().stroke(pal.line, lineWidth: 1))
                // One Canvas layer for all 72 ticks, rotated as a whole.
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    for i in 0..<72 {
                        let angle = Double(i) * 5 * .pi / 180
                        let outer = 150.0 * Double(scale)
                        let length = (i % 6 == 0 ? 16.0 : 9.0) * Double(scale)
                        let inner = outer - length
                        var path = Path()
                        path.move(to: CGPoint(x: center.x + sin(angle) * inner,
                                              y: center.y - cos(angle) * inner))
                        path.addLine(to: CGPoint(x: center.x + sin(angle) * outer,
                                                 y: center.y - cos(angle) * outer))
                        context.stroke(path,
                                       with: .color(i % 18 == 0 ? store.accent
                                                    : Color.white.opacity(0.35)),
                                       lineWidth: i % 18 == 0 ? 3 : 2)
                    }
                }
                .frame(width: diameter, height: diameter)
                .rotationEffect(.degrees(-heading))
                ForEach(Array(["ش", "ق", "ج", "غ"].enumerated()), id: \.offset) { idx, label in
                    let angle = Double(idx) * 90 - heading
                    Text(label).zFont(17, .heavy)
                        .foregroundColor(idx == 0 ? store.accent : .white.opacity(0.55))
                        .rotationEffect(.degrees(-angle))
                        .offset(y: -112 * scale)
                        .rotationEffect(.degrees(angle))
                }
                VStack(spacing: 2) {
                    Image(systemName: "cube.fill").font(.system(size: 26))
                        .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                    Text("الكعبة").zFont(11, .heavy)
                        .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                }
                .rotationEffect(.degrees(-(bearing - heading)))
                .offset(y: -84 * scale)
                .rotationEffect(.degrees(bearing - heading))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 46))
                    .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                    .rotationEffect(.degrees(bearing - heading))
                Circle().fill(.white).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(store.accent, lineWidth: 3))
            }
            Spacer()
            }
        }
        .frame(height: 320)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(!location.hasHeading
            ? "البوصلة لسه ما قرأتش اتجاهك — القبلة على درجة \(Int(bearing.rounded()))"
            : aligned ? "باتجاه القبلة"
            : "القبلة على درجة \(Int(bearing.rounded()))، وجهازك على درجة \(Int(heading.rounded()))، الفرق \(Int(diff.rounded())) درجة")
    }

    func qiblaInfo(_ pal: Palette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: aligned ? "checkmark.circle.fill" : "location.north.line.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(aligned ? hexColor(0x2FD08C) : pal.ink)
                Text(aligned ? "انت باتجاه القبلة الآن"
                     : "لفّ لحد ما السهم يشاور على الكعبة")
                    .zFont(16, .heavy).foregroundColor(pal.ink)
                Spacer()
            }
            Divider().overlay(pal.line)
            infoRow(pal, label: "درجة القبلة من الشمال",
                    value: "\(Int(bearing.rounded()) % 360)° · \(compassDirectionName(bearing))")
            infoRow(pal, label: "اتجاه جهازك دلوقتي",
                    value: location.hasHeading
                        ? "\(Int(heading.rounded()) % 360)° · \(compassDirectionName(heading))"
                        : location.denied ? "غير متاح — إذن الموقع مقفول"
                        : "لسه بيقرأ الاتجاه…")
            infoRow(pal, label: "المسافة للكعبة من \(sourceName)",
                    value: "\(Int(effectiveCalculator.distanceToKaabaKm.rounded())) كم")
            if location.hasHeading && (!location.usingTrueHeading || location.headingAccuracy > 25) {
                Text("دقة البوصلة ضعيفة دلوقتي — حرّك الجهاز على شكل رقم ٨ بعيد عن المعادن لمعايرتها، والدرجة ممكن تنحرف لحد ما تثبت.")
                    .zFont(13, .semibold).foregroundColor(hexColor(0xFF8A3D))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !store.useCurrentLocation {
                Button {
                    store.beginCurrentLocation()
                    location.requestPermission()
                    syncCurrentLocation()
                    store.showToast(location.denied
                        ? "إذن الموقع مقفول — الحساب لسه على مدينتك لحد ما تفعّله"
                        : location.coordinate == nil
                            ? "بنحدد موقعك — المواقيت هتتحدث أول ما يوصل"
                            : "القبلة والمواقيت من موقعك الحالي")
                } label: {
                    Label("استخدم موقعي الحالي", systemImage: "location.fill")
                        .zFont(15, .heavy).foregroundColor(.black)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Capsule().fill(store.accent))
                }
                .buttonStyle(Pressable())
            }
            if location.denied || location.needsPermission {
                Text(location.denied
                     ? "إذن الموقع مقفول — فعّله من إعدادات الجهاز عشان البوصلة تتحرك معاك. الدرجة اللي فوق محسوبة من مدينتك المختارة."
                     : "البوصلة محتاجة إذن الموقع عشان تتحرك معاك. الدرجة اللي فوق محسوبة من مدينتك المختارة.")
                    .zFont(13, .semibold).foregroundColor(hexColor(0xFF8A3D))
                    .fixedSize(horizontal: false, vertical: true)
                Button { location.requestPermission() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 15, weight: .bold))
                        Text(location.denied ? "فتح الإعدادات" : "تفعيل البوصلة")
                            .zFont(15, .heavy)
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .background(Capsule().fill(store.accent))
                }
                .buttonStyle(Pressable())
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.tile))
    }

    func infoRow(_ pal: Palette, label: String, value: String) -> some View {
        HStack {
            Text(label).zFont(14, .semibold).foregroundColor(pal.muted)
            Spacer()
            Text(value).zFont(15, .heavy).foregroundColor(pal.ink)
        }
    }
}
