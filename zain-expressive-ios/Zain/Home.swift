import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) var scheme
    @State private var tilt = CGSize.zero
    @State private var showNotifSheet = false

    var body: some View {
        let pal = Palette.of(scheme)
        PageScroll(tab: 0) {
            header(pal).reveal(0)
            greeting(pal).reveal(1)
            prayerCard(pal).reveal(2)
            shortcuts(pal).reveal(3)
            timesCard(pal).reveal(4)
            verseCard(pal).reveal(5)
            if store.salawatSection { salawatCard(pal).reveal(6) }
        }
        .sheet(isPresented: $showNotifSheet) { NotificationSheet() }
    }

    func header(_ pal: Palette) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 52, height: 52)
                Text("ز").font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("زين").zainFont(22, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                Text(dateLine).zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
            }
            Spacer()
            Button {
                store.haptic()
                withAnimation { store.appearance = scheme == .dark ? "light" : "dark" }
            } label: {
                Image(systemName: scheme == .dark ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(store.theme.primary)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(pal.card))
                    .overlay(Circle().stroke(pal.line, lineWidth: 1))
            }
            .buttonStyle(Pressable())
        }
    }

    var dateLine: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: store.lang == "ar" ? "ar_EG" : store.lang)
        f.dateFormat = "EEEE d MMMM"
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = store.city.timeZone
        let hf = DateFormatter()
        hf.calendar = hijri
        hf.locale = Locale(identifier: store.lang == "ar" ? "ar_EG" : store.lang)
        hf.dateFormat = "d MMMM yyyy"
        return "\(f.string(from: Date())) · \(hf.string(from: Date()))"
    }

    func greeting(_ pal: Palette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.t("newDay")).zainFont(13, .bold, scale: store.fontScale)
                .foregroundColor(store.theme.accent)
            Text(store.t("salam")).zainFont(34, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
            Text(store.t("salamSub")).zainFont(15, scale: store.fontScale).foregroundColor(pal.muted)
        }
    }

    func prayerCard(_ pal: Palette) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let calc = store.calculator
            let pair = calc.nextAndPrevious(at: now)
            let next = pair.next
            let prevTime = pair.previous?.1 ?? now.addingTimeInterval(-3600)
            let total = max(next.1.timeIntervalSince(prevTime), 1)
            let passed = min(max(now.timeIntervalSince(prevTime) / total, 0), 1)
            let remain = max(next.1.timeIntervalSince(now), 0)
            let h = Int(remain) / 3600, m = (Int(remain) % 3600) / 60, s = Int(remain) % 60
            let countdown = arabicDigits(String(format: "%02d:%02d:%02d", h, m, s), lang: store.lang)
            HStack(spacing: 18) {
                ZStack {
                    RingView(progress: passed, size: 132, lineWidth: 12)
                    VStack(spacing: 1) {
                        Text(arabicDigits("\(Int(passed * 100))٪", lang: store.lang))
                            .zainFont(22, .heavy, scale: store.fontScale).foregroundColor(pal.ink)
                        Text(store.t("passed")).zainFont(10, scale: store.fontScale)
                            .foregroundColor(pal.muted).multilineTextAlignment(.center)
                    }
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(store.t("nextPrayer")).zainFont(13, .bold, scale: store.fontScale)
                        .foregroundColor(store.theme.accent)
                    Text(store.prayerName(next.0)).zainFont(30, .heavy, scale: store.fontScale)
                        .foregroundColor(pal.ink)
                    Text(timeString(next.1)).zainFont(16, .semibold, scale: store.fontScale)
                        .foregroundColor(pal.muted)
                    Text(countdown)
                        .font(.system(size: 30 * store.fontScale, weight: .heavy, design: .rounded))
                        .foregroundColor(store.theme.primary)
                        .contentTransition(store.mCounters && store.motionOn ? .numericText() : .identity)
                    Text(store.t("remaining")).zainFont(12, scale: store.fontScale).foregroundColor(pal.muted)
                    Label(store.cityName, systemImage: "mappin.and.ellipse")
                        .zainFont(13, .semibold, scale: store.fontScale).foregroundColor(pal.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(pal.card))
            .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(pal.line, lineWidth: 1))
            .shadow(color: store.theme.primary.opacity(0.16), radius: 24, y: 12)
            .rotation3DEffect(.degrees(store.mTilt && store.motionOn ? Double(tilt.height) / 14 : 0),
                              axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(store.mTilt && store.motionOn ? -Double(tilt.width) / 14 : 0),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { tilt = $0.translation }
                .onEnded { _ in withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { tilt = .zero } })
        }
    }

    func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: store.lang == "ar" ? "ar_EG" : store.lang)
        f.timeZone = store.city.timeZone
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }

    func shortcuts(_ pal: Palette) -> some View {
        let tiles: [(String, String, String, Int)] = [
            ("sun.max.fill", store.t("adhkar"),
             store.lang == "ar" ? "ابدأ يومك بحصن وطمأنينة" : "Morning & evening", 1),
            ("circle.dotted", store.t("tasbeeh"),
             store.lang == "ar" ? "عدّ واهدف وكمل دورات" : "Count & rounds", 2),
            ("location.north.fill", store.t("qibla"),
             store.lang == "ar" ? "اتجاه الكعبة من مكانك" : "Kaaba direction", 3),
            ("bell.fill", store.lang == "ar" ? "تنبيهات الصلاة" : "Prayer alerts",
             store.lang == "ar" ? "صوت الأذان والتذكير قبلها" : "Adhan & reminder", -1)
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                         spacing: 14) {
            ForEach(Array(tiles.enumerated()), id: \.offset) { idx, tile in
                Button {
                    store.haptic()
                    if tile.3 >= 0 {
                        withAnimation(.timingCurve(0.32, 0.7, 0.2, 1, duration: 0.52)) { store.tab = tile.3 }
                    } else { showNotifSheet = true }
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: tile.0).font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 48, height: 48)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(idx % 2 == 0 ? store.theme.primary : store.theme.accent))
                        Text(tile.1).zainFont(17, .bold, scale: store.fontScale).foregroundColor(pal.ink)
                        Text(tile.2).zainFont(12.5, scale: store.fontScale).foregroundColor(pal.muted)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(pal.card))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(pal.line, lineWidth: 1))
                }
                .buttonStyle(Pressable())
                .reveal(idx)
            }
        }
    }

    func timesCard(_ pal: Palette) -> some View {
        let today = store.calculator.times(on: Date())
        let next = store.calculator.nextAndPrevious(at: Date()).next.0
        return Card {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.t("todayTimes")).zainFont(19, .heavy, scale: store.fontScale)
                        .foregroundColor(pal.ink)
                    Spacer()
                    Text(store.lang == "ar" ? "الجرس = تنبيه" : "Bell = alert")
                        .zainFont(12, scale: store.fontScale).foregroundColor(pal.muted)
                }
                ForEach(Array(today.ordered.enumerated()), id: \.element.prayer) { idx, item in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(item.prayer == next ? store.theme.primary
                                          : store.theme.primary.opacity(0.12))
                                .frame(width: 34, height: 34)
                            Image(systemName: item.prayer.systemImage)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(item.prayer == next ? .white : store.theme.primary)
                        }
                        Text(store.prayerName(item.prayer))
                            .zainFont(16, item.prayer == next ? .heavy : .semibold, scale: store.fontScale)
                            .foregroundColor(pal.ink)
                        Spacer()
                        Text(timeString(item.time))
                            .zainFont(15, .semibold, scale: store.fontScale).foregroundColor(pal.muted)
                        if item.prayer.isPrayer {
                            Button {
                                store.haptic(); store.toggleBell(item.prayer)
                            } label: {
                                Image(systemName: store.bellOn(item.prayer) ? "bell.fill" : "bell.slash")
                                    .font(.system(size: 16))
                                    .foregroundColor(store.bellOn(item.prayer) ? store.theme.accent : pal.muted)
                                    .frame(width: 38, height: 38)
                            }
                            .buttonStyle(Pressable())
                        } else {
                            Color.clear.frame(width: 38, height: 38)
                        }
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 8)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(item.prayer == next ? store.theme.primary.opacity(0.10) : .clear))
                    if idx < 5 { Divider().overlay(pal.line).padding(.leading, 46) }
                }
            }
        }
    }

    func verseCard(_ pal: Palette) -> some View {
        VStack(spacing: 8) {
            Text("﴿ إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا ﴾")
                .font(.system(size: 20 * store.fontScale, weight: .semibold, design: .serif))
                .foregroundColor(.white).multilineTextAlignment(.center)
            Text(store.lang == "ar" ? "سورة النساء · ١٠٣" : "An-Nisa · 103")
                .zainFont(13, .semibold, scale: store.fontScale).foregroundColor(.white.opacity(0.85))
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
        .shadow(color: store.theme.primary.opacity(0.35), radius: 20, y: 10)
    }

    func salawatCard(_ pal: Palette) -> some View {
        let todayKey = Self.dayKey()
        let count = store.salawatDay == todayKey ? store.salawatCount : 0
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("الصلاة على النبي ﷺ").zainFont(19, .heavy, scale: store.fontScale)
                            .foregroundColor(pal.ink)
                        Text(store.lang == "ar" ? "اضغط للعدّ — الهدف ١٠٠ اليوم" : "Tap to count — goal 100 today")
                            .zainFont(13, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                    Spacer()
                    VStack(spacing: 0) {
                        Text(arabicDigits("\(count)", lang: store.lang))
                            .font(.system(size: 34 * store.fontScale, weight: .heavy, design: .rounded))
                            .foregroundColor(store.theme.primary)
                            .contentTransition(store.mCounters && store.motionOn ? .numericText() : .identity)
                        Text(arabicDigits(store.lang == "ar" ? "من ١٠٠" : "of 100", lang: store.lang))
                            .zainFont(12, scale: store.fontScale).foregroundColor(pal.muted)
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(store.theme.primary.opacity(0.14))
                        Capsule().fill(LinearGradient(colors: [store.theme.primary, store.theme.accent],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * min(Double(count) / 100, 1))
                    }
                }
                .frame(height: 10)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: count)
            }
        }
        .onTapGesture {
            store.haptic()
            if store.salawatDay != todayKey { store.salawatDay = todayKey; store.salawatCount = 0 }
            withAnimation { store.salawatCount += 1 }
            if store.salawatCount == 100 { store.showToast("أتممت ١٠٠ صلاة على النبي ﷺ اليوم") }
        }
    }

    static func dayKey() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date())
    }
}
