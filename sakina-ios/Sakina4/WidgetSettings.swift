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
        group.set(standard.string(forKey: "language") ?? "ar", forKey: "sakina.language")
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct WidgetPage: View {
    @AppStorage("widgetFace") private var face = "strong"
    @AppStorage("widgetStyle") private var style = "emerald"
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(setText("ويدجت سكينة", "widgetSection"))
                            .font(.system(size: 28, weight: .bold))
                        Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                            .rotationEffect(.degrees(45))
                    }
                    Text(setText("معاينة تفاعلية لوجهتي الويدجت بشكل التطبيق. المختارة دلوقتي «\(face == "calm" ? "الهدوء" : "الأقوى")» — بدّل وشوفها بنفس مواقيت مدينتك وعدّادك الحي. الإضافة الفعلية على شاشتك تتم من التطبيق.",
                                 "widgetSubtitle"))
                        .font(.subheadline).foregroundStyle(SetPal.muted(scheme))
                }
                Text(setText("واجهة الويدجت المختارة — اضغط للتبديل", "widgetFace"))
                    .font(.caption.bold()).foregroundStyle(SetPal.muted(scheme))
                HStack(alignment: .top, spacing: 12) {
                    faceCard(id: "calm", number: "١", title: L10n.t("widgetCalm"),
                             subtitle: setText("بطاقات بيضاء بسيطة وواضحة، إحساس طبيعي زي ويدجت آيفون",
                                               "widgetCalmSub"))
                    faceCard(id: "strong", number: "٢", title: L10n.t("widgetStrong"),
                             subtitle: setText("ويدجت بطل بقوس شمس وزجاج سائل وهوية سكينة الزمردية والذهبية",
                                               "widgetStrongSub"))
                }
                Text(setText("أسلوب «الأقوى» — جرّب التلاتة", "widgetStyle"))
                    .font(.caption.bold()).foregroundStyle(SetPal.muted(scheme))
                HStack(spacing: 0) {
                    styleButton("emerald", setText("زمردي", "widgetEmerald"))
                    styleButton("blackGold", setText("أسود وذهبي", "widgetBlackGold"))
                    styleButton("glass", setText("زجاج سائل", "widgetGlass"))
                }
                .padding(4)
                .background(SetPal.line(scheme).opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                SetSectionHead(title: L10n.t("widgetPreview"), side: CityNames.display(Prefs.city.name))
                WidgetPreviewCard(face: face, style: style)
                SetSectionHead(title: setText("كل الويدجت", "widgetSection"),
                               side: setText("رئيسية وقفل", "widgetSubtitle"))
                SetCard {
                    widgetRow(symbol: "clock.fill",
                              colors: [SetPal.hex(0x0e, 0x5c, 0x43), SetPal.hex(0x07, 0x3d, 0x2b)],
                              title: setText("الصلاة القادمة", "nextPrayer"),
                              desc: setText("قوس الشمس والعدّاد ومواقيت اليوم — صغير ومتوسط وكبير وقفل",
                                            "widgetStrongSub"))
                    SetDivider()
                    widgetRow(symbol: "book.fill",
                              colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)],
                              title: setText("آية اليوم وذكر اليوم", "verseOfDay"),
                              desc: setText("آية وذكر يتجددان كل يوم", "verseOfDay"))
                    SetDivider()
                    widgetRow(symbol: "circle.grid.cross.fill",
                              colors: [SetPal.hex(0x8b, 0x5c, 0xf6), SetPal.hex(0x63, 0x38, 0xc9)],
                              title: L10n.t("tasbeeh"),
                              desc: setText("عدّاد سبحتك من التطبيق", "tasbeeh"))
                    SetDivider()
                    widgetRow(symbol: "moon.stars.fill",
                              colors: [SetPal.hex(0x3a, 0x4a, 0x8c), SetPal.hex(0x1b, 0x24, 0x40)],
                              title: L10n.t("whiteDays"),
                              desc: setText("الأيام البيض ١٣–١٥ من كل شهر هجري", "whiteDaysInfo"))
                    SetDivider()
                    widgetRow(symbol: "calendar",
                              colors: [SetPal.hex(0xe3, 0xb3, 0x4e), SetPal.hex(0xa8, 0x7c, 0x1e)],
                              title: setText("التاريخ الهجري", "hijri"),
                              desc: Fmt.hijri(Date()))
                }
                SetSectionHead(title: setText("إزاي تضيف الويدجت؟", "widgetHowTo"), side: "")
                SetCard {
                    howRow("١", setText("اضغط مطولًا على أي مكان فاضي في الشاشة الرئيسية", "widgetHowToBody"))
                    SetDivider()
                    howRow("٢", setText("اضغط علامة + وابحث عن «سكينة»", "widgetHowToBody"))
                    SetDivider()
                    howRow("٣", setText("اختر الويدجت والحجم — صغير أو متوسط أو كبير — واضغط «إضافة»",
                                        "widgetHowToBody"))
                    SetDivider()
                    howRow("٤", setText("لشاشة القفل: اضغط مطولًا عليها ← تخصيص ← إضافة ويدجت ← سكينة",
                                        "widgetHowToBody"))
                }
            }
            .padding(16).padding(.bottom, 110)
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("ويدجت سكينة", "widgetSection"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { WidgetSync.sync() }
        .onChange(of: face) { _, _ in WidgetSync.sync() }
        .onChange(of: style) { _, _ in WidgetSync.sync() }
    }

    private func faceCard(id: String, number: String, title: String, subtitle: String) -> some View {
        Button {
            face = id
            toasts.show(title, icon: "square.on.square")
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(id == "calm" ? AnyShapeStyle(SetPal.card(scheme))
                              : AnyShapeStyle(LinearGradient(
                                    colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                             SetPal.hex(0x07, 0x3d, 0x2b)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing)))
                        .frame(height: 92)
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(SetPal.line(scheme), lineWidth: 1))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t("nextPrayer")).font(.caption2)
                            .foregroundStyle(id == "calm" ? SetPal.muted(scheme) : .white.opacity(0.8))
                        Text(Prefs.calculator.nextAndPrevious(at: Date()).next.0.name)
                            .font(.headline.bold())
                            .foregroundStyle(id == "calm" ? SetPal.emerald : .white)
                        Text(Fmt.time(Prefs.calculator.nextAndPrevious(at: Date()).next.1))
                            .font(.caption.bold()).foregroundStyle(SetPal.gold)
                    }
                    .padding(12)
                    if face == id {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(SetPal.emerald2)
                            .background(Circle().fill(.white))
                            .padding(8)
                    }
                }
                Text("\(number) — \(title)").font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(SetPal.muted(scheme))
                    .multilineTextAlignment(.leading)
                Text(face == id
                     ? (id == "strong" ? setText("الافتراضية — مختارة", "usedNow") : L10n.t("usedNow"))
                     : setText("اخترها", "tapToTry"))
                    .font(.caption2.bold())
                    .foregroundStyle(face == id ? SetPal.emerald2 : SetPal.muted(scheme))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background((face == id ? SetPal.emerald2 : SetPal.muted(scheme)).opacity(0.12))
                    .clipShape(Capsule())
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(face == id ? SetPal.gold : SetPal.line(scheme),
                        lineWidth: face == id ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private func styleButton(_ key: String, _ label: String) -> some View {
        Button {
            style = key
            toasts.show(label, icon: "paintpalette.fill")
        } label: {
            Text(label).font(.subheadline.weight(style == key ? .bold : .regular))
                .foregroundStyle(style == key ? .primary : SetPal.muted(scheme))
                .frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(style == key ? SetPal.card(scheme) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func widgetRow(symbol: String, colors: [Color], title: String, desc: String) -> some View {
        HStack(spacing: 13) {
            SetIcon(symbol: symbol, colors: colors)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15.5, weight: .semibold))
                Text(desc).font(.caption).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    private func howRow(_ number: String, _ text: String) -> some View {
        HStack(spacing: 13) {
            Text(number).font(.headline.bold()).foregroundStyle(SetPal.gold)
                .frame(width: 30, height: 30)
                .background(SetPal.gold.opacity(0.15)).clipShape(Circle())
            Text(text).font(.subheadline)
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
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
                Text(CityNames.display(Prefs.city.name)).font(.subheadline).foregroundStyle(fg.opacity(0.8))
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
