import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @Binding var selectedTab: AppTab
    @Binding var adhkarCategory: AdhkarCategory

    private let dailyReminders: [(text: String, source: String)] = [
        ("إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا", "سورة النساء — ١٠٣"),
        ("فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ", "سورة البقرة — ١٥٢"),
        ("أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ", "سورة الرعد — ٢٨"),
        ("أحبُّ الأعمالِ إلى اللهِ أدومُها وإن قلَّ", "متفق عليه"),
        ("وَقُل رَّبِّ زِدْنِي عِلْمًا", "سورة طه — ١١٤")
    ]

    var body: some View {
        ZStack {
            AppBackground(theme: settings.theme)

            TimelineView(.periodic(from: Date(), by: 1)) { context in
                let now = context.date
                let calculator = settings.calculator
                let today = calculator.times(on: now)
                let (next, previous) = calculator.nextAndPrevious(at: now)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header(now: now)
                        nextPrayerCard(now: now, next: next, previous: previous)
                        quickActions(now: now)
                        prayerList(today: today, next: next, now: now)
                        dailyReminder(now: now)
                        footer
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }
            }
        }
    }

    // MARK: - الترويسة

    private func header(now: Date) -> some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("زيـن")
                    .font(.system(size: 40, weight: .bold, design: .serif))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, settings.theme.gold],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                Text("Zain")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.65))
                Spacer()
                Button {
                    if settings.useDeviceLocation {
                        locationManager.requestLocation()
                    }
                } label: {
                    Label(settings.language.tr(settings.effectiveCityName), systemImage: "location.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                }
                .buttonStyle(PressAnimationStyle())
                .glassCard(theme: settings.theme, cornerRadius: 999, interactive: true)
            }

            HStack {
                Text(now.hijriText(language: settings.language))
                Text("•")
                Text(now.gregorianText(language: settings.language))
                Spacer()
            }
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.75))
        }
        .padding(.top, 10)
    }

    // MARK: - الصلاة القادمة والعدّاد

    private func nextPrayerCard(
        now: Date,
        next: (Prayer, Date),
        previous: (Prayer, Date)?
    ) -> some View {
        let progress: Double = {
            guard let previous else { return 0 }
            let total = next.1.timeIntervalSince(previous.1)
            guard total > 0 else { return 0 }
            return min(1, max(0, now.timeIntervalSince(previous.1) / total))
        }()

        return VStack(spacing: 14) {
            HStack {
                Label(settings.language.tr("الصلاة القادمة"), systemImage: next.0.systemImage)
                    .font(.headline)
                    .foregroundStyle(settings.theme.gold)
                Spacer()
                Text(next.1.timeText(language: settings.language))
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.85))
            }

            Text(settings.language.tr(next.0.name))
                .font(.system(size: 52, weight: .bold, design: .serif))
                .foregroundStyle(.white)

            VStack(spacing: 2) {
                Text(settings.language.tr("متبقّي على الأذان"))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                Text(countdownText(until: next.1, from: now))
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
            }

            ProgressView(value: progress)
                .tint(settings.theme.gold)
                .scaleEffect(x: 1, y: 1.6, anchor: .center)

            if let previous {
                HStack {
                    Text(settings.language.tr("السابقة") + ": " + settings.language.tr(previous.0.name) + " " + previous.1.timeText(language: settings.language))
                    Spacer()
                    Text("\(Int(progress * 100))% " + settings.language.tr("من الوقت انقضى"))
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
            }
        }
        .padding(22)
        .glassCard(theme: settings.theme, cornerRadius: 30)
    }

    // MARK: - إجراءات سريعة

    private func quickActions(now: Date) -> some View {
        let hour = Calendar.current.component(.hour, from: now)
        let isMorning = hour >= 3 && hour < 13

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                GlassChip(
                    theme: settings.theme,
                    title: isMorning ? settings.language.tr("أذكار الصباح") : settings.language.tr("أذكار المساء"),
                    systemImage: isMorning ? "sunrise.fill" : "moon.stars.fill"
                ) {
                    adhkarCategory = isMorning ? .morning : .evening
                    selectedTab = .adhkar
                }
                GlassChip(theme: settings.theme, title: settings.language.tr("السبحة"), systemImage: "circle.circle.fill") {
                    selectedTab = .tasbeeh
                }
                GlassChip(theme: settings.theme, title: settings.language.tr("اتجاه القبلة"), systemImage: "location.north.circle.fill") {
                    selectedTab = .qibla
                }
                GlassChip(theme: settings.theme, title: settings.language.tr("أذكار بعد الصلاة"), systemImage: "hands.and.sparkles.fill") {
                    adhkarCategory = .afterPrayer
                    selectedTab = .adhkar
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    // MARK: - قائمة المواقيت

    private func prayerList(today: DayPrayerTimes, next: (Prayer, Date), now: Date) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(settings.language.tr("مواقيت اليوم") + " — " + settings.language.tr(settings.effectiveCityName), systemImage: "clock.fill")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.bottom, 8)

            ForEach(today.ordered, id: \.prayer) { entry in
                let isNext = entry.prayer == next.0 && Calendar.current.isDate(entry.time, inSameDayAs: now)
                let isPast = entry.time <= now

                HStack(spacing: 14) {
                    Image(systemName: entry.prayer.systemImage)
                        .font(.title3)
                        .foregroundStyle(isNext ? settings.theme.gold : .white.opacity(isPast ? 0.4 : 0.8))
                        .frame(width: 32)

                    Text(settings.language.tr(entry.prayer.name))
                        .font(.body.weight(isNext ? .bold : .regular))
                        .foregroundStyle(.white.opacity(isPast && !isNext ? 0.5 : 1))

                    if isNext {
                        Text(settings.language.tr("القادمة"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.black.opacity(0.75))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(settings.theme.gold, in: Capsule())
                    }

                    Spacer()

                    Text(entry.time.timeText(language: settings.language))
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(isNext ? settings.theme.gold : .white.opacity(isPast ? 0.5 : 0.95))
                }
                .padding(.vertical, 11)
                .padding(.horizontal, 14)
                .background(
                    isNext ? Color.white.opacity(0.10) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )

                if entry.prayer != .isha {
                    Divider().overlay(Color.white.opacity(0.10))
                }
            }
        }
        .padding(18)
        .glassCard(theme: settings.theme, cornerRadius: 26)
    }

    // MARK: - تذكير اليوم

    private func dailyReminder(now: Date) -> some View {
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
        let reminder = dailyReminders[dayIndex % dailyReminders.count]

        return VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(settings.theme.gold)
            Text(reminder.text)
                .font(.system(size: 22, weight: .medium, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineSpacing(8)
            Text(reminder.source)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .glassCard(theme: settings.theme, cornerRadius: 26)
    }

    private var footer: some View {
        Text(settings.language.tr("المواقيت محسوبة فلكيًا على جهازك بطريقة") + " " + settings.language.tr(settings.method.name) + " " + settings.language.tr("وقد تختلف دقيقة عن مسجدك المحلي."))
            .font(.caption)
            .foregroundStyle(.white.opacity(0.55))
            .multilineTextAlignment(.center)
    }
}
