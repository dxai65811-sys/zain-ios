import SwiftUI

enum WidgetKind: String {
    case analogClock, digitalClock, hijri, calendar, prayer, prayerList, quote, dhikr
    case battery, weather, countdown, photo, tasbeeh, progress, custom, moon
    case sports, music, steps, storage
}

struct WidgetItem: Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let kind: WidgetKind
    let isNew: Bool
    let isPro: Bool
    let colors: [String]
    var gradient: LinearGradient {
        LinearGradient(colors: colors.map { Color(hex: $0) },
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

enum Catalog {
    static let categories = ["الأكثر اختيارًا", "الكل", "جديد", "ساعة", "رقمي", "تاريخ", "تقويم",
                             "طقس", "صلاة", "اقتباسات", "رياضة", "وسائط", "صور", "مسبحة", "النظام"]
    static let items: [WidgetItem] = [
        .init(id: "analog-silver", name: "ساعة فضية", category: "ساعة", kind: .analogClock, isNew: false, isPro: false, colors: ["23272F", "0B0D10"]),
        .init(id: "analog-gold", name: "ساعة ذهبية", category: "ساعة", kind: .analogClock, isNew: true, isPro: true, colors: ["3A2C12", "120D04"]),
        .init(id: "digital-glass", name: "رقمية زجاجية", category: "رقمي", kind: .digitalClock, isNew: true, isPro: false, colors: ["1D4ED8", "7C3AED"]),
        .init(id: "digital-silver", name: "رقمية فضية", category: "رقمي", kind: .digitalClock, isNew: false, isPro: false, colors: ["2A2E36", "0B0D10"]),
        .init(id: "hijri-calligraphy", name: "هجري بخط عربي", category: "تاريخ", kind: .hijri, isNew: false, isPro: true, colors: ["123B2A", "06150E"]),
        .init(id: "hijri-night", name: "هجري ليلي", category: "تاريخ", kind: .hijri, isNew: true, isPro: false, colors: ["1E1B4B", "090714"]),
        .init(id: "calendar-month", name: "تقويم الشهر", category: "تقويم", kind: .calendar, isNew: false, isPro: false, colors: ["23272F", "0B0D10"]),
        .init(id: "moon-phase", name: "أطوار القمر", category: "تقويم", kind: .moon, isNew: true, isPro: false, colors: ["312E81", "0B0920"]),
        .init(id: "prayer-next", name: "الصلاة القادمة", category: "صلاة", kind: .prayer, isNew: false, isPro: false, colors: ["0F3D2E", "04120C"]),
        .init(id: "prayer-list", name: "مواقيت اليوم", category: "صلاة", kind: .prayerList, isNew: false, isPro: true, colors: ["23272F", "0B0D10"]),
        .init(id: "quote-verse", name: "آية اليوم", category: "اقتباسات", kind: .quote, isNew: false, isPro: false, colors: ["3B2F12", "141003"]),
        .init(id: "quote-dhikr", name: "ذكر اليوم", category: "اقتباسات", kind: .dhikr, isNew: true, isPro: false, colors: ["123B2A", "06150E"]),
        .init(id: "weather-sky", name: "طقس سماوي", category: "طقس", kind: .weather, isNew: false, isPro: false, colors: ["0EA5E9", "F59E0B"]),
        .init(id: "weather-night", name: "طقس ليلي", category: "طقس", kind: .weather, isNew: true, isPro: false, colors: ["1E3A8A", "0B1026"]),
        .init(id: "battery-ring", name: "حلقة الشحن", category: "النظام", kind: .battery, isNew: false, isPro: false, colors: ["23272F", "0B0D10"]),
        .init(id: "storage-bars", name: "مساحة التخزين", category: "النظام", kind: .storage, isNew: false, isPro: false, colors: ["23272F", "0B0D10"]),
        .init(id: "progress-year", name: "تقدم السنة", category: "النظام", kind: .progress, isNew: true, isPro: false, colors: ["134E4A", "04211E"]),
        .init(id: "tasbeeh-beads", name: "مسبحة ذهبية", category: "مسبحة", kind: .tasbeeh, isNew: false, isPro: true, colors: ["3A2C12", "120D04"]),
        .init(id: "countdown-ramadan", name: "عدّاد مناسبة", category: "تاريخ", kind: .countdown, isNew: false, isPro: false, colors: ["0F766E", "04211E"]),
        .init(id: "photo-memory", name: "صورة ذكرياتي", category: "صور", kind: .photo, isNew: true, isPro: false, colors: ["F59E0B", "7C2D12"]),
        .init(id: "sports-live", name: "نتيجة مباشرة", category: "رياضة", kind: .sports, isNew: false, isPro: false, colors: ["14532D", "04150A"]),
        .init(id: "steps-ring", name: "خطوات اليوم", category: "رياضة", kind: .steps, isNew: true, isPro: false, colors: ["7F1D1D", "1A0505"]),
        .init(id: "music-player", name: "مشغل موسيقى", category: "وسائط", kind: .music, isNew: false, isPro: false, colors: ["581C87", "170826"]),
        .init(id: "custom-mine", name: "ويدجتي المخصص", category: "اقتباسات", kind: .custom, isNew: true, isPro: true, colors: ["1D4ED8", "0B1026"])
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

/// معاينة ويدجت مرسومة بالكامل — لكل قسم شخصيته.
struct WidgetPreview: View {
    let item: WidgetItem
    var height: CGFloat = 168
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous).fill(item.gradient)
            // نجوم/لمعة زجاج
            ForEach(0..<14, id: \.self) { i in
                Circle().fill(.white.opacity(0.5))
                    .frame(width: i % 3 == 0 ? 2.4 : 1.4)
                    .offset(x: CGFloat((i * 53) % 150) - 75, y: CGFloat((i * 37) % 120) - 60)
            }
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [.white.opacity(0.16), .clear],
                                     startPoint: .topLeading, endPoint: .center))
            content.padding(14)
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        }
        .frame(height: height)
        .clipped()
        .onReceive(timer) { now = $0 }
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .analogClock:
            AnalogClockView(date: now, gold: item.id.contains("gold"))
        case .digitalClock:
            VStack(spacing: 2) {
                Text(digital).font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, Color(hex: "B9C2CF")],
                                                    startPoint: .top, endPoint: .bottom))
                Text(LamsaContent.hijriString(now)).font(.caption).foregroundColor(.white.opacity(0.8))
            }
        case .hijri:
            VStack(spacing: 6) {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                Text(LamsaContent.hijriString(now))
                    .font(.system(size: 21, weight: .bold, design: .serif))
                    .foregroundColor(.white).multilineTextAlignment(.center)
                Text(dayName).font(.caption).foregroundColor(.white.opacity(0.75))
            }
        case .calendar:
            CalendarMiniView(date: now)
        case .moon:
            VStack(spacing: 6) {
                Image(systemName: "moon.fill").font(.system(size: 40)).foregroundColor(Color(hex: "E7E5FF"))
                Text("أطوار القمر").font(.headline).foregroundColor(.white)
                Text(LamsaContent.hijriString(now)).font(.caption).foregroundColor(.white.opacity(0.8))
            }
        case .prayer:
            let next = LamsaContent.nextPrayer(at: now)
            VStack(spacing: 4) {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                Text(next.name).font(.title3.bold()).foregroundColor(.white)
                Text(LamsaContent.timeString(next.date))
                    .font(.system(size: 34, weight: .bold, design: .rounded)).foregroundColor(.white)
                Text("بعد \(countdownText(to: next.date)) • \(next.city)")
                    .font(.caption).foregroundColor(Color(hex: "7EE2B8"))
            }
        case .prayerList:
            VStack(spacing: 5) {
                ForEach(LamsaContent.todayPrayers(at: now), id: \.0) { p in
                    HStack {
                        Text(p.0).font(.caption.bold()).foregroundColor(.white)
                        Spacer()
                        Text(LamsaContent.timeString(p.1)).font(.caption).foregroundColor(.white.opacity(0.85))
                    }
                }
            }
        case .quote, .dhikr:
            let q = LamsaContent.quote(at: Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 0)
            VStack(spacing: 6) {
                Text(q.0).font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundColor(.white).multilineTextAlignment(.center).lineLimit(3)
                Text(q.1).font(.caption2).foregroundColor(Color(hex: "D8B25C"))
                Text("المس للتبديل").font(.caption2).foregroundColor(.white.opacity(0.6))
            }
        case .battery:
            let level = SharedStore.defaults.object(forKey: LamsaKeys.batteryLevel) as? Double ?? 0.82
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 10)
                Circle().trim(from: 0, to: level)
                    .stroke(Color(hex: "34D399"), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Image(systemName: "bolt.fill").foregroundColor(Color(hex: "34D399"))
                    Text("\(Int(level * 100))٪").font(.title3.bold()).foregroundColor(.white)
                }
            }.frame(width: 96, height: 96)
        case .weather:
            VStack(spacing: 2) {
                HStack { Image(systemName: "sun.max.fill").foregroundColor(.yellow); Text("القاهرة").font(.caption.bold()).foregroundColor(.white) }
                Text("٢٨°").font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(.white)
                Text("مشمس • العظمى ٣١ الصغرى ١٩").font(.caption2).foregroundColor(.white.opacity(0.85))
            }
        case .countdown:
            let title = SharedStore.defaults.string(forKey: LamsaKeys.countdownTitle) ?? "رمضان"
            let date = SharedStore.defaults.object(forKey: LamsaKeys.countdownDate) as? Date
                ?? Calendar.current.date(byAdding: .day, value: 60, to: now)!
            let days = max(0, Calendar.current.dateComponents([.day], from: now, to: date).day ?? 0)
            VStack(spacing: 2) {
                Text("\(days)").font(.system(size: 46, weight: .bold, design: .rounded)).foregroundColor(.white)
                Text("يوم على \(title)").font(.caption.bold()).foregroundColor(Color(hex: "7EE2B8"))
            }
        case .photo:
            VStack(spacing: 6) {
                Image(systemName: "photo.fill").font(.system(size: 38)).foregroundColor(.white.opacity(0.9))
                Text("ذكرياتي").font(.headline).foregroundColor(.white)
            }
        case .tasbeeh:
            VStack(spacing: 6) {
                HStack(spacing: 5) {
                    ForEach(0..<7, id: \.self) { _ in
                        Circle().fill(LinearGradient(colors: [Color(hex: "F3D27A"), Color(hex: "B8860B")],
                                                     startPoint: .top, endPoint: .bottom))
                            .frame(width: 14, height: 14)
                    }
                }
                Text("سبحان الله").font(.headline).foregroundColor(.white)
                Text("٣٣ / ١٠٠").font(.caption).foregroundColor(Color(hex: "D8B25C"))
            }
        case .progress:
            let day = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
            VStack(alignment: .leading, spacing: 8) {
                Text("تقدم السنة").font(.headline).foregroundColor(.white)
                ProgressView(value: Double(day), total: 365).tint(Color(hex: "2EC4B6"))
                Text("\(Int(Double(day) / 365 * 100))٪ • يوم \(day)").font(.caption).foregroundColor(.white.opacity(0.8))
            }.frame(maxWidth: .infinity, alignment: .leading)
        case .custom:
            let text = SharedStore.defaults.string(forKey: LamsaKeys.customText) ?? "﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾"
            Text(text).font(.system(size: 18, weight: .semibold, design: .serif))
                .foregroundColor(.white).multilineTextAlignment(.center).lineLimit(3)
        case .sports:
            VStack(spacing: 6) {
                Text("مباشر").font(.caption2.bold()).foregroundColor(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: "F5484D")))
                Text("الأهلي ٢ - ١ الزمالك").font(.headline).foregroundColor(.white)
                Text("الدقيقة ٧٨").font(.caption).foregroundColor(.white.opacity(0.8))
            }
        case .music:
            VStack(spacing: 8) {
                Image(systemName: "music.note").font(.system(size: 30)).foregroundColor(.white)
                HStack(spacing: 18) {
                    Image(systemName: "backward.fill"); Image(systemName: "play.circle.fill").font(.title2); Image(systemName: "forward.fill")
                }.foregroundColor(.white)
                ProgressView(value: 0.45).tint(.white)
            }
        case .steps:
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 10)
                Circle().trim(from: 0, to: 0.72)
                    .stroke(Color(hex: "F5484D"), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("٧٢٠٠").font(.headline).foregroundColor(.white)
                    Text("خطوة").font(.caption2).foregroundColor(.white.opacity(0.8))
                }
            }.frame(width: 96, height: 96)
        case .storage:
            VStack(alignment: .leading, spacing: 8) {
                Text("التخزين").font(.headline).foregroundColor(.white)
                ProgressView(value: 0.62).tint(Color(hex: "4DA3FF"))
                Text("٩٥ من ١٢٨ جيجا").font(.caption).foregroundColor(.white.opacity(0.8))
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var digital: String {
        let f = DateFormatter(); f.dateFormat = "h:mm"; return f.string(from: now)
    }
    private var dayName: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEEE"
        return f.string(from: now)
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
        ZStack {
            Circle().stroke(hand.opacity(0.25), lineWidth: 1)
            ForEach(0..<12, id: \.self) { i in
                Capsule().fill(hand.opacity(i % 3 == 0 ? 0.95 : 0.45))
                    .frame(width: i % 3 == 0 ? 3 : 2, height: i % 3 == 0 ? 10 : 6)
                    .offset(y: -52)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            Capsule().fill(hand).frame(width: 5, height: 34).offset(y: -14)
                .rotationEffect(.degrees(h * 30))
            Capsule().fill(hand).frame(width: 3.5, height: 48).offset(y: -20)
                .rotationEffect(.degrees(m * 6))
            Capsule().fill(Color(hex: "F5484D")).frame(width: 1.8, height: 54).offset(y: -18)
                .rotationEffect(.degrees(s * 6))
            Circle().fill(Color(hex: "F5484D")).frame(width: 7, height: 7)
        }.frame(width: 124, height: 124)
    }
}

struct CalendarMiniView: View {
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        let today = cal.component(.day, from: date)
        VStack(spacing: 6) {
            Text(monthName).font(.headline).foregroundColor(.white)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                ForEach(1...days, id: \.self) { d in
                    Text("\(d)").font(.system(size: 9, weight: d == today ? .bold : .regular))
                        .foregroundColor(d == today ? .white : .white.opacity(0.65))
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(d == today ? Color(hex: "2E7CF6") : .clear))
                }
            }
        }
    }
    private var monthName: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }
}
