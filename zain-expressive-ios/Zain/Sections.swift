import SwiftUI

// Zain 4.0 — Adhkar / Tasbeeh / Times+Qibla (same preview system as Home).

private enum ExtraAdhkar {
    static let afterPrayer: [(String, Int)] = [
        ("أَسْتَغْفِرُ اللَّهَ", 3),
        ("اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", 1),
        ("لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ", 1),
        ("سُبْحَانَ اللَّهِ", 33),
        ("الْحَمْدُ لِلَّهِ", 33),
        ("اللَّهُ أَكْبَرُ", 33),
        ("لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", 1),
        ("اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ", 1)
    ]
    static let duas: [(String, Int)] = [
        ("رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", 1),
        ("اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ", 3),
        ("اللَّهُمَّ اغْفِرْ لِي ذَنْبِي كُلَّهُ، دِقَّهُ وَجِلَّهُ، وَأَوَّلَهُ وَآخِرَهُ، وَعَلَانِيَتَهُ وَسِرَّهُ", 1),
        ("يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ", 3),
        ("اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي", 3),
        ("رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي", 1),
        ("اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا، وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا", 1),
        ("حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", 7)
    ]
}

// MARK: - Adhkar
struct AdhkarView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var counts: [Int: [Int]] = [:]

    private let cats: [(String, String)] = [
        ("الصباح", "sun.max.fill"), ("المساء", "moon.fill"),
        ("بعد الصلاة", "sparkles"), ("الأدعية", "heart.fill")
    ]

    var items: [(String, Int)] {
        switch store.adhkarCat {
        case 1: return AdhkarData.evening
        case 2: return ExtraAdhkar.afterPrayer
        case 3: return ExtraAdhkar.duas
        default: return AdhkarData.morning
        }
    }
    var current: [Int] {
        let saved = counts[store.adhkarCat] ?? []
        return items.indices.map { $0 < saved.count ? saved[$0] : 0 }
    }
    var progress: Double {
        let total = items.reduce(0) { $0 + $1.1 }
        let done = zip(current, items).reduce(0) { $0 + min($1.0, $1.1.1) }
        return total == 0 ? 0 : Double(done) / Double(total)
    }

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("حصنك اليومي").zFont(13, .heavy).foregroundColor(pal.muted)
                Text("الأذكار").zFont(32, .heavy).foregroundColor(pal.ink)
                Text("اضغط على الذكر مع كل مرة تقوله، والعدد هيقل لحد ما يخلص.")
                    .zFont(14, .semibold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blurFade(0)
            catTabs(pal).blurFade(1)
            progressCard(pal).blurFade(2)
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                dhikrCard(pal, idx: idx, item: item).blurFade(idx + 3)
            }
        }
    }

    func catTabs(_ pal: Palette) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(cats.enumerated()), id: \.offset) { idx, cat in
                let selected = store.adhkarCat == idx
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        store.adhkarCat = idx
                    }
                    store.adhkarProgress = progressFor(cat: idx)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: cat.1).font(.system(size: 18, weight: .bold))
                        Text(cat.0).zFont(13, .heavy)
                    }
                    .foregroundColor(selected ? .black : pal.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(selected ? store.accent : pal.tile))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    func progressFor(cat: Int) -> Double {
        let list: [(String, Int)]
        switch cat {
        case 1: list = AdhkarData.evening
        case 2: list = ExtraAdhkar.afterPrayer
        case 3: list = ExtraAdhkar.duas
        default: list = AdhkarData.morning
        }
        let saved = counts[cat] ?? []
        let total = list.reduce(0) { $0 + $1.1 }
        let done = list.indices.reduce(0) { $0 + min($1 < saved.count ? saved[$1] : 0, list[$1].1) }
        return total == 0 ? 0 : Double(done) / Double(total)
    }

    func progressCard(_ pal: Palette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Mascot(color: store.accent, eyeColor: .black, size: 54)
                VStack(alignment: .leading, spacing: 2) {
                    Text("أذكار \(cats[min(max(store.adhkarCat, 0), 3)].0)")
                        .zFont(19, .heavy).foregroundColor(.white)
                    Text(progress == 0 ? "لسه ما بدأتش — يلا بينا"
                         : progress >= 1 ? "أتممتها كلها، تقبل الله" : "كمّل، انت في الطريق")
                        .zFont(13, .semibold).foregroundColor(.white.opacity(0.65))
                }
                Spacer()
                Text("\(Int(progress * 100))٪").zFont(24, .heavy).foregroundColor(store.accent)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.16))
                    Capsule().fill(store.accent).frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 9)
            Button {
                store.haptic()
                withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                    counts[store.adhkarCat] = Array(repeating: 0, count: items.count)
                }
                store.adhkarProgress = 0
            } label: {
                Label("إعادة من جديد", systemImage: "arrow.counterclockwise")
                    .zFont(14, .heavy).foregroundColor(.black)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(store.accent))
            }
            .buttonStyle(Pressable())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
    }

    func dhikrCard(_ pal: Palette, idx: Int, item: (String, Int)) -> some View {
        let doneCount = current[idx]
        let remaining = max(item.1 - doneCount, 0)
        let finished = remaining == 0
        return Button {
            guard !finished else { return }
            store.haptic()
            var arr = current
            arr[idx] += 1
            withAnimation(store.motionOn ? .spring(response: 0.35, dampingFraction: 0.8) : nil) {
                counts[store.adhkarCat] = arr
            }
            store.adhkarProgress = progressFor(cat: store.adhkarCat)
            if arr[idx] >= item.1 { store.haptic(.medium) }
            if store.adhkarProgress >= 1 {
                store.showToast("أتممت أذكار \(cats[min(max(store.adhkarCat, 0), 3)].0) كلها — تقبل الله")
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Text(item.0)
                        .font(.system(size: 19 * store.fontScale, weight: .semibold, design: .serif))
                        .foregroundColor(finished ? pal.muted : pal.ink)
                        .multilineTextAlignment(.leading).lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    ZStack {
                        Circle().fill(finished ? store.accent : pal.bg)
                            .frame(width: 56, height: 56)
                        if finished {
                            Image(systemName: "checkmark")
                                .font(.system(size: 21, weight: .heavy)).foregroundColor(.black)
                        } else {
                            VStack(spacing: 0) {
                                Text("\(remaining)").zFont(19, .heavy).foregroundColor(pal.ink)
                                Text("متبقّي").zFont(9, .bold).foregroundColor(pal.muted)
                            }
                        }
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(pal.bg)
                        Capsule().fill(store.accent)
                            .frame(width: geo.size.width * min(Double(doneCount) / Double(max(item.1, 1)), 1))
                    }
                }
                .frame(height: 7)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(finished ? store.accent : Color.clear, lineWidth: 2))
            .opacity(finished ? 0.8 : 1)
        }
        .buttonStyle(Pressable())
    }
}

// MARK: - Tasbeeh
struct TasbeehView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var count = 0
    @State private var bursting = false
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
                            count = 0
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
        let fraction = Double(count) / Double(max(store.tasbeehTarget, 1))
        return HStack {
            Spacer()
            ZStack {
                if bursting && store.motionFull {
                    ForEach(0..<18, id: \.self) { i in
                        let radius = 130 + 58 * burstProgress
                        Circle()
                            .fill(i % 3 == 0 ? store.accent
                                  : (i % 3 == 1 ? hexColor(0xFF8A3D) : hexColor(0x93C5FD)))
                            .frame(width: 9, height: 9)
                            .offset(x: cos(Double(i) * .pi / 9) * radius,
                                    y: sin(Double(i) * .pi / 9) * radius)
                            .opacity(1 - burstProgress)
                    }
                }
                Circle().stroke(pal.line, lineWidth: 14).frame(width: 300, height: 300)
                Circle()
                    .trim(from: 0, to: min(fraction, 1))
                    .stroke(store.accent, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .frame(width: 300, height: 300)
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
                        Text("\(count)")
                            .font(.system(size: 60, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("من \(store.tasbeehTarget)").zFont(15, .semibold)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .frame(width: 262, height: 262)
                    .background(Circle().fill(pal.card))
                }
                .buttonStyle(Pressable())
            }
            Spacer()
        }
    }

    func tap() {
        store.haptic()
        let today = Store.dayKey()
        if store.tasbeehDay != today {
            store.tasbeehDay = today
            store.tasbeehTotal = 0
            store.tasbeehRounds = 0
        }
        withAnimation(store.motionOn ? .spring(response: 0.3, dampingFraction: 0.65) : nil) {
            count += 1
        }
        store.tasbeehTotal += 1
        if count >= store.tasbeehTarget {
            store.tasbeehRounds += 1
            store.haptic(.heavy)
            store.showToast("أتممت جولة كاملة من \(phrase)")
            count = 0
            if store.motionFull {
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
        HStack(spacing: 10) {
            ForEach([33, 100, 500], id: \.self) { target in
                let selected = store.tasbeehTarget == target
                Button {
                    store.haptic()
                    withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                        store.tasbeehTarget = target
                        if count > target { count = 0 }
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
            Button {
                store.haptic()
                withAnimation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.85) : nil) {
                    count = 0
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

    func statsRow(_ pal: Palette) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 4) {
                Text("\(store.tasbeehTotal)").zFont(26, .heavy).foregroundColor(pal.ink)
                Text("مجموع اليوم").zFont(12, .bold).foregroundColor(pal.muted)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 18)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.tile))
            VStack(spacing: 4) {
                Text("\(store.tasbeehRounds)").zFont(26, .heavy).foregroundColor(pal.ink)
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
    @State private var sway = false

    var bearing: Double { store.calculator.qiblaBearing }
    var heading: Double { location.heading }
    var diff: Double {
        var d = abs(bearing - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d = 360 - d }
        return d
    }
    var aligned: Bool { diff < 5 }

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
            timesCard(pal).blurFade(1)
            SectionTitle(title: "القبلة").blurFade(2)
            compass(pal).blurFade(3)
            qiblaInfo(pal).blurFade(4)
        }
        .onAppear {
            location.startHeading()
            if store.motionFull {
                withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                    sway = true
                }
            }
        }
        .onDisappear {
            location.stopHeading()
            sway = false
        }
    }

    func timesCard(_ pal: Palette) -> some View {
        let today = store.calculator.times(on: Date())
        let next = store.calculator.nextAndPrevious(at: Date()).next.0
        return VStack(spacing: 0) {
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
                            .foregroundColor(isNext ? .black : pal.ink)
                        if isNext {
                            Text("الصلاة القادمة").zFont(11, .bold)
                                .foregroundColor(Color.black.opacity(0.6))
                        }
                    }
                    Spacer()
                    Text(timeText(item.time, tz: store.city.timeZone))
                        .zFont(16, isNext ? .heavy : .semibold)
                        .foregroundColor(isNext ? .black : pal.muted)
                    if item.prayer.isPrayer {
                        Button { bellTap(item.prayer) } label: {
                            Image(systemName: store.bellOn(item.prayer) && store.notifPrayer
                                  ? "bell.fill" : "bell.slash.fill")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(store.bellOn(item.prayer) && store.notifPrayer
                                                 ? (isNext ? .black : store.accent) : pal.muted)
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(Pressable())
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

    func bellTap(_ prayer: Prayer) {
        let turningOn = !store.bellOn(prayer) || !store.notifPrayer
        if turningOn && !store.notifPrayer {
            store.notifPrayer = true
            if !store.bellOn(prayer) { store.toggleBell(prayer) }
            Notifications.requestAndReschedule(store: store)
            store.showToast("تنبيه صلاة \(prayer.name) شغال")
        } else {
            store.toggleBell(prayer)
            store.showToast(store.bellOn(prayer)
                            ? "تنبيه صلاة \(prayer.name) شغال"
                            : "تنبيه صلاة \(prayer.name) مقفول")
        }
    }

    func compass(_ pal: Palette) -> some View {
        HStack {
            Spacer()
            ZStack {
                Circle().fill(pal.card).frame(width: 320, height: 320)
                ForEach(0..<72, id: \.self) { i in
                    Capsule()
                        .fill(i % 18 == 0 ? store.accent : Color.white.opacity(0.35))
                        .frame(width: i % 18 == 0 ? 3 : 2, height: i % 6 == 0 ? 16 : 9)
                        .offset(y: -142)
                        .rotationEffect(.degrees(Double(i) * 5 - heading))
                }
                ForEach(Array(["ش", "ق", "ج", "غ"].enumerated()), id: \.offset) { idx, label in
                    Text(label).zFont(17, .heavy)
                        .foregroundColor(idx == 0 ? store.accent : .white.opacity(0.55))
                        .offset(y: -112)
                        .rotationEffect(.degrees(Double(idx) * 90 - heading))
                }
                VStack(spacing: 2) {
                    Image(systemName: "cube.fill").font(.system(size: 26))
                        .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                    Text("الكعبة").zFont(11, .heavy)
                        .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                }
                .offset(y: -84)
                .rotationEffect(.degrees(bearing - heading))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 46))
                    .foregroundColor(aligned ? hexColor(0x2FD08C) : store.accent)
                    .rotationEffect(.degrees(bearing - heading))
                    .animation(store.motionOn ? .spring(response: 0.4, dampingFraction: 0.8) : nil,
                               value: heading)
                Circle().fill(.white).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(store.accent, lineWidth: 3))
            }
            .offset(x: sway && store.motionFull ? 4 : -4)
            Spacer()
        }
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
                    value: "\(Int(bearing.rounded()))° · \(compassDirectionName(bearing))")
            infoRow(pal, label: "اتجاه جهازك دلوقتي",
                    value: "\(Int(heading.rounded()))° · \(compassDirectionName(heading))")
            infoRow(pal, label: "المسافة للكعبة من \(store.cityName)",
                    value: "\(Int(store.calculator.distanceToKaabaKm.rounded())) كم")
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
