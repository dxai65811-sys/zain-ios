import SwiftUI
import WidgetKit

/// مزامنة إعدادات الويدجت عبر App Group، مع بديل آمن لو انقطعت المشاركة بالتوقيع المجاني:
/// الويدجت يحسب بنفسه على الافتراضي بدل عرض بيانات وهمية.
enum WidgetSync {
    static let appGroup = "group.com.dx.sakina"

    static func sync() {
        guard let group = UserDefaults(suiteName: appGroup) else { return }
        let standard = UserDefaults.standard
        let city = Prefs.city
        group.set(city.name, forKey: "sakina.cityName")
        group.set(city.latitude, forKey: "sakina.latitude")
        group.set(city.longitude, forKey: "sakina.longitude")
        group.set(standard.string(forKey: "method") ?? CalculationMethod.egyptian.rawValue, forKey: "sakina.method")
        group.set(standard.string(forKey: "madhab") ?? AsrMadhab.standard.rawValue, forKey: "sakina.madhab")
        group.set(standard.integer(forKey: "minuteAdjust"), forKey: "sakina.minuteAdjust")
        group.set(standard.string(forKey: "widgetFace") ?? "strong", forKey: "sakina.widgetFace")
        group.set(standard.string(forKey: "widgetStyle") ?? "emerald", forKey: "sakina.widgetStyle")
        group.set(standard.integer(forKey: "tasbeehCount"), forKey: "sakina.tasbeehCount")
        group.set(standard.integer(forKey: "tasbeehTotal"), forKey: "sakina.tasbeehTotal")
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct WidgetPage: View {
    @AppStorage("widgetFace") private var face = "strong"
    @AppStorage("widgetStyle") private var style = "emerald"
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        List {
            Section(L10n.t("widgetFace")) {
                faceCard(id: "strong", title: L10n.t("widgetStrong"),
                         subtitle: L10n.t("widgetStrongSub"))
                faceCard(id: "calm", title: L10n.t("widgetCalm"),
                         subtitle: L10n.t("widgetCalmSub"))
            }
            Section(L10n.t("widgetStyle")) {
                styleRow(id: "emerald", title: L10n.t("widgetEmerald"),
                         colors: [Theme.emerald, Theme.emeraldDeep])
                styleRow(id: "blackGold", title: L10n.t("widgetBlackGold"),
                         colors: [Color(red: 0.10, green: 0.10, blue: 0.10), .black])
                styleRow(id: "glass", title: L10n.t("widgetGlass"),
                         colors: [Theme.emerald.opacity(0.35), Theme.gold.opacity(0.25)])
            }
            Section(L10n.t("widgetPreview")) {
                WidgetPreviewCard(face: face, style: style)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section(L10n.t("widgetHowTo")) {
                Text(L10n.t("widgetHowToBody")).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(L10n.t("widgetSection"))
        .onAppear { WidgetSync.sync() }
        .onChange(of: face) { _ in WidgetSync.sync() }
        .onChange(of: style) { _ in WidgetSync.sync() }
    }

    func faceCard(id: String, title: String, subtitle: String) -> some View {
        Button {
            face = id
            toasts.show(title, icon: "rectangle.3.group.fill")
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if face == id {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.emerald)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    func styleRow(id: String, title: String, colors: [Color]) -> some View {
        Button {
            style = id
            toasts.show(title, icon: "paintpalette.fill")
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold.opacity(0.6), lineWidth: 1))
                    .frame(width: 44, height: 32)
                Text(title).foregroundStyle(.primary)
                Spacer()
                if style == id {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.emerald)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// معاينة حية داخل التطبيق لشكل الويدجت المختار ببيانات حقيقية من مدينتك.
struct WidgetPreviewCard: View {
    let face: String
    let style: String
    @Environment(\.colorScheme) private var scheme

    private var bg: LinearGradient {
        switch style {
        case "blackGold":
            return LinearGradient(colors: [Color(red: 0.08, green: 0.08, blue: 0.08), .black],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        case "glass":
            let base = scheme == .dark ? Color.white : Theme.emerald
            return LinearGradient(colors: [base.opacity(0.28), base.opacity(0.10)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        default:
            return LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    private var calm: Bool { face == "calm" }
    private var fg: Color {
        if calm { return scheme == .dark ? .white : Theme.emeraldDeep }
        return style == "glass" && scheme != .dark ? Theme.emeraldDeep : .white
    }

    var body: some View {
        let now = Date()
        let calculator = Prefs.calculator
        let (next, _) = calculator.nextAndPrevious(at: now)
        let today = calculator.times(on: now)
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "moon.fill").foregroundStyle(Theme.goldLight)
                    Text(L10n.t("nextPrayer")).font(.subheadline).foregroundStyle(fg.opacity(0.8))
                }
                Spacer()
                Text(Prefs.city.name).font(.subheadline).foregroundStyle(fg.opacity(0.8))
            }
            if face != "calm" {
                PreviewSunArc(today: today, next: next.0, now: now).frame(height: 56)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(next.0.name).font(.title.bold()).foregroundStyle(fg)
                if next.1 > now {
                    Text(timerInterval: now...next.1, countsDown: true)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .monospacedDigit().foregroundStyle(Theme.goldLight)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Text(Fmt.time(next.1)).font(.subheadline).foregroundStyle(fg.opacity(0.8))
            }
            HStack(spacing: 4) {
                ForEach(today.ordered.filter { $0.prayer.isPrayer }, id: \.prayer) { item in
                    let isNext = item.prayer == next.0
                    VStack(spacing: 1) {
                        Text(item.prayer.name).font(.caption2.weight(isNext ? .bold : .regular))
                        Text(Fmt.time(item.time)).font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(isNext ? Color.black.opacity(0.85) : fg)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(isNext ? Theme.goldLight : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            Text(Fmt.hijri(now)).font(.caption).foregroundStyle(fg.opacity(0.75)).lineLimit(1)
        }
        .padding(16)
        .background(calm ? AnyShapeStyle(Theme.card(scheme)) : AnyShapeStyle(bg))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.gold.opacity(0.45), lineWidth: 1))
        .padding(.vertical, 6)
    }
}

struct PreviewSunArc: View {
    let today: DayPrayerTimes
    let next: Prayer
    let now: Date
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let prayers = today.ordered.filter { $0.prayer.isPrayer }
            let start = prayers.first?.time ?? now
            let end = prayers.last?.time ?? now
            let span = max(1, end.timeIntervalSince(start))
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 4, y: h - 4))
                    path.addQuadCurve(to: CGPoint(x: w - 4, y: h - 4),
                                      control: CGPoint(x: w / 2, y: -h * 0.55))
                }
                .stroke(Theme.gold.opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ForEach(prayers, id: \.prayer) { item in
                    let t = min(1, max(0, item.time.timeIntervalSince(start) / span))
                    Circle()
                        .fill(item.prayer == next ? Theme.goldLight : Color.clear)
                        .overlay(Circle().stroke(Theme.goldLight, lineWidth: 1.5))
                        .frame(width: item.prayer == next ? 13 : 7, height: item.prayer == next ? 13 : 7)
                        .position(arcPoint(t: t, w: w, h: h))
                }
                let nowT = min(1, max(0, now.timeIntervalSince(start) / span))
                Circle().fill(Theme.goldLight).frame(width: 16, height: 16)
                    .shadow(color: Theme.gold.opacity(0.8), radius: 6)
                    .position(arcPoint(t: nowT, w: w, h: h))
            }
        }
    }
    private func arcPoint(t: Double, w: CGFloat, h: CGFloat) -> CGPoint {
        let x0: CGFloat = 4, y0: CGFloat = h - 4
        let cx: CGFloat = w / 2, cy: CGFloat = -h * 0.55
        let x1: CGFloat = w - 4, y1: CGFloat = h - 4
        let u = CGFloat(1 - t), tt = CGFloat(t)
        return CGPoint(x: u * u * x0 + 2 * u * tt * cx + tt * tt * x1,
                       y: u * u * y0 + 2 * u * tt * cy + tt * tt * y1)
    }
}
