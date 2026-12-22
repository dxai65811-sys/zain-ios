import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    @Binding var tab: AppTab
    @Binding var phase: DayPhase

    @State private var today: DayPrayerTimes?
    @State private var next: (Prayer, Date)?
    @State private var previous: (Prayer, Date)?
    @State private var battery: Float = -1

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                header
                if let next {
                    hero(next: next)
                }
                if let today {
                    prayerList(today)
                }
                quickActions
                if settings.salawatEnabled {
                    salawatCard
                }
                verseCard
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 118)
        }
        .onAppear { refresh() }
        .onChange(of: settings.method) { _, _ in refresh() }
        .onChange(of: settings.madhab) { _, _ in refresh() }
        .onChange(of: settings.manualCity) { _, _ in refresh() }
        .onChange(of: settings.useDeviceLocation) { _, _ in refresh() }
        .onChange(of: settings.deviceCoordinate?.latitude) { _, _ in refresh() }
    }

    private func refresh() {
        let calc = settings.calculator
        let now = Date()
        let times = calc.times(on: now)
        today = times
        let pair = calc.nextAndPrevious(at: now)
        next = pair.next
        previous = pair.previous
        phase = DayPhase.forTimes(times, now: now)
        battery = BatteryStore.refreshAndStore()
    }

    // MARK: - الترويسة والترحيب

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            return lang.t("صباح النور", "Good morning", "Günaydın", "Bonjour")
        case 12..<18:
            return lang.t("أهلًا بك في زيـن", "Welcome to Zain", "Zain'e hoş geldiniz", "Bienvenue sur Zain")
        default:
            return lang.t("مساء النور", "Good evening", "İyi akşamlar", "Bonsoir")
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(Date().hijriText(language: lang) + " هـ")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.gold)
                Text(Date().gregorianText(language: lang))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                Button {
                    haptic()
                    withAnimation { tab = .settings }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "location.fill")
                            .font(.caption2)
                        Text(lang.tr(settings.effectiveCityName))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .glassSurface(radius: 999, interactive: true)
                }
                .buttonStyle(PressAnimationStyle())

                if battery >= 0 {
                    HStack(spacing: 4) {
                        Image(systemName: BatteryStore.symbolName(level: battery))
                            .font(.caption)
                        Text("\(Int(battery * 100))%")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .lightGlass(radius: 999)
                }
            }
        }
    }

    // MARK: - هيرو الصلاة القادمة

    private func hero(next: (Prayer, Date)) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: next.0.systemImage)
                    .foregroundStyle(theme.gold)
                Text(lang.tr("الصلاة القادمة"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(next.1.timeText(language: lang))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            Text(lang.tr(next.0.name))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)

            CountdownView(next: next, previous: previous, theme: theme, lang: lang) {
                refresh()
            }
        }
        .padding(22)
        .glassSurface(radius: 32, tint: theme.accent)
    }

    // MARK: - مواقيت اليوم

    private func prayerList(_ times: DayPrayerTimes) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(times.ordered.enumerated()), id: \.element.prayer) { index, item in
                let isNext = next?.0 == item.prayer && Calendar.current.isDateInToday(item.time)
                let passed = item.time <= Date()
                HStack(spacing: 12) {
                    Image(systemName: item.prayer.systemImage)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(isNext ? theme.gold : Color.secondary)
                        .frame(width: 34, height: 34)
                        .background {
                            Circle().fill((isNext ? theme.gold : Color.secondary).opacity(0.14))
                        }
                    Text(lang.tr(item.prayer.name))
                        .font(.body.weight(isNext ? .bold : .medium))
                        .foregroundStyle(passed && !isNext ? Color.secondary : Color.primary)
                    if isNext {
                        Text(lang.tr("القادمة"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.black.opacity(0.75))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(theme.gold))
                    }
                    Spacer()
                    if passed && !isNext && item.prayer.isPrayer {
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(theme.accent)
                    }
                    Text(item.time.timeText(language: lang))
                        .font(.body.weight(isNext ? .bold : .semibold))
                        .monospacedDigit()
                        .foregroundStyle(passed && !isNext ? Color.secondary : Color.primary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background {
                    if isNext {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(theme.gold.opacity(0.13))
                            .padding(.horizontal, 6)
                    }
                }
                if index < times.ordered.count - 1 {
                    Divider()
                        .opacity(0.35)
                        .padding(.leading, 62)
                }
            }
        }
        .padding(.vertical, 8)
        .glassSurface(radius: 28)
    }

    // MARK: - إجراءات سريعة

    private var quickActions: some View {
        HStack(spacing: 12) {
            actionButton(icon: "book.fill", title: lang.tr("الأذكار"),
                         color: Color(red: 0.16, green: 0.68, blue: 0.50)) { tab = .adhkar }
            actionButton(icon: "circle.grid.3x3.fill", title: lang.tr("السبحة"),
                         color: Color(red: 0.85, green: 0.55, blue: 0.20)) { tab = .tasbeeh }
            actionButton(icon: "location.north.fill", title: lang.tr("القبلة"),
                         color: Color(red: 0.20, green: 0.55, blue: 0.95)) { tab = .qibla }
            actionButton(icon: "gearshape.fill", title: lang.tr("الإعدادات"),
                         color: Color(red: 0.55, green: 0.45, blue: 0.95)) { tab = .settings }
        }
    }

    private func actionButton(icon: String, title: String, color: Color,
                              action: @escaping () -> Void) -> some View {
        Button {
            haptic()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) { action() }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(color)
                    .frame(width: 46, height: 46)
                    .background {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(color.opacity(0.15))
                    }
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .glassSurface(radius: 24, interactive: true)
        }
        .buttonStyle(PressAnimationStyle())
    }

    // MARK: - الصلاة على النبي (اختياري)

    private var salawatCard: some View {
        Button {
            haptic(.medium)
            settings.incrementSalawat()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "heart.fill")
                    .font(.title3)
                    .foregroundStyle(Color(red: 0.92, green: 0.38, blue: 0.50))
                    .frame(width: 48, height: 48)
                    .background {
                        Circle().fill(Color(red: 0.92, green: 0.38, blue: 0.50).opacity(0.15))
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text("اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    Text(lang.t("اضغط مع كل صلاة على النبي",
                                "Tap with each salawat",
                                "Her salavat için dokunun",
                                "Touchez à chaque salawat"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(settings.salawatTodayCount)")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(theme.gold)
            }
            .padding(18)
            .glassSurface(radius: 28, interactive: true)
        }
        .buttonStyle(PressAnimationStyle())
    }

    private var verseCard: some View {
        VStack(spacing: 8) {
            Text("«إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا»")
                .font(.system(size: 19, weight: .medium, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .lineSpacing(6)
            Text(lang.t("سورة النساء — ١٠٣", "An-Nisa — 103", "Nisa — 103", "An-Nisa — 103"))
                .font(.caption)
                .foregroundStyle(theme.gold)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .lightGlass(radius: 28)
    }

    private var footer: some View {
        Text(lang.tr("المواقيت محسوبة فلكيًا على جهازك بطريقة") + " "
             + lang.tr(settings.method.name) + "، "
             + lang.tr("وقد تختلف دقيقة عن مسجدك المحلي."))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }
}

/// العدّاد وشريط التقدّم وحدهما يتحدثان كل ثانية — لا الصفحة كلها.
struct CountdownView: View {
    let next: (Prayer, Date)
    let previous: (Prayer, Date)?
    let theme: AppTheme
    let lang: AppLanguage
    let onExpire: () -> Void

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            let now = context.date
            let progress: Double = {
                guard let previous else { return 0 }
                let total = next.1.timeIntervalSince(previous.1)
                guard total > 0 else { return 0 }
                return min(1, max(0, now.timeIntervalSince(previous.1) / total))
            }()

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(countdownText(until: next.1, from: now))
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(LinearGradient(
                            colors: [theme.gold, theme.accent],
                            startPoint: .leading, endPoint: .trailing))
                    Text(lang.tr("متبقّي على الأذان"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.10))
                        Capsule()
                            .fill(LinearGradient(colors: [theme.accent, theme.gold],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(10, geo.size.width * progress))
                    }
                }
                .frame(height: 8)

                if let previous {
                    Text(lang.tr("السابقة") + ": " + lang.tr(previous.0.name) + " "
                         + previous.1.timeText(language: lang)
                         + "  •  \(Int(progress * 100))% " + lang.tr("من الوقت انقضى"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .onChange(of: now >= next.1) { _, expired in
                if expired { onExpire() }
            }
        }
    }
}
