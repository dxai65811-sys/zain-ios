import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry {
    let date: Date
    let cityName: String
    let nextPrayer: Prayer
    let nextTime: Date
    let today: DayPrayerTimes
}

struct PrayerTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        makeEntry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        var entries: [PrayerEntry] = [makeEntry(at: now)]

        // تحديث عند كل صلاة قادمة خلال اليومين التاليين.
        let calculator = makeCalculator()
        for dayOffset in 0...1 {
            guard let day = Calendar.current.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            for (_, time) in calculator.times(on: day).ordered where time > now {
                entries.append(makeEntry(at: time.addingTimeInterval(60)))
            }
        }
        entries.sort { $0.date < $1.date }

        let refresh = Calendar.current.date(byAdding: .hour, value: 6, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func makeCalculator() -> PrayerCalculator {
        let location = SharedStore.savedLocation
        return PrayerCalculator(
            latitude: location.latitude,
            longitude: location.longitude,
            method: SharedStore.savedMethod,
            madhab: SharedStore.savedMadhab
        )
    }

    private func makeEntry(at date: Date) -> PrayerEntry {
        let calculator = makeCalculator()
        let (next, _) = calculator.nextAndPrevious(at: date)
        return PrayerEntry(
            date: date,
            cityName: SharedStore.savedLocation.cityName,
            nextPrayer: next.0,
            nextTime: next.1,
            today: calculator.times(on: date)
        )
    }
}

struct ZainWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    private let gold = Color(red: 0.85, green: 0.68, blue: 0.35)

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                VStack(spacing: 1) {
                    Image(systemName: entry.nextPrayer.systemImage)
                    Text(entry.nextPrayer.name)
                        .font(.caption2.bold())
                    Text(entry.nextTime, style: .time)
                        .font(.caption2)
                }
            case .accessoryRectangular:
                HStack(spacing: 8) {
                    Image(systemName: entry.nextPrayer.systemImage)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("الصلاة القادمة: \(entry.nextPrayer.name)")
                            .font(.headline)
                        Text(entry.nextTime, style: .timer)
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                    Spacer()
                }
            case .systemMedium:
                mediumView
            default:
                smallView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.14, blue: 0.12),
                    Color(red: 0.03, green: 0.25, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("زيـن", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(gold)
                Spacer()
                Text(entry.cityName)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Text("الصلاة القادمة")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            Text(entry.nextPrayer.name)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            HStack {
                Text(entry.nextTime.timeText)
                    .font(.subheadline.bold())
                    .foregroundStyle(gold)
                Text("• متبقي")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Text(entry.nextTime, style: .timer)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var mediumView: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Label("زيـن — \(entry.cityName)", systemImage: "moon.stars.fill")
                    .font(.caption.bold())
                    .foregroundStyle(gold)
                Text(entry.nextPrayer.name)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text(entry.nextTime.timeText)
                    .font(.headline)
                    .foregroundStyle(gold)
                HStack(spacing: 4) {
                    Text("متبقي")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                    Text(entry.nextTime, style: .timer)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            }

            Divider().overlay(Color.white.opacity(0.2))

            VStack(alignment: .leading, spacing: 5) {
                ForEach(entry.today.ordered, id: \.prayer) { item in
                    HStack {
                        Image(systemName: item.prayer.systemImage)
                            .font(.caption)
                            .frame(width: 18)
                        Text(item.prayer.name)
                            .font(.caption.weight(item.prayer == entry.nextPrayer ? .bold : .regular))
                        Spacer()
                        Text(item.time.timeText)
                            .font(.caption)
                            .monospacedDigit()
                    }
                    .foregroundStyle(item.prayer == entry.nextPrayer ? gold : .white.opacity(0.85))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct ZainPrayerWidget: Widget {
    let kind = "ZainPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            ZainWidgetView(entry: entry)
        }
        .configurationDisplayName("مواقيت الصلاة — زيـن")
        .description("الصلاة القادمة والعدّاد التنازلي على شاشتك الرئيسية.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryCircular, .accessoryRectangular
        ])
    }
}

@main
struct ZainWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ZainPrayerWidget()
    }
}

extension Date {
    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_EG")
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: self)
    }
}
