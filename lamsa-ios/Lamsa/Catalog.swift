import SwiftUI
import UIKit

enum WidgetKind: String {
    case analogClock, analogGold, digitalClock, digitalSilver, hijri, calendar, dateBig
    case prayer, prayerList, quote, dhikr, battery, countdown, photo, tasbeeh
    case progress, custom, moon, storage
}

/// كل عنصر في المعرض ويدجت حقيقي موجود في الامتداد بنفس الاسم.
struct WidgetItem: Identifiable, Hashable {
    let id: String
    let name: String          // اسم المعرض
    let widgetName: String    // الاسم الذي يظهر عند الإضافة من الشاشة الرئيسية
    let category: String
    let kind: WidgetKind
    let isNew: Bool
    let families: String      // الأحجام الحقيقية المدعومة
    let colors: [String]
    var gradient: LinearGradient {
        LinearGradient(colors: colors.map { Color(hex: $0) },
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// أحجام الويدجت الحقيقية بأبعادها الفعلية.
enum WidgetSizeKind: String, CaseIterable {
    case all, small, medium, large, lock
    var title: String {
        switch self {
        case .all: return "كل الأحجام"
        case .small: return "صغير"
        case .medium: return "متوسط"
        case .large: return "كبير"
        case .lock: return "شاشة القفل"
        }
    }
    var icon: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .small: return "square"
        case .medium: return "rectangle"
        case .large: return "square.fill"
        case .lock: return "lock.fill"
        }
    }
    /// نسبة العرض للارتفاع الفعلية تقريبًا على آيفون.
    var aspect: CGFloat {
        switch self {
        case .small: return 1.0
        case .medium: return 2.12
        case .large: return 0.95
        case .lock: return 2.12
        case .all: return 1.0
        }
    }
}

extension WidgetItem {
    func supports(_ size: WidgetSizeKind) -> Bool {
        switch size {
        case .all: return true
        case .small: return families.contains("صغير")
        case .medium: return families.contains("متوسط")
        case .large: return families.contains("كبير")
        case .lock: return families.contains("قفل")
        }
    }
    /// الحجم المعروض في «كل الأحجام» حتى تظهر الأبعاد المتنوعة فعليًا.
    var displaySize: WidgetSizeKind {
        switch id {
        case "prayer-next", "digital-glass", "prayer-list", "progress-year": return .medium
        case "quote-verse", "calendar-month", "hijri-calligraphy": return .large
        default: return .small
        }
    }
}

enum Catalog {
    static let categories = ["الأكثر اختيارًا", "الكل", "جديد", "ساعة", "رقمي", "تاريخ", "تقويم",
                             "صلاة", "اقتباسات", "صور", "مسبحة", "النظام"]
    static let items: [WidgetItem] = [
        .init(id: "analog-silver", name: "ساعة فضية", widgetName: "ساعة لمسة", category: "ساعة", kind: .analogClock, isNew: false, families: "صغير ومتوسط وكبير وقفل", colors: ["23272F", "0B0D10"]),
        .init(id: "analog-gold", name: "ساعة ذهبية", widgetName: "ساعة ذهبية", category: "ساعة", kind: .analogGold, isNew: true, families: "صغير ومتوسط وكبير", colors: ["3A2C12", "120D04"]),
        .init(id: "digital-glass", name: "رقمية زجاجية", widgetName: "رقمية زجاجية", category: "رقمي", kind: .digitalClock, isNew: true, families: "صغير ومتوسط وكبير وقفل", colors: ["1D4ED8", "7C3AED"]),
        .init(id: "digital-silver", name: "رقمية فضية", widgetName: "رقمية فضية", category: "رقمي", kind: .digitalSilver, isNew: false, families: "صغير ومتوسط وكبير", colors: ["2A2E36", "0B0D10"]),
        .init(id: "hijri-calligraphy", name: "هجري بخط عربي", widgetName: "هجري لمسة", category: "تاريخ", kind: .hijri, isNew: false, families: "صغير ومتوسط وكبير وقفل", colors: ["123B2A", "06150E"]),
        .init(id: "date-big", name: "تاريخ مختصر", widgetName: "تاريخ لمسة", category: "تاريخ", kind: .dateBig, isNew: true, families: "صغير ومتوسط وكبير وقفل", colors: ["23272F", "0B0D10"]),
        .init(id: "calendar-month", name: "تقويم الشهر", widgetName: "تقويم لمسة", category: "تقويم", kind: .calendar, isNew: false, families: "متوسط وكبير", colors: ["23272F", "0B0D10"]),
        .init(id: "moon-phase", name: "أطوار القمر", widgetName: "قمر لمسة", category: "تقويم", kind: .moon, isNew: true, families: "صغير ومتوسط وكبير وقفل", colors: ["312E81", "0B0920"]),
        .init(id: "prayer-next", name: "الصلاة القادمة", widgetName: "صلاة لمسة", category: "صلاة", kind: .prayer, isNew: false, families: "صغير ومتوسط وكبير وقفل", colors: ["0F3D2E", "04120C"]),
        .init(id: "prayer-list", name: "مواقيت اليوم", widgetName: "مواقيت لمسة", category: "صلاة", kind: .prayerList, isNew: true, families: "متوسط وكبير", colors: ["23272F", "0B0D10"]),
        .init(id: "quote-verse", name: "آية اليوم", widgetName: "آية اليوم", category: "اقتباسات", kind: .quote, isNew: false, families: "صغير ومتوسط وكبير وقفل", colors: ["3B2F12", "141003"]),
        .init(id: "quote-dhikr", name: "ذكر اليوم", widgetName: "ذكر لمسة", category: "اقتباسات", kind: .dhikr, isNew: true, families: "صغير ومتوسط وكبير وقفل", colors: ["123B2A", "06150E"]),
        .init(id: "battery-ring", name: "حلقة الشحن", widgetName: "شحن لمسة", category: "النظام", kind: .battery, isNew: false, families: "صغير ومتوسط وقفل", colors: ["23272F", "0B0D10"]),
        .init(id: "storage-bars", name: "مساحة التخزين", widgetName: "تخزين لمسة", category: "النظام", kind: .storage, isNew: true, families: "صغير ومتوسط وكبير", colors: ["23272F", "0B0D10"]),
        .init(id: "progress-year", name: "تقدم السنة", widgetName: "تقدم لمسة", category: "النظام", kind: .progress, isNew: true, families: "صغير ومتوسط وكبير وقفل", colors: ["134E4A", "04211E"]),
        .init(id: "tasbeeh-beads", name: "مسبحة ذهبية", widgetName: "مسبحة لمسة", category: "مسبحة", kind: .tasbeeh, isNew: false, families: "صغير ومتوسط وكبير", colors: ["3A2C12", "120D04"]),
        .init(id: "countdown-ramadan", name: "عدّاد مناسبة", widgetName: "عدّاد لمسة", category: "تاريخ", kind: .countdown, isNew: false, families: "صغير ومتوسط وكبير وقفل", colors: ["0F766E", "04211E"]),
        .init(id: "photo-memory", name: "صورة ذكرياتي", widgetName: "صورة لمسة", category: "صور", kind: .photo, isNew: true, families: "صغير ومتوسط وكبير", colors: ["F59E0B", "7C2D12"]),
        .init(id: "custom-mine", name: "ويدجتي المخصص", widgetName: "ويدجتي المخصص", category: "اقتباسات", kind: .custom, isNew: false, families: "صغير ومتوسط وكبير", colors: ["1D4ED8", "0B1026"])
    ]
    static func filtered(_ category: String, search: String) -> [WidgetItem] {
        items.filter { item in
            let catOK: Bool
            switch category {
            case "الكل": catOK = true
            case "الأكثر اختيارًا": catOK = ["analog-silver", "digital-glass", "prayer-next", "hijri-calligraphy", "quote-verse", "battery-ring"].contains(item.id)
            case "جديد": catOK = item.isNew
            default: catOK = item.category == category
            }
            let searchOK = search.isEmpty || item.name.contains(search) || item.category.contains(search)
            return catOK && searchOK
        }
    }
}

/// معاينة ويدجت مربعة. الوقت يأتي من مؤقت واحد مشترك في المعرض، لا مؤقت لكل كارت.
struct WidgetPreview: View {
    let item: WidgetItem
    var now: Date = Date()
    var sizeKind: WidgetSizeKind = .small
    @EnvironmentObject var state: AppState

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous).fill(item.gradient)
            ForEach(0..<12, id: \.self) { i in
                Circle().fill(.white.opacity(0.45))
                    .frame(width: i % 3 == 0 ? 2.4 : 1.4)
                    .offset(x: CGFloat((i * 53) % 150) - 75, y: CGFloat((i * 37) % 120) - 60)
            }
            if state.glassOn {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [.white.opacity(0.16), .clear],
                                         startPoint: .topLeading, endPoint: .center))
            }
            content.padding(14)
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(state.glassOn ? 0.22 : 0.08), lineWidth: 1)
        }
        .aspectRatio(sizeKind.aspect, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipped()
    }

    private var quoteFont: Font {
        .system(size: 17, weight: .semibold, design: LamsaContent.fontDesign(state.fontStyle))
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .analogClock:
            AnalogClockView(date: now, gold: false)
        case .analogGold:
            AnalogClockView(date: now, gold: true)
        case .digitalClock, .digitalSilver:
            VStack(spacing: 2) {
                Text(LamsaFmt.clock.string(from: now))
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                    startPoint: .top, endPoint: .bottom))
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(LamsaContent.hijriString(now)).font(.caption).foregroundColor(.white.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        case .hijri:
            VStack(spacing: 6) {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                Text(LamsaContent.hijriString(now))
                    .font(.system(size: 20, weight: .bold, design: LamsaContent.fontDesign(state.fontStyle)))
                    .foregroundColor(.white).multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(LamsaFmt.dayName.string(from: now)).font(.caption).foregroundColor(.white.opacity(0.75))
            }
        case .dateBig:
            VStack(spacing: 1) {
                Text(LamsaFmt.dayName.string(from: now)).font(.subheadline.bold()).foregroundColor(.white.opacity(0.85))
                Text("\(Calendar.current.component(.day, from: now))")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "8A94A3")],
                                                    startPoint: .top, endPoint: .bottom))
                Text(LamsaFmt.monthName.string(from: now)).font(.headline).foregroundColor(.white)
            }
        case .calendar:
            CalendarMiniView(date: now)
        case .moon:
            let phase = LamsaContent.moonPhase(at: now)
            VStack(spacing: 5) {
                Image(systemName: "moon.fill").font(.system(size: 38)).foregroundColor(Color(hex: "E7E5FF"))
                Text(phase.name).font(.headline).foregroundColor(.white)
                Text("إضاءة \(Int(phase.illumination * 100))٪").font(.caption).foregroundColor(.white.opacity(0.85))
                Text(LamsaContent.hijriString(now)).font(.caption2).foregroundColor(.white.opacity(0.7))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        case .prayer:
            let next = LamsaContent.nextPrayer(at: now)
            VStack(spacing: 3) {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                Text(next.name).font(.title3.bold()).foregroundColor(.white)
                Text(LamsaContent.timeString(next.date))
                    .font(.system(size: 34, weight: .bold, design: .rounded)).foregroundColor(.white)
                Text("بعد \(countdownText(to: next.date)) • \(next.city)")
                    .font(.caption).foregroundColor(Color(hex: "7EE2B8"))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        case .prayerList:
            let next = LamsaContent.nextPrayer(at: now)
            VStack(spacing: 5) {
                ForEach(LamsaContent.todayPrayers(at: now), id: \.0) { p in
                    HStack {
                        Text(p.0).font(.caption.bold())
                            .foregroundColor(p.0 == next.name ? Color(hex: "D8B25C") : .white)
                        Spacer()
                        Text(LamsaContent.timeString(p.1)).font(.caption).foregroundColor(.white.opacity(0.85))
                    }
                }
            }
        case .quote:
            let q = LamsaContent.quote(at: SharedStore.defaults.integer(forKey: LamsaKeys.quoteIndex))
            VStack(spacing: 6) {
                Text(q.0).font(quoteFont)
                    .foregroundColor(.white).multilineTextAlignment(.center).lineLimit(3)
                Text(q.1).font(.caption2).foregroundColor(Color(hex: "D8B25C"))
                Text("المس للتبديل").font(.caption2).foregroundColor(.white.opacity(0.6))
            }
        case .dhikr:
            let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0
            VStack(spacing: 6) {
                Image(systemName: "sparkles").foregroundColor(Color(hex: "7EE2B8"))
                Text(LamsaContent.adhkar[day % LamsaContent.adhkar.count])
                    .font(quoteFont).foregroundColor(.white).multilineTextAlignment(.center).lineLimit(2)
                Text("ذكر اليوم").font(.caption2).foregroundColor(Color(hex: "7EE2B8"))
            }
        case .battery:
            let level = batteryLevel
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 10)
                if let level {
                    Circle().trim(from: 0, to: level)
                        .stroke(Color(hex: "34D399"), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                VStack(spacing: 0) {
                    Image(systemName: "bolt.fill").foregroundColor(Color(hex: "34D399"))
                    Text(level.map { "\(Int($0 * 100))٪" } ?? "—")
                        .font(.title3.bold()).foregroundColor(.white)
                    if level == nil {
                        Text("افتح التطبيق").font(.caption2).foregroundColor(.white.opacity(0.7))
                    }
                }
            }.frame(width: 100, height: 100)
        case .countdown:
            let title = SharedStore.defaults.string(forKey: LamsaKeys.countdownTitle) ?? "رمضان"
            let date = SharedStore.defaults.object(forKey: LamsaKeys.countdownDate) as? Date
            VStack(spacing: 2) {
                if let date, date > now {
                    Text("\(Calendar.current.dateComponents([.day], from: now, to: date).day ?? 0)")
                        .font(.system(size: 48, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("يوم على \(title)").font(.caption.bold()).foregroundColor(Color(hex: "7EE2B8"))
                } else if date != nil {
                    Text("حان الموعد").font(.title3.bold()).foregroundColor(.white)
                    Text(title).font(.caption.bold()).foregroundColor(Color(hex: "7EE2B8"))
                } else {
                    Text("عدّادك").font(.title3.bold()).foregroundColor(.white)
                    Text("اضبطه من صور وعدّاد").font(.caption).foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
        case .photo:
            if let data = SharedStore.defaults.data(forKey: LamsaKeys.photoData),
               let ui = UIImage(data: data) {
                Color.clear.overlay(Image(uiImage: ui).resizable().scaledToFill()).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "photo.fill").font(.system(size: 38)).foregroundColor(.white.opacity(0.9))
                    Text("ذكرياتي").font(.headline).foregroundColor(.white)
                    Text("اختر صورة من صور وعدّاد").font(.caption2).foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
            }
        case .tasbeeh:
            let count = SharedStore.defaults.integer(forKey: LamsaKeys.tasbeehCount)
            let dhikr = SharedStore.defaults.integer(forKey: LamsaKeys.tasbeehDhikr)
            VStack(spacing: 6) {
                HStack(spacing: 5) {
                    ForEach(0..<7, id: \.self) { _ in
                        Circle().fill(LinearGradient(colors: [Color(hex: "F3D27A"), Color(hex: "B8860B")],
                                                     startPoint: .top, endPoint: .bottom))
                            .frame(width: 14, height: 14)
                    }
                }
                Text(LamsaContent.adhkar[((dhikr % LamsaContent.adhkar.count) + LamsaContent.adhkar.count) % LamsaContent.adhkar.count])
                    .font(.headline).foregroundColor(.white)
                Text("\(count) / ٣٣").font(.caption).foregroundColor(Color(hex: "D8B25C"))
            }
        case .progress:
            let cal = Calendar.current
            let day = cal.ordinality(of: .day, in: .year, for: now) ?? 1
            let total = cal.range(of: .day, in: .year, for: now)?.count ?? 365
            VStack(alignment: .leading, spacing: 8) {
                Text("تقدم السنة").font(.headline).foregroundColor(.white)
                ProgressView(value: Double(day), total: Double(total)).tint(Color(hex: "2EC4B6"))
                Text("\(Int(Double(day) / Double(total) * 100))٪ • يوم \(day) من \(total)")
                    .font(.caption).foregroundColor(.white.opacity(0.85))
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .custom:
            let text = SharedStore.defaults.string(forKey: LamsaKeys.customText) ?? "﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾"
            let color = SharedStore.defaults.string(forKey: LamsaKeys.customColor) ?? "FFFFFF"
            let font = SharedStore.defaults.string(forKey: LamsaKeys.customFont) ?? state.fontStyle
            let size = SharedStore.defaults.object(forKey: LamsaKeys.customSize) as? Double ?? 18
            Text(text)
                .font(.system(size: min(size, 22), weight: .semibold,
                              design: LamsaContent.fontDesign(font)))
                .foregroundColor(Color(hex: color)).multilineTextAlignment(.center).lineLimit(4)
        case .storage:
            if let info = LamsaContent.storageInfo() {
                VStack(alignment: .leading, spacing: 8) {
                    Text("التخزين").font(.headline).foregroundColor(.white)
                    ProgressView(value: info.usedGB, total: max(info.totalGB, 1)).tint(Color(hex: "4DA3FF"))
                    Text("\(Int(info.usedGB.rounded())) من \(Int(info.totalGB.rounded())) جيجا")
                        .font(.caption).foregroundColor(.white.opacity(0.85))
                }.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("التخزين").font(.headline).foregroundColor(.white)
            }
        }
    }

    private var batteryLevel: Double? {
        let live = UIDevice.current.batteryLevel
        if live >= 0 { return Double(live) }
        return SharedStore.defaults.object(forKey: LamsaKeys.batteryLevel) as? Double
    }
    private func countdownText(to date: Date) -> String {
        let s = max(0, Int(date.timeIntervalSince(now)))
        return "\(s / 3600):\(String(format: "%02d", (s % 3600) / 60))"
    }
}

struct AnalogClockView: View {
    let date: Date
    var gold: Bool = false
    var body: some View {
        let cal = Calendar.current
        let h = Double(cal.component(.hour, from: date) % 12) + Double(cal.component(.minute, from: date)) / 60
        let m = Double(cal.component(.minute, from: date)) + Double(cal.component(.second, from: date)) / 60
        let s = Double(cal.component(.second, from: date))
        let hand = gold ? Color(hex: "F3D27A") : Color.white
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().stroke(hand.opacity(0.25), lineWidth: 1)
                ForEach(0..<12, id: \.self) { i in
                    Capsule().fill(hand.opacity(i % 3 == 0 ? 0.95 : 0.45))
                        .frame(width: i % 3 == 0 ? 3 : 2, height: i % 3 == 0 ? side * 0.08 : side * 0.05)
                        .offset(y: -side * 0.42)
                        .rotationEffect(.degrees(Double(i) * 30))
                }
                Capsule().fill(hand).frame(width: 5, height: side * 0.27).offset(y: -side * 0.11)
                    .rotationEffect(.degrees(h * 30))
                Capsule().fill(hand).frame(width: 3.5, height: side * 0.39).offset(y: -side * 0.16)
                    .rotationEffect(.degrees(m * 6))
                Capsule().fill(Color(hex: "F5484D")).frame(width: 1.8, height: side * 0.44).offset(y: -side * 0.145)
                    .rotationEffect(.degrees(s * 6))
                Circle().fill(Color(hex: "F5484D")).frame(width: 7, height: 7)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct CalendarMiniView: View {
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        let today = cal.component(.day, from: date)
        let firstWeekday = cal.component(.weekday,
            from: cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? date)
        VStack(spacing: 6) {
            Text(LamsaFmt.monthYear.string(from: date)).font(.headline).foregroundColor(.white)
                .lineLimit(1).minimumScaleFactor(0.7)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 2) {
                ForEach(0..<(firstWeekday - 1), id: \.self) { _ in Color.clear.frame(height: 15) }
                ForEach(1...days, id: \.self) { d in
                    Text("\(d)").font(.system(size: 9, weight: d == today ? .bold : .regular))
                        .foregroundColor(d == today ? .white : .white.opacity(0.65))
                        .frame(width: 16, height: 15)
                        .background(Circle().fill(d == today ? Color(hex: "2E7CF6") : .clear))
                }
            }
        }
    }
}


/// معاينة ويدجت شاشة القفل بأشكالها الثلاثة: سطر، مستطيل، دائرة.
struct LockWidgetPreview: View {
    let item: WidgetItem
    var now: Date = Date()
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: item.colors.map { Color(hex: $0) },
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(spacing: 10) {
                // سطر علوي
                HStack(spacing: 5) {
                    Image(systemName: "moon.stars.fill").font(.caption2)
                    Text(inlineText).font(.caption.bold()).lineLimit(1)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(.white.opacity(0.16)))
                HStack(spacing: 12) {
                    // دائرة
                    ZStack {
                        Circle().stroke(.white.opacity(0.25), lineWidth: 3)
                        Circle().trim(from: 0, to: 0.72)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: "moon.stars.fill").font(.caption).foregroundColor(.white)
                    }.frame(width: 52, height: 52)
                    // مستطيل
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.caption.bold()).foregroundColor(.white).lineLimit(1)
                        Text(inlineText).font(.caption2).foregroundColor(.white.opacity(0.8)).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.14)))
                }
            }
            .padding(14)
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        }
        .aspectRatio(WidgetSizeKind.lock.aspect, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipped()
    }
    private var inlineText: String {
        switch item.kind {
        case .prayer, .prayerList:
            let n = LamsaContent.nextPrayer(at: now)
            return "\(n.name) \(LamsaContent.timeString(n.date))"
        case .hijri, .calendar, .moon:
            return LamsaContent.hijriString(now)
        case .battery:
            let level = SharedStore.defaults.object(forKey: LamsaKeys.batteryLevel) as? Double
            return level.map { "الشحن \(Int($0 * 100))٪" } ?? "الشحن"
        case .quote, .dhikr:
            return LamsaContent.quote(at: SharedStore.defaults.integer(forKey: LamsaKeys.quoteIndex)).0
        case .countdown:
            return "عدّاد مناسبتك"
        case .progress:
            let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
            return "السنة \(day * 100 / 365)٪"
        default:
            return "\(LamsaFmt.clock.string(from: now)) • \(LamsaContent.hijriString(now))"
        }
    }
}
