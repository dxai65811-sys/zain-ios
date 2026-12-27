import SwiftUI
import WidgetKit
import AppIntents
#if canImport(ActivityKit)
import ActivityKit
#endif

// Fajr widget system — native WidgetKit recreation of the approved
// preview (fjr-nzm-lwydjt-lkml): 14 widgets, home / lock screen /
// StandBy / iPad XL surfaces, Live Activity + Dynamic Island, and a
// Control Center control (iOS 18+). Real data only: prayer times are
// calculated on-device from the saved city/method, counters come
// from the shared App Group (safe Cairo fallback if signing drops it).

struct FajrEntry: TimelineEntry {
    var date: Date
    var snapshot: FajrSnapshot
}

struct FajrProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> FajrEntry {
        FajrEntry(date: Date(), snapshot: .load())
    }
    func snapshot(for configuration: FajrWidgetConfigIntent,
                  in context: Context) async -> FajrEntry {
        entry(for: configuration, date: Date())
    }
    func timeline(for configuration: FajrWidgetConfigIntent,
                  in context: Context) async -> Timeline<FajrEntry> {
        let now = Date()
        var dates: [Date] = [now]
        let snap = snapshot(for: configuration, date: now)
        // Refresh at every prayer time today + tomorrow's Fajr.
        for (_, time) in snap.times.ordered where time > now {
            dates.append(time)
        }
        dates.append(snap.nextTime)
        // Hourly ticks keep sun path / Ramadan / hijri honest.
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = snap.timeZone
        for hour in 1...12 {
            if let d = cal.date(byAdding: .hour, value: hour, to: now) {
                dates.append(d)
            }
        }
        let unique = Array(Set(dates.filter { $0 >= now })).sorted()
        let entries = unique.map { entry(for: configuration, date: $0) }
        let reload = cal.date(byAdding: .hour, value: 6, to: now) ?? now
        return Timeline(entries: entries, policy: .after(reload))
    }
    private func snapshot(for configuration: FajrWidgetConfigIntent,
                          date: Date) -> FajrSnapshot {
        let glass: Bool?
        switch configuration.style {
        case .solid: glass = false
        case .glass: glass = true
        case .appStyle: glass = nil
        }
        return .load(date: date, configCity: configuration.city,
                     configCountdown: configuration.showCountdown,
                     configHijri: configuration.showHijri,
                     configGlass: glass)
    }
    private func entry(for configuration: FajrWidgetConfigIntent,
                       date: Date) -> FajrEntry {
        FajrEntry(date: date, snapshot: snapshot(for: configuration, date: date))
    }
}

enum FajrWidgetKind: String, CaseIterable {
    case times = "FajrTimesWidget"
    case next = "FajrNextPrayerWidget"
    case noor = "FajrNoorWidget"
    case ayah = "FajrAyahWidget"
    case dua = "FajrDuaWidget"
    case tasbeeh = "FajrTasbeehWidget"
    case qibla = "FajrQiblaWidget"
    case adhkar = "FajrAdhkarWidget"
    case ward = "FajrWardWidget"
    case hijri = "FajrHijriWidget"
    case salawat = "FajrSalawatWidget"
    case tracking = "FajrTrackingWidget"
    case sun = "FajrSunPathWidget"
    case ramadan = "FajrRamadanWidget"

    var displayName: String {
        switch self {
        case .times: return "مواقيت اليوم"
        case .next: return "الصلاة القادمة"
        case .noor: return "نور اليوم"
        case .ayah: return "آية اليوم"
        case .dua: return "دعاء اليوم"
        case .tasbeeh: return "السبحة"
        case .qibla: return "القبلة"
        case .adhkar: return "الأذكار"
        case .ward: return "الورد"
        case .hijri: return "التاريخ الهجري"
        case .salawat: return "الصلاة على النبي ﷺ"
        case .tracking: return "متابعة الصلوات"
        case .sun: return "مسار الشمس"
        case .ramadan: return "رمضان"
        }
    }
    var description: String {
        switch self {
        case .times: return "مواقيت صلوات اليوم في مدينتك"
        case .next: return "الصلاة القادمة وعدّادها الحي"
        case .noor: return "ملخص نور يومك: صلاة وذكر وورد"
        case .ayah: return "آية مختارة تتجدد كل يوم"
        case .dua: return "دعاء مختار يتجدد كل يوم"
        case .tasbeeh: return "سبّح من الشاشة الرئيسية مباشرة"
        case .qibla: return "اتجاه القبلة من مدينتك بالدرجات"
        case .adhkar: return "تقدم أذكارك اليوم"
        case .ward: return "وردك اليومي وموضع قراءتك"
        case .hijri: return "التاريخ الهجري اليوم"
        case .salawat: return "عدّاد الصلاة على النبي ﷺ وهدفك"
        case .tracking: return "سجّل صلواتك الخمس من الويدجت"
        case .sun: return "مسار الشمس بين الشروق والمغرب"
        case .ramadan: return "العدّاد لرمضان ومواقيت الصيام"
        }
    }
    var families: [WidgetFamily] {
        switch self {
        case .times, .noor, .tracking:
            return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                    .accessoryRectangular, .accessoryInline]
        case .next:
            return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                    .accessoryCircular, .accessoryRectangular, .accessoryInline]
        case .ayah, .dua:
            return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                    .accessoryRectangular]
        case .tasbeeh, .salawat, .adhkar:
            return [.systemSmall, .systemMedium, .systemLarge,
                    .accessoryCircular, .accessoryRectangular, .accessoryInline]
        case .qibla, .hijri, .ramadan, .sun, .ward:
            return [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                    .accessoryCircular, .accessoryRectangular, .accessoryInline]
        }
    }
    var deepLink: URL {
        switch self {
        case .times, .next, .qibla, .sun, .ramadan, .tracking:
            return URL(string: "fajr://times")!
        case .adhkar, .tasbeeh:
            return URL(string: "fajr://adhkar")!
        case .ayah, .ward:
            return URL(string: "fajr://mushaf")!
        case .noor, .dua, .hijri, .salawat:
            return URL(string: "fajr://home")!
        }
    }
}

private func fajrWidget(_ kind: FajrWidgetKind) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: kind.rawValue,
                           intent: FajrWidgetConfigIntent.self,
                           provider: FajrProvider()) { entry in
        FajrWidgetView(entry: entry, kind: kind)
    }
    .configurationDisplayName(kind.displayName)
    .description(kind.description)
    .supportedFamilies(kind.families)
    .contentMarginsDisabled()
}

struct FajrTimesWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.times) } }
struct FajrNextPrayerWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.next) } }
struct FajrNoorWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.noor) } }
struct FajrAyahWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.ayah) } }
struct FajrDuaWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.dua) } }
struct FajrTasbeehWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.tasbeeh) } }
struct FajrQiblaWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.qibla) } }
struct FajrAdhkarWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.adhkar) } }
struct FajrWardWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.ward) } }
struct FajrHijriWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.hijri) } }
struct FajrSalawatWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.salawat) } }
struct FajrTrackingWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.tracking) } }
struct FajrSunPathWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.sun) } }
struct FajrRamadanWidget: Widget { var body: some WidgetConfiguration { fajrWidget(.ramadan) } }

// MARK: - Live Activity / Dynamic Island

#if canImport(ActivityKit)
struct FajrPrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FajrPrayerActivityAttributes.self) { context in
            HStack(spacing: 14) {
                Image(systemName: "sunrise.fill")
                    .font(.system(size: 26))
                    .foregroundColor(Color(red: 0.95, green: 0.55, blue: 0.24))
                VStack(alignment: .leading, spacing: 2) {
                    Text("الصلاة القادمة: \(context.state.prayerName)")
                        .font(.system(size: 16, weight: .bold))
                    Text(context.state.cityName)
                        .font(.system(size: 13)).foregroundColor(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(timerInterval: Date()...max(context.state.prayerTime, Date()),
                         countsDown: true)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(context.state.prayerTime, style: .time)
                        .font(.system(size: 13)).foregroundColor(.secondary)
                }
            }
            .padding(16)
            .environment(\.layoutDirection, .rightToLeft)
            .activityBackgroundTint(Color(red: 0.07, green: 0.10, blue: 0.28))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "sunrise.fill")
                        .foregroundColor(Color(red: 0.95, green: 0.55, blue: 0.24))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: Date()...max(context.state.prayerTime, Date()),
                         countsDown: true)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.prayerName)
                        .font(.system(size: 16, weight: .bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.cityName) • \(context.state.prayerTime, style: .time)")
                        .font(.system(size: 13)).foregroundColor(.secondary)
                }
            } compactLeading: {
                Image(systemName: "sunrise.fill")
                    .foregroundColor(Color(red: 0.95, green: 0.55, blue: 0.24))
            } compactTrailing: {
                Text(timerInterval: Date()...max(context.state.prayerTime, Date()),
                     countsDown: true)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: "sunrise.fill")
                    .foregroundColor(Color(red: 0.95, green: 0.55, blue: 0.24))
            }
        }
    }
}
#endif

// MARK: - Control Center (iOS 18+)

@available(iOS 18.0, *)
struct FajrSalawatControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.dx.fajr.control.salawat") {
            ControlWidgetButton(action: FajrSalawatIntent()) {
                Label("صلِّ على النبي ﷺ", systemImage: "heart.fill")
            }
        }
        .displayName("الصلاة على النبي ﷺ")
        .description("زيادة عدّاد الصلاة على النبي ﷺ من مركز التحكم")
    }
}

@main
struct FajrWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FajrTimesWidget()
        FajrNextPrayerWidget()
        FajrNoorWidget()
        FajrAyahWidget()
        FajrDuaWidget()
        FajrTasbeehWidget()
        FajrQiblaWidget()
        FajrAdhkarWidget()
        FajrWardWidget()
        FajrHijriWidget()
        FajrSalawatWidget()
        FajrTrackingWidget()
        FajrSunPathWidget()
        FajrRamadanWidget()
        #if canImport(ActivityKit)
        FajrPrayerLiveActivity()
        #endif
        if #available(iOS 18.0, *) {
            FajrSalawatControl()
        }
    }
}
