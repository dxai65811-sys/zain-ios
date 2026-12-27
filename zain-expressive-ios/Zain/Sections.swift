import SwiftUI

// MARK: - Adhkar
struct AdhkarView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var evening = Calendar.current.component(.hour, from: Date()) >= 15
    @State private var counts: [String: [Int]] = [:]

    var items: [(String, Int)] { evening ? AdhkarData.evening : AdhkarData.morning }
    var key: String { evening ? "evening" : "morning" }
    var current: [Int] { counts[key] ?? Array(repeating: 0, count: items.count) }
    var progress: Double {
        let total = items.reduce(0) { $0 + $1.1 }
        let done = zip(current, items).reduce(0) { $0 + min($1.0, $1.1.1) }
        return total == 0 ? 0 : Double(done) / Double(total)
    }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll(tab: 1) {
            PageHeader(kicker: "حصنك اليومي", title: store.t("adhkar"),
                       sub: "اضغط على الذكر مع كل مرة تقوله، وهيتقدّم معاك لحد ما يخلص.").reveal(0)
            segmented(pal).reveal(1)
            progressCard(pal).reveal(2)
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                dhikrCard(pal, idx: idx, item: item).reveal(idx + 3)
            }
        }
    }

    func segmented(_ pal: Palette) -> some View {
        HStack(spacing: 6) {
            ForEach([(false, "sun.max.fill", "الصباح"), (true, "moon.fill", "المساء")], id: \.0) { opt in
                Button {
                    store.haptic()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { evening = opt.0 }
                } label: {
                    Label(opt.2, systemImage: opt.1)
                        .zainFont(16, .bold, scale: store.fontScale)
                        .foregroundColor(evening == opt.0 ? .white : pal.muted)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Capsule().fill(evening == opt.0
                            ? AnyShapeStyle(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                           startPoint: .leading, endPoint: .trailing))
                            : AnyShapeStyle(Color.clear)))
                }
                .buttonStyle(Pressable())
            }
        }
        .padding(6)
        .background(Capsule().fill(pal.card))
        .overlay(Capsule().stroke(pal.line, lineWidth: 1))
    }

    func progressCard(_ pal: Palette) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RingView(progress: progress, size: 92, lineWidth: 10)
                Text(arabicDigits("\(Int(progress * 100))٪", lang: store.lang))
                    .zainFont(19, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(evening ? "أذكار المساء" : "أذكار الصباح")
                    .zainFont(19, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                Text(progress == 0 ? "لسه ما بدأتش — يلا بينا"
                     : progress >= 1 ? "أتممتها كلها، تقبل الله" : "كمّل، انت في الطريق")
                    .zainFont(14, scale: store.fontScale).foregroundColor(pal.muted)
            }
            Spacer()
            Button {
                store.haptic(); withAnimation { counts[key] = Array(repeating: 0, count: items.count) }
            } label: {
                Label("إعادة", systemImage: "arrow.counterclockwise")
                    .zainFont(14, .bold, scale: store.fontScale)
                    .foregroundColor(store.theme.primary)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Capsule().fill(store.theme.primary.opacity(0.12)))
            }
            .buttonStyle(Pressable())
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(pal.card))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(pal.line, lineWidth: 1))
    }

    func dhikrCard(_ pal: Palette, idx: Int, item: (String, Int)) -> some View {
        let done = current[idx] >= item.1
        return Button {
            store.haptic()
            var arr = current
            if arr[idx] < item.1 { arr[idx] += 1 }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { counts[key] = arr }
            if arr[idx] == item.1 { store.haptic(.medium) }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Text(item.0)
                        .font(.system(size: 19 * store.fontScale, weight: .semibold, design: .serif))
                        .foregroundColor(done ? pal.muted : pal.ink)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(6)
                    Spacer(minLength: 0)
                    ZStack {
                        Circle().fill(done ? store.theme.primary : store.theme.primary.opacity(0.12))
                            .frame(width: 52, height: 52)
                        if done {
                            Image(systemName: "checkmark").font(.system(size: 20, weight: .heavy))
                                .foregroundColor(.white)
                        } else {
                            Text(arabicDigits("\(current[idx])/\(item.1)", lang: store.lang))
                                .zainFont(13, .heavy, scale: store.fontScale)
                                .foregroundColor(store.theme.primary)
                        }
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(store.theme.primary.opacity(0.13))
                        Capsule().fill(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * min(Double(current[idx]) / Double(item.1), 1))
                    }
                }
                .frame(height: 7)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.card))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(done ? store.theme.primary.opacity(0.5) : pal.line, lineWidth: 1))
            .opacity(done ? 0.75 : 1)
        }
        .buttonStyle(Pressable())
    }
}

// MARK: - Tasbeeh
struct TasbeehView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var count = 0
    @State private var pulse = false

    var phrase: String { AdhkarData.phrases[min(store.tasbeehPhrase, AdhkarData.phrases.count - 1)] }
    var todayTotal: Int { store.tasbeehDay == HomeView.dayKey() ? store.tasbeehTotal : 0 }
    var todayRounds: Int { store.tasbeehDay == HomeView.dayKey() ? store.tasbeehRounds : 0 }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll(tab: 2) {
            PageHeader(kicker: "ذكر لا ينقطع", title: store.t("tasbeeh"),
                       sub: "اختر الذكر والهدف، واضغط على الدايرة الكبيرة.").reveal(0)
            phrases(pal).reveal(1)
            bigRing(pal).reveal(2)
            targetRow(pal).reveal(3)
            actions(pal).reveal(4)
            totalCard(pal).reveal(5)
        }
    }

    func phrases(_ pal: Palette) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(AdhkarData.phrases.enumerated()), id: \.offset) { idx, p in
                    Button {
                        store.haptic()
                        withAnimation { store.tasbeehPhrase = idx; count = 0 }
                    } label: {
                        Text(p).zainFont(15, .bold, scale: store.fontScale)
                            .foregroundColor(store.tasbeehPhrase == idx ? .white : pal.ink)
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(Capsule().fill(store.tasbeehPhrase == idx
                                ? AnyShapeStyle(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                               startPoint: .leading, endPoint: .trailing))
                                : AnyShapeStyle(pal.card)))
                            .overlay(Capsule().stroke(pal.line, lineWidth: 1))
                    }
                    .buttonStyle(Pressable())
                }
            }
            .padding(.vertical, 2)
        }
    }

    func bigRing(_ pal: Palette) -> some View {
        HStack {
            Spacer()
            ZStack {
                RingView(progress: Double(count) / Double(max(store.tasbeehTarget, 1)),
                         size: 300, lineWidth: 14)
                Button {
                    if store.tasbeehVib { store.haptic() }
                    let today = HomeView.dayKey()
                    if store.tasbeehDay != today {
                        store.tasbeehDay = today; store.tasbeehTotal = 0; store.tasbeehRounds = 0
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        count += 1; store.tasbeehTotal += 1; pulse.toggle()
                    }
                    if count >= store.tasbeehTarget {
                        store.tasbeehRounds += 1
                        store.haptic(.heavy)
                        store.showToast("أتممت دورة كاملة من \(phrase)")
                        count = 0
                    }
                } label: {
                    VStack(spacing: 2) {
                        Text(phrase)
                            .font(.system(size: 26 * store.fontScale, weight: .bold, design: .serif))
                            .foregroundColor(.white).multilineTextAlignment(.center).padding(.horizontal, 24)
                        Text(arabicDigits("\(count)", lang: store.lang))
                            .font(.system(size: 58 * store.fontScale, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .contentTransition(store.mCounters && store.motionOn ? .numericText() : .identity)
                        Text(arabicDigits("من \(store.tasbeehTarget)", lang: store.lang))
                            .zainFont(15, .semibold, scale: store.fontScale).foregroundColor(.white.opacity(0.85))
                    }
                    .frame(width: 248, height: 248)
                    .background(Circle().fill(LinearGradient(
                        colors: [store.theme.primary, store.theme.accent],
                        startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .shadow(color: store.theme.primary.opacity(0.4), radius: 26, y: 14)
                    .scaleEffect(pulse ? 0.97 : 1)
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    func targetRow(_ pal: Palette) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("الهدف:").zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                    Text(arabicDigits("\(store.tasbeehTarget)", lang: store.lang))
                        .zainFont(18, .heavy, scale: store.fontScale).foregroundColor(store.theme.primary)
                    Spacer()
                    ForEach([33, 100, 500, 1000], id: \.self) { v in
                        Button(arabicDigits("\(v)", lang: store.lang)) {
                            store.haptic(); withAnimation { store.tasbeehTarget = v }
                        }
                        .zainFont(13, .bold, scale: store.fontScale)
                        .foregroundColor(store.tasbeehTarget == v ? .white : pal.muted)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(store.tasbeehTarget == v ? store.theme.primary
                                                   : store.theme.primary.opacity(0.1)))
                    }
                }
                Slider(value: Binding(get: { Double(store.tasbeehTarget) },
                                      set: { store.tasbeehTarget = Int($0) }),
                       in: 10...1000, step: 1)
                    .tint(store.theme.primary)
            }
        }
    }

    func actions(_ pal: Palette) -> some View {
        HStack(spacing: 12) {
            Button {
                store.haptic(); withAnimation { count = 0 }
            } label: {
                Label("تصفير", systemImage: "arrow.counterclockwise")
                    .zainFont(16, .bold, scale: store.fontScale).foregroundColor(store.theme.primary)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Capsule().fill(store.theme.primary.opacity(0.13)))
            }
            .buttonStyle(Pressable())
            Button {
                store.tasbeehVib.toggle(); store.haptic()
            } label: {
                Label(store.tasbeehVib ? "الاهتزاز: شغال" : "الاهتزاز: مقفول", systemImage: "iphone.radiowaves.left.and.right")
                    .zainFont(16, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Capsule().fill(pal.card))
                    .overlay(Capsule().stroke(pal.line, lineWidth: 1))
            }
            .buttonStyle(Pressable())
        }
    }

    func totalCard(_ pal: Palette) -> some View {
        let pct = store.tasbeehTarget == 0 ? 0 : min(Double(todayTotal % max(store.tasbeehTarget, 1))
                                                     / Double(store.tasbeehTarget), 1)
        return HStack(spacing: 16) {
            ZStack {
                RingView(progress: pct, size: 92, lineWidth: 10)
                Text(arabicDigits("\(Int(pct * 100))٪", lang: store.lang))
                    .zainFont(19, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("مجموع اليوم").zainFont(19, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                Text(arabicDigits("\(todayTotal) تسبيحة · \(todayRounds) دورة كاملة", lang: store.lang))
                    .zainFont(14, scale: store.fontScale).foregroundColor(pal.muted)
            }
            Spacer()
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(pal.card))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(pal.line, lineWidth: 1))
    }
}

// MARK: - Qibla
struct QiblaView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @StateObject private var location = LocationHelper()
    @State private var manualHeading: Double = 0
    @State private var useDevice = true

    var bearing: Double { store.calculator.qiblaBearing }
    var heading: Double { useDevice ? location.heading : manualHeading }
    var diff: Double {
        var d = abs(bearing - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d = 360 - d }
        return d
    }
    var aligned: Bool { diff < 5 }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll(tab: 3) {
            PageHeader(kicker: "وجهتك واحدة", title: store.t("qibla"),
                       sub: "اتجاه الكعبة من \(store.cityName): \(arabicDigits("\(Int(bearing.rounded()))°", lang: store.lang))").reveal(0)
            compass(pal).reveal(1)
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: aligned ? "checkmark.circle.fill" : "location.north.line.fill")
                            .foregroundColor(aligned ? .green : store.theme.primary)
                            .font(.system(size: 22))
                        Text(aligned ? "انت باتجاه القبلة الآن" : "لفّ لحد ما السهم يشاور على الكعبة")
                            .zainFont(17, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Spacer()
                        Text(arabicDigits("\(Int(heading.rounded()))°", lang: store.lang))
                            .zainFont(18, .heavy, scale: store.fontScale).foregroundColor(store.theme.primary)
                    }
                    Toggle(isOn: $useDevice) {
                        Text("استخدام بوصلة الجهاز").zainFont(15, .semibold, scale: store.fontScale)
                            .foregroundColor(pal.ink)
                    }
                    .tint(store.theme.primary)
                    if !useDevice {
                        Slider(value: $manualHeading, in: 0...360, step: 1).tint(store.theme.primary)
                        Text("المنزلق للتجربة بس — البوصلة بتتحرك مع حركة التليفون تلقائيًا.")
                            .zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    if location.denied {
                        Text("إذن الموقع مقفول — فعّله من إعدادات الجهاز عشان البوصلة تشتغل.")
                            .zainFont(13, scale: store.fontScale).foregroundColor(store.theme.accent)
                    }
                }
            }
            .reveal(2)
        }
        .onAppear { location.startHeading() }
        .onDisappear { location.stopHeading() }
        .onChange(of: aligned) { _, now in if now { store.haptic(.medium) } }
    }

    func compass(_ pal: Palette) -> some View {
        HStack {
            Spacer()
            ZStack {
                Circle().fill(pal.card).frame(width: 320, height: 320)
                    .overlay(Circle().stroke(pal.line, lineWidth: 1))
                    .shadow(color: .black.opacity(0.1), radius: 24, y: 12)
                ForEach(0..<72, id: \.self) { i in
                    Capsule().fill(i % 18 == 0 ? store.theme.accent : pal.muted.opacity(0.5))
                        .frame(width: i % 18 == 0 ? 3 : 2, height: i % 6 == 0 ? 16 : 9)
                        .offset(y: -142)
                        .rotationEffect(.degrees(Double(i) * 5 - heading))
                }
                ForEach(Array(["ش", "ق", "ج", "غ"].enumerated()), id: \.offset) { idx, label in
                    Text(label).zainFont(17, .heavy, scale: store.fontScale)
                        .foregroundColor(idx == 0 ? store.theme.accent : pal.muted)
                        .offset(y: -112)
                        .rotationEffect(.degrees(Double(idx) * 90 - heading))
                }
                // Kaaba marker at bearing
                VStack(spacing: 2) {
                    Image(systemName: "cube.fill").font(.system(size: 26))
                        .foregroundColor(aligned ? .green : store.theme.primary)
                    Text("الكعبة").zainFont(11, .heavy, scale: store.fontScale)
                        .foregroundColor(aligned ? .green : store.theme.primary)
                }
                .offset(y: -88)
                .rotationEffect(.degrees(bearing - heading))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                    startPoint: .top, endPoint: .bottom))
                    .rotationEffect(.degrees(bearing - heading))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: heading)
                Circle().fill(store.theme.primary).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
            }
            Spacer()
        }
    }
}
