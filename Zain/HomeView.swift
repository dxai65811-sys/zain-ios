import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @Binding var selectedTab: AppTab
    @Binding var adhkarCategory: AdhkarCategory
    @Environment(\.scenePhase) private var scenePhase
    @State private var refreshToken = 0
    @State private var batteryLevel: Float = -1

    private let dailyReminders: [(text: String, source: String)] = [
        ("إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا", "سورة النساء — ١٠٣"),
        ("فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ", "سورة البقرة — ١٥٢"),
        ("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", "سورة الرعد — ٢٨"),
        ("أحبُّ الأعمالِ إلى اللهِ أدومُها وإن قلَّ", "متفق عليه"),
        ("وَقُل رَّبِّ زِدْنِي عِلْمًا", "سورة طه — ١١٤")
    ]

    var body: some View {
        // المواقيت تُحسب مرة عند بناء الصفحة/تغيّر الإعدادات،
        // والعدّاد وحده يتحدث كل ثانية داخل HeroCountdown.
        let now = Date()
        let calculator = settings.calculator
        let today = calculator.times(on: now)
        let (next, previous) = calculator.nextAndPrevious(at: now)
        let _ = refreshToken

        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                topBar(now: now)
                welcomeCard(now: now)
                hero(now: now, next: next, previous: previous)
                if settings.salawatEnabled {
                    salawatCard
                }
                prayerStrip(today: today, next: next, now: now)
                quickGrid(now: now)
                dailyReminder(now: now)
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 132)
        }
        .onAppear {
            batteryLevel = BatteryStore.refreshAndStore()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshToken += 1
                batteryLevel = BatteryStore.refreshAndStore()
            }
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIDevice.batteryLevelDidChangeNotification)) { _ in
            batteryLevel = BatteryStore.refreshAndStore()
        }
    }

    // MARK: - الشريط العلوي

    private func topBar(now: Date) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("زيـن")
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(LinearGradient(colors: [.white, settings.theme.gold],
                                                    startPoint: .top, endPoint: .bottom))
                Text(now.hijriText(language: settings.language))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer()
            batteryPill
            Button {
                if settings.useDeviceLocation && locationManager.isAuthorized {
                    locationManager.requestLocation()
                } else {
                    // موقع مرفوض أو مدينة يدوية: الزر يفتح الإعدادات بدل ألا يفعل شيئًا.
                    selectedTab = .settings
                }
            } label: {
                Label(settings.language.tr(settings.effectiveCityName), systemImage: "location.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
            }
            .buttonStyle(PressAnimationStyle())
            .glassCard(theme: settings.theme, cornerRadius: 999, interactive: true)
        }
        .padding(.top, 8)
    }

    private var batteryPill: some View {
        let level = batteryLevel
        return HStack(spacing: 5) {
            Image(systemName: BatteryStore.symbolName(level: level))
                .foregroundStyle(settings.theme.gold)
            Text(level >= 0 ? "\(Int(level * 100))٪" : "—")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .lightGlassCard(theme: settings.theme, cornerRadius: 999)
        .accessibilityLabel(settings.language.t("نسبة الشحن", "Battery", "Pil", "Batterie"))
    }

    // MARK: - رسالة الترحيب

    private func welcomeCard(now: Date) -> some View {
        let hour = Calendar.current.component(.hour, from: now)
        let greeting: String = {
            switch hour {
            case 5..<12: return settings.language.t("صباح النور 🌅", "Good morning 🌅", "Günaydın 🌅", "Bonjour 🌅")
            case 12..<18: return settings.language.t("أهلًا بك في زيـن", "Welcome to Zain", "Zain'e hoş geldiniz", "Bienvenue sur Zain")
            default: return settings.language.t("مساء النور 🌙", "Good evening 🌙", "İyi akşamlar 🌙", "Bonsoir 🌙")
            }
        }()
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
        let reminder = dailyReminders[dayIndex % dailyReminders.count]
        return HStack(spacing: 14) {
            Image(systemName: "hands.and.sparkles.fill")
                .font(.title2)
                .foregroundStyle(settings.theme.gold)
                .frame(width: 46, height: 52)
                .background(settings.theme.accent.opacity(0.22), in: ArchShape())
                .overlay(ArchShape().stroke(.white.opacity(0.3), lineWidth: 1))
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Text(reminder.text)
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lightGlassCard(theme: settings.theme, cornerRadius: 28)
    }

    // MARK: - بطاقة الصلاة على النبي (عند التفعيل فقط)

    private var salawatCard: some View {
        Button {
            settings.incrementSalawat()
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(settings.language.t("الصلاة على النبي ﷺ", "Salawat upon the Prophet ﷺ", "Peygamber'e salavat ﷺ", "Prière sur le Prophète ﷺ"))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("اللهم صلِّ وسلِّم على نبينا محمد ﷺ")
                        .font(.system(size: 16, design: .serif))
                        .foregroundStyle(settings.theme.gold)
                    Text(settings.language.t("اضغط للعدّ", "Tap to count", "Saymak için dokun", "Touchez pour compter"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
                Spacer()
                VStack(spacing: 2) {
                    Text("\(settings.salawatTodayCount)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text(settings.language.t("اليوم", "Today", "Bugün", "Aujourd'hui"))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(PressAnimationStyle())
        .glassCard(theme: settings.theme, cornerRadius: 28, interactive: true)
    }

    // MARK: - الهيرو السينمائي

    private func hero(now: Date, next: (Prayer, Date), previous: (Prayer, Date)?) -> some View {

        return ZStack {
            ArchShape()
                .fill(.ultraThinMaterial.opacity(0.55))
                .overlay(
                    ArchShape().stroke(
                        LinearGradient(colors: [.white.opacity(0.6), settings.theme.gold.opacity(0.7), .white.opacity(0.1)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1.6
                    )
                )
                .shadow(color: .black.opacity(0.35), radius: 16, y: 10)

            VStack(spacing: 8) {
                Label(settings.language.tr("الصلاة القادمة"), systemImage: next.0.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(settings.theme.gold)
                    .padding(.top, 34)

                Text(settings.language.tr(next.0.name))
                    .font(.system(size: 54, weight: .bold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 4)

                Text(next.1.timeText(language: settings.language))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))

                HeroCountdown(next: next, previous: previous,
                              theme: settings.theme, language: settings.language) {
                    refreshToken += 1
                }
            }
            .padding(.horizontal, 18)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - شريط المواقيت

    private func prayerStrip(today: DayPrayerTimes, next: (Prayer, Date), now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(settings.language.tr("مواقيت اليوم") + " — " + settings.language.tr(settings.effectiveCityName),
                  systemImage: "clock.fill")
                .font(.headline)
                .foregroundStyle(.white)

            HStack(spacing: 8) {
                ForEach(today.ordered, id: \.prayer) { entry in
                    let isNext = entry.prayer == next.0 && Calendar.current.isDate(entry.time, inSameDayAs: now)
                    let isPast = entry.time <= now
                    VStack(spacing: 6) {
                        Image(systemName: entry.prayer.systemImage)
                            .font(.body)
                            .foregroundStyle(isNext ? .black.opacity(0.8) : settings.theme.gold)
                        Text(settings.language.tr(entry.prayer.name))
                            .font(.caption2.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(entry.time.timeText(language: settings.language))
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .foregroundStyle(isNext ? .black.opacity(0.85) : .white.opacity(isPast ? 0.45 : 0.95))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        isNext
                            ? AnyShapeStyle(LinearGradient(colors: [settings.theme.gold, settings.theme.accent],
                                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                            : AnyShapeStyle(Color.white.opacity(0.06)),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(.white.opacity(isNext ? 0 : 0.14), lineWidth: 1)
                    )
                    .shadow(color: isNext ? settings.theme.gold.opacity(0.55) : .clear, radius: 12)
                }
            }
            .padding(12)
            .lightGlassCard(theme: settings.theme, cornerRadius: 28)
        }
    }

    // MARK: - شبكة سريعة

    private func quickGrid(now: Date) -> some View {
        let hour = Calendar.current.component(.hour, from: now)
        let isMorning = hour >= 3 && hour < 13
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

        return LazyVGrid(columns: columns, spacing: 12) {
            quickTile(title: isMorning ? settings.language.tr("أذكار الصباح") : settings.language.tr("أذكار المساء"),
                      systemImage: isMorning ? "sunrise.fill" : "moon.stars.fill") {
                adhkarCategory = isMorning ? .morning : .evening
                selectedTab = .adhkar
            }
            quickTile(title: settings.language.tr("أذكار بعد الصلاة"),
                      systemImage: "hands.and.sparkles.fill") {
                adhkarCategory = .afterPrayer
                selectedTab = .adhkar
            }
            quickTile(title: settings.language.tr("السبحة"), systemImage: "circle.circle.fill") {
                selectedTab = .tasbeeh
            }
            quickTile(title: settings.language.tr("اتجاه القبلة"),
                      systemImage: "location.north.circle.fill") {
                selectedTab = .qibla
            }
        }
    }

    private func quickTile(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(settings.theme.gold)
                    .frame(width: 52, height: 52)
                    .background(settings.theme.accent.opacity(0.22), in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.25), lineWidth: 1))
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(PressAnimationStyle())
        .lightGlassCard(theme: settings.theme, cornerRadius: 26)
    }

    // MARK: - تذكير اليوم

    private func dailyReminder(now: Date) -> some View {
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
        let reminder = dailyReminders[dayIndex % dailyReminders.count]

        return VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(settings.theme.gold)
            Text(reminder.text)
                .font(.system(size: 23, weight: .medium, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineSpacing(9)
            Text(reminder.source + "  •  " + now.gregorianText(language: settings.language))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 22)
        .padding(.vertical, 24)
        .lightGlassCard(theme: settings.theme, cornerRadius: 30)
    }

    private var footer: some View {
        Text(settings.language.tr("المواقيت محسوبة فلكيًا على جهازك بطريقة") + " "
             + settings.language.tr(settings.method.name) + " "
             + settings.language.tr("وقد تختلف دقيقة عن مسجدك المحلي."))
            .font(.caption)
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
    }
}

/// نسبة الشحن: تُقرأ عند فتح التطبيق/تغيّرها فقط، وتُحفظ في App Group للويدجت
/// عند تغيّرها فعليًا — لا كتابة في التخزين كل ثانية.
enum BatteryStore {
    @discardableResult
    static func refreshAndStore() -> Float {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        guard level >= 0 else { return level }
        let defaults = SharedStore.defaults
        let saved = defaults.object(forKey: "zain.batteryLevel") as? Double
        let savedAt = defaults.object(forKey: "zain.batteryUpdatedAt") as? Double ?? 0
        let stale = Date().timeIntervalSince1970 - savedAt > 15 * 60
        if saved == nil || abs((saved ?? 0) - Double(level)) >= 0.01 || stale {
            defaults.set(Double(level), forKey: "zain.batteryLevel")
            defaults.set(Date().timeIntervalSince1970, forKey: "zain.batteryUpdatedAt")
        }
        return level
    }

    static func symbolName(level: Float) -> String {
        switch level {
        case ..<0: return "battery.0percent"
        case ..<0.15: return "battery.25percent"
        case ..<0.45: return "battery.50percent"
        case ..<0.8: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}

/// العدّاد وقوس التقدّم وحدهما يتحدثان كل ثانية، لا الصفحة كلها.
struct HeroCountdown: View {
    let next: (Prayer, Date)
    let previous: (Prayer, Date)?
    let theme: AppTheme
    let language: AppLanguage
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

            VStack(spacing: 8) {
                Text(countdownText(until: next.1, from: now))
                    .font(.system(size: 50, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .foregroundStyle(LinearGradient(colors: [.white, theme.gold],
                                                    startPoint: .top, endPoint: .bottom))

                Text(language.tr("متبقّي على الأذان"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))

                ZStack {
                    Circle()
                        .trim(from: 0.08, to: 0.42)
                        .stroke(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(90))
                    Circle()
                        .trim(from: 0.08, to: 0.08 + 0.34 * progress)
                        .stroke(LinearGradient(colors: [theme.accent, theme.gold],
                                               startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(90))
                }
                .frame(width: 210, height: 84)
                .offset(y: 30)
                .clipped()

                if let previous {
                    Text(language.tr("السابقة") + ": " + language.tr(previous.0.name)
                         + " " + previous.1.timeText(language: language)
                         + "  •  \(Int(progress * 100))% " + language.tr("من الوقت انقضى"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.bottom, 20)
                } else {
                    Spacer().frame(height: 20)
                }
            }
            .onChange(of: now >= next.1) { _, expired in
                if expired { onExpire() }
            }
        }
    }
}
