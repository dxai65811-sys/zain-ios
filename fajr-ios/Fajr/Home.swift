import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var showFriday = false
    @State private var showQibla = false
    @State private var showSearch = false
    @State private var showAssistant = false
    @State private var showStudio = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    header.cardMotion(0)
                    nextPrayerCard.cardMotion(1)
                    quickSections.cardMotion(2)
                    AchievementCard().cardMotion(3)
                    toolsRow.cardMotion(3)
                    noorDay.cardMotion(3)
                    wardCard.cardMotion(4)
                    ayahCard.cardMotion(5)
                    duasSection.cardMotion(6)
                    Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                        .font(store.font(12))
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.top, 14).padding(.bottom, 104)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("فجر")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showFriday) { FridaySheet() }
            .sheet(isPresented: $showSearch) { QuickSearchSheet() }
            .sheet(isPresented: $showAssistant) { AssistantSheet() }
            .sheet(isPresented: $showStudio) { StudioSheet() }
            .sheet(isPresented: $showQibla) {
                NavigationStack { QiblaView() }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(store.font(26, .bold))
            Text(dateLine)
                .font(store.font(14))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour < 12 ? "صباح النور 🌅" : "مساء النور 🌙"
    }
    private var dateLine: String {
        switch store.dateFormat {
        case "hijri": return hijriString(Date(), timeZone: store.city.timeZone)
        case "gregorian": return gregorianString(Date(), timeZone: store.city.timeZone)
        default: return hijriString(Date(), timeZone: store.city.timeZone)
            + " • " + gregorianString(Date(), timeZone: store.city.timeZone)
        }
    }

    private var nextPrayerCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let next = store.nextPrayer(at: context.date)
            let remaining = max(0, next.1.timeIntervalSince(context.date))
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(store.t("nextPrayer"), systemImage: next.0.systemImage)
                        .font(store.font(14, .semibold))
                        .foregroundColor(.white.opacity(0.9))
                    Spacer()
                    Label(store.cityName, systemImage: "location.fill")
                        .font(store.font(13))
                        .foregroundColor(.white.opacity(0.85))
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(store.t(next.0.rawValue))
                        .font(store.font(40, .bold))
                        .foregroundColor(.white)
                    Text(store.timeString(next.1))
                        .font(store.font(20, .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
                HStack(spacing: 10) {
                    countdownTile(value: Int(remaining) / 3600, label: "ساعة")
                    countdownTile(value: (Int(remaining) % 3600) / 60, label: "دقيقة")
                    countdownTile(value: Int(remaining) % 60, label: "ثانية")
                    Spacer()
                    Button {
                        store.tab = 1
                    } label: {
                        Text("كل المواقيت")
                            .font(store.font(14, .bold))
                            .foregroundColor(store.palette.primary)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .background(Capsule().fill(Color.white))
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: CGFloat(store.cardRadius) + 6, style: .continuous)
                    .fill(LinearGradient(colors: [store.palette.primary, store.palette.accent],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .shadow(color: store.palette.primary.opacity(0.35), radius: 16, y: 8)
            )
        }
    }
    private func countdownTile(value: Int, label: String) -> some View {
        VStack(spacing: 2) {
            Text(String(format: "%02d", value))
                .font(store.font(22, .bold))
                .foregroundColor(.white)
                .monospacedDigit()
                .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
            Text(label).font(store.font(11)).foregroundColor(.white.opacity(0.85))
        }
        .frame(width: 62, height: 58)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.18)))
    }

    private var quickSections: some View {
        let items: [(String, String, Color, Int)] = [
            ("المواقيت", "clock.fill", hexColor(0x0B5CAD), 1),
            ("المصحف", "book.fill", hexColor(0x0E8A6D), 2),
            ("الأذكار", "hands.sparkles.fill", hexColor(0xE8842C), 3),
            ("الإعدادات", "gearshape.fill", hexColor(0x6D4AC8), 4)
        ]
        return HStack(spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button { store.tab = item.3 } label: {
                    VStack(spacing: 8) {
                        Image(systemName: item.1)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 50, height: 50)
                            .background(RoundedRectangle(cornerRadius: 16).fill(item.2))
                        Text(item.0).font(store.font(13, .semibold)).foregroundColor(.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(PressStyle())
                .fajrCard(store)
            }
        }
    }

    private var noorDay: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("نور يومك").font(store.font(19, .bold))
            HStack(alignment: .top, spacing: 12) {
                Button { store.addSalawat() } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("الصلاة على النبي ﷺ", systemImage: "heart.fill")
                            .font(store.font(14, .bold)).foregroundColor(.white)
                        Text(store.salawatText)
                            .font(store.ayahFont(16)).foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(store.salawatToday())")
                                .font(store.font(34, .bold)).foregroundColor(.white)
                                .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
                            Text("من \(store.salawatGoal)")
                                .font(store.font(13)).foregroundColor(.white.opacity(0.85))
                        }
                        ProgressView(value: Double(min(store.salawatToday(), store.salawatGoal)),
                                     total: Double(max(store.salawatGoal, 1)))
                            .tint(.white)
                        Text("اضغط للعدّ").font(store.font(12)).foregroundColor(.white.opacity(0.85))
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                        .fill(LinearGradient(colors: [hexColor(0x6D4AC8), hexColor(0x9B5DE5)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)))
                }
                .buttonStyle(PressStyle())
                VStack(spacing: 12) {
                    Button { showQibla = true } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().stroke(Color.secondary.opacity(0.3), lineWidth: 2)
                                    .frame(width: 58, height: 58)
                                Image(systemName: "location.north.fill")
                                    .foregroundColor(store.palette.accent)
                                    .rotationEffect(.degrees(store.calculator.qiblaBearing))
                                Text("ش").font(store.font(10, .bold)).offset(y: -22)
                            }
                            Text("القبلة \(Int(store.calculator.qiblaBearing.rounded()))°")
                                .font(store.font(13, .semibold)).foregroundColor(.primary)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(PressStyle()).fajrCard(store)
                    Button { showFriday = true } label: {
                        VStack(spacing: 5) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 24)).foregroundColor(hexColor(0x0E8A6D))
                            Text("الجمعة القادمة")
                                .font(store.font(13, .bold)).foregroundColor(.primary)
                            Text(fridayText)
                                .font(store.font(12)).foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(PressStyle()).fajrCard(store)
                }
                .frame(width: 132)
            }
        }
    }
    private var toolsRow: some View {
        HStack(spacing: 12) {
            toolButton("بحث سريع", "magnifyingglass", hexColor(0x0B5CAD)) { showSearch = true }
            toolButton("مساعد فجر", "sparkles", hexColor(0x9B5DE5)) { showAssistant = true }
            toolButton("استوديو فجر", "video.fill", hexColor(0xE8842C)) { showStudio = true }
        }
    }
    private func toolButton(_ title: String, _ icon: String, _ color: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white).frame(width: 50, height: 50)
                    .background(RoundedRectangle(cornerRadius: 16).fill(color))
                Text(title).font(store.font(13, .semibold)).foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
        }
        .buttonStyle(PressStyle()).fajrCard(store)
    }
    private var fridayText: String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.city.timeZone
        let today = cal.component(.weekday, from: Date())
        let days = (6 - today + 7) % 7
        if days == 0 { return "اليوم الجمعة" }
        let date = cal.date(byAdding: .day, value: days, to: Date()) ?? Date()
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar")
        f.timeZone = store.city.timeZone
        f.dateFormat = "d MMMM"
        return "بعد \(days) \(days == 1 ? "يوم" : "أيام") • \(f.string(from: date))"
    }

    private var wardCard: some View {
        let hour = Calendar.current.component(.hour, from: Date())
        let morning = hour < 15
        let category = FajrData.categories[morning ? 0 : 1]
        return Button { store.tab = 3 } label: {
            HStack(spacing: 14) {
                Image(systemName: category.icon)
                    .font(.system(size: 26)).foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(RoundedRectangle(cornerRadius: 18).fill(category.color))
                VStack(alignment: .leading, spacing: 4) {
                    Text("وِردك الآن: \(category.title)")
                        .font(store.font(17, .bold)).foregroundColor(.primary)
                    Text("\(category.items.count) أذكار • ابدأ وِردك")
                        .font(store.font(13)).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundColor(.secondary)
            }
            .padding(16)
        }
        .buttonStyle(PressStyle()).fajrCard(store)
    }

    private var ayahCard: some View {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let ayah = FajrData.ayahs[day % FajrData.ayahs.count]
        return VStack(alignment: .leading, spacing: 10) {
            Label("آية اليوم", systemImage: "sparkles")
                .font(store.font(14, .bold)).foregroundColor(store.palette.accent)
            Text(ayah.0)
                .font(store.ayahFont(23))
                .lineSpacing(CGFloat(store.lineSpacing))
            Text(ayah.1).font(store.font(13)).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .fajrCard(store)
    }

    private var duasSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("أدعية مختارة").font(store.font(19, .bold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(FajrData.duas.enumerated()), id: \.offset) { _, dua in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(dua.0).font(store.font(15, .bold))
                                .foregroundColor(store.palette.primary)
                            Text(dua.1).font(store.ayahFont(17))
                                .lineSpacing(CGFloat(store.lineSpacing))
                        }
                        .frame(width: 250, alignment: .leading)
                        .padding(16)
                        .fajrCard(store)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

struct FridaySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("سنن يوم الجمعة") {
                    ForEach(FajrData.fridaySunan, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle.fill")
                            .font(store.font(16))
                    }
                }
            }
            .navigationTitle("يوم الجمعة")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
