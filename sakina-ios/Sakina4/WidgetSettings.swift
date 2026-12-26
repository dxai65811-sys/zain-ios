import SwiftUI
import WidgetKit

/// مزامنة إعدادات الويدجت عبر App Group، مع بديل آمن لو انقطعت المشاركة بالتوقيع المجاني:
/// الويدجت يحسب بنفسه على الافتراضي بدل عرض بيانات وهمية.
enum WidgetSync {
    static let appGroup = "group.com.dx.sakina"
    private static var lastSync = Date.distantPast
    private static var pending = false
    private static let lock = NSLock()

    /// Deferred + coalesced: entering the section must never block the
    /// navigation push on App Group writes / timeline reloads.
    static func syncDeferred() {
        lock.lock()
        guard !pending else { lock.unlock(); return }
        pending = true
        lock.unlock()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            lock.lock(); pending = false; lock.unlock()
            sync()
        }
    }

    static func sync() {
        if Date().timeIntervalSince(lastSync) < 1.5 { return }
        lastSync = Date()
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
        group.set(L10n.lang, forKey: "sakina.language")
        let today = HomeData.todayKey
        group.set(standard.string(forKey: "salawatDate") == today ? standard.integer(forKey: "salawatCount") : 0, forKey: "sakina.salawatCount")
        group.set(standard.integer(forKey: "khatmaPagesTotal"), forKey: "sakina.khatmaPages")
        group.set(standard.string(forKey: "adhkarDoneDate") == today ? standard.integer(forKey: "adhkarDoneCount") : 0, forKey: "sakina.adhkarDone")
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// قسم الويدجت — نسخ كامل من قسم الموقع: وجهتا «الهدوء»/«الأقوى»،
/// معاينة حية بمواقيت مدينة المستخدم وعدّاده الحقيقي، مقارنة، قائمة
/// كل الويدجت وخطوات الإضافة. الاختيار هنا يغيّر الويدجت الفعلية عبر
/// App Group + reloadAllTimelines في WidgetSync.
struct WidgetPage: View {
    @AppStorage("widgetFace") private var face = "strong"
    @AppStorage("widgetStyle") private var style = "emerald"
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @State private var previewTab = "strong"     // calm | strong | compare
    @State private var screenTab = "home"        // home | lock
    @State private var appearanceTab = ""        // "" = حسب الجهاز، light | dark
    @State private var highlight: String? = nil
    @State private var verdictShown = false
    @State private var appeared = false
    /// The phone-preview stage is the heaviest subtree in the app
    /// (hero + 8 widget cards + dock + several TimelineViews).
    /// Mounting it in the same frame as the navigation push — on
    /// top of five live tab pages, in an unoptimised build — killed
    /// the app on tap in builds 81/82. It now mounts just after the
    /// push settles; header/chooser/controls render immediately.
    @State private var stageReady = false
    @State private var stageStep = 0

    private var previewScheme: ColorScheme {
        appearanceTab == "light" ? .light : appearanceTab == "dark" ? .dark : scheme
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    header
                    faceChooser
                    // Build 86 (Dx verdict 85: page opened, no widgets
                    // visible): the widget list is FIRST and always
                    // visible; preview below it auto-mounts.
                    allWidgetsHeader
                    widgetRows(proxy)
                    stageControls
                    stageArea.id("widgetStage")
                    addSteps
                }
                .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 118)
            }
            .overlay(alignment: .top) { ScrollProgressOverlay() }
            .scrollProgressTracking()
        }
        .background(SetPal.bg(scheme))
        .navigationTitle(setText("الويدجت", "widgetSection"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            previewTab = face
            // Build 86: preview auto-mounts progressively after the
            // push settles (list above is already visible). On-demand
            // only in 85 read as "no widgets" to Dx.
            guard !appeared else { return }
            if MotionPrefs.entrance {
                DispatchQueue.main.async {
                    withAnimation(MotionPrefs.entranceCurve) { appeared = true }
                }
            } else { appeared = true }
        }
        .onChange(of: face) { _, new in WidgetSync.syncDeferred(); _ = new }
        .onChange(of: style) { _, _ in WidgetSync.syncDeferred() }
    }

    // MARK: Header + face chooser

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("◆").font(.system(size: 20)).foregroundStyle(SetPal.gold)
                Text(setText("ويدجت سكينة", "widgetSection"))
                    .font(.system(size: 28, weight: .bold))
            }
            Text(setText("معاينة تفاعلية لوجهتي الويدجت. الواجهة المختارة للمعاينة دلوقتي «\(face == "calm" ? "الهدوء" : "الأقوى")» — بمواقيت مدينتك \(Prefs.city.name) وعدّاد حي للصلاة القادمة. الإضافة الفعلية على شاشتك تتم من التطبيق نفسه.",
                         "widgetSubtitle"))
                .font(.subheadline).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var faceChooser: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(setText("واجهة الويدجت المختارة للمعاينة — اضغط للتبديل", "widgetFace"))
                .font(.system(size: 14, weight: .bold)).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 12) {
                faceCard(id: "calm", number: "١", title: setText("الهدوء", "widgetCalm"),
                         desc: setText("بطاقات بيضاء بسيطة وواضحة، إحساس طبيعي زي ويدجت آيفون",
                                       "widgetCalmSub"), dark: false)
                faceCard(id: "strong", number: "٢", title: setText("الأقوى", "widgetStrong"),
                         desc: setText("قوس شمس حي وبطاقات زمردية وذهبية، حضور أقوى على الشاشة",
                                       "widgetStrongSub"), dark: true)
            }
        }
    }

    private func faceCard(id: String, number: String, title: String,
                          desc: String, dark: Bool) -> some View {
        let selected = face == id
        return Button {
            face = id
            previewTab = id
            haptic(true)
            toasts.show(setText("اخترت «\(title)» للمعاينة على الشاشتين", "widgetFace"),
                        icon: "rectangle.on.rectangle.angled.fill")
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(dark
                              ? AnyShapeStyle(LinearGradient(
                                  colors: [SetPal.hex(0x0e, 0x5c, 0x43),
                                           SetPal.hex(0x03, 0x21, 0x17)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(LinearGradient(
                                  colors: [SetPal.hex(0xe9, 0xf0, 0xe0),
                                           SetPal.hex(0xf7, 0xef, 0xdb)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)))
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(dark ? Color.white.opacity(0.25) : Color.white)
                            .frame(height: 16)
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(dark ? SetPal.gold.opacity(0.55) : Color.white)
                                .frame(height: 22)
                            RoundedRectangle(cornerRadius: 5)
                                .fill(dark ? Color.white.opacity(0.18) : Color.white)
                                .frame(height: 22)
                        }
                        RoundedRectangle(cornerRadius: 5)
                            .fill(dark ? Color.white.opacity(0.18) : Color.white)
                            .frame(height: 14)
                    }
                    .padding(10)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(SetPal.hex(0x0e, 0x6b, 0x4f)).clipShape(Circle())
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(minHeight: 74)
                Text("\(number) — \(title)").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.8)
                Text(desc).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(selected
                     ? (id == "strong"
                        ? setText("الافتراضية — مختارة للمعاينة", "widgetFace")
                        : setText("مختارة للمعاينة", "widgetFace"))
                     : setText("اخترها", "widgetFace"))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(selected ? SetPal.hex(0x0e, 0x6b, 0x4f)
                                     : SetPal.muted(scheme))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(selected ? SetPal.hex(0xdf, 0xf2, 0xe8)
                                : SetPal.hex(0xf1, 0xe9, 0xd6))
                    .clipShape(Capsule())
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.hex(0xff, 0xfd, 0xf7))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(selected ? SetPal.hex(0x0e, 0x6b, 0x4f)
                        : SetPal.hex(0xe2, 0xd8, 0xc4),
                        lineWidth: 2))
            .shadow(color: selected ? SetPal.hex(0x0e, 0x6b, 0x4f).opacity(0.25) : .clear,
                    radius: 8, y: 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .animation(.easeInOut(duration: 0.2), value: selected)
    }

    // MARK: Stage controls

    private var stageControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(setText("شوفها على الشاشة", "widgetSection"))
                .font(.system(size: 18, weight: .bold))
            segmented(options: [("calm", setText("الهدوء كاملة", "widgetCalm"), "١"),
                                ("strong", setText("الأقوى كاملة", "widgetStrong"), "٢"),
],
                      selection: $previewTab) { value in
                verdictShown = false
                if value == "calm" || value == "strong" { face = value }
            }
            segmented(options: [("home", setText("الشاشة الرئيسية", "widgetSection"), nil),
                                ("lock", setText("شاشة القفل", "widgetSection"), nil)],
                      selection: $screenTab)
            segmented(options: [("light", setText("فاتح", "light"), nil),
                                ("dark", setText("داكن", "dark"), nil)],
                      selection: Binding(get: { appearanceTab.isEmpty
                                              ? (scheme == .dark ? "dark" : "light")
                                              : appearanceTab },
                                         set: { appearanceTab = $0 }))
            Text(setText("المظهر هنا للمعاينة فقط — الويدجت الفعلية تتبع مظهر جهازك.",
                         "widgetSubtitle"))
                .font(.system(size: 12)).foregroundStyle(SetPal.muted(scheme))
            if previewTab == "strong" {
                styleRow
            }
        }
    }

    /// Stage mounts after the push settles (see stageReady). The
    /// placeholder keeps the section's place without building the
    /// preview subtree during navigation.
    @ViewBuilder private var stageArea: some View {
        // Build 87: heavy phone stage auto-mount crashed on device
        // (86). Lightweight static preview cards only — no
        // TimelineView, no sun-arc stage, nothing mounts on entry.
        VStack(alignment: .leading, spacing: 12) {
            if screenTab == "lock" {
                Text(setText("شاشة القفل — عدّاد الصلاة القادمة", "widgetSection"))
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(SetPal.hex(0x03, 0x21, 0x17)).clipShape(Capsule())
            }
            HStack(spacing: 12) {
                lightWidgetCard(title: setText("الصلاة القادمة", "widgetSection"),
                                symbol: "moon.stars.fill", dark: previewScheme == .dark || face == "strong")
                lightWidgetCard(title: setText("أذكار اليوم", "widgetSection"),
                                symbol: "sparkles", dark: previewScheme == .dark || face == "strong")
            }
            HStack(spacing: 12) {
                lightWidgetCard(title: setText("القبلة", "widgetSection"),
                                symbol: "location.north.fill", dark: previewScheme == .dark || face == "strong")
                lightWidgetCard(title: setText("التاريخ الهجري", "widgetSection"),
                                symbol: "calendar", dark: previewScheme == .dark || face == "strong")
            }
        }
    }

    private func lightWidgetCard(title: String, symbol: String, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(dark ? SetPal.gold : SetPal.hex(0x0e, 0x6b, 0x4f))
            Text(title).font(.system(size: 15, weight: .bold))
                .foregroundStyle(dark ? .white : .primary)
            Text(Prefs.city.name).font(.system(size: 12))
                .foregroundStyle(dark ? Color.white.opacity(0.75) : SetPal.muted(scheme))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(dark ? (style == "blackGold" ? Color.black : style == "glass" ? SetPal.hex(0x14, 0x3d, 0x33) : SetPal.hex(0x03, 0x21, 0x17)) : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .stroke(SetPal.gold.opacity(0.35), lineWidth: 1))
    }

    private func segmented(options: [(String, String, String?)],
                           selection: Binding<String>,
                           onSelect: ((String) -> Void)? = nil) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { value, label, number in
                let active = selection.wrappedValue == value
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selection.wrappedValue = value }
                    onSelect?(value)
                    haptic(true)
                } label: {
                    HStack(spacing: 6) {
                        if let number {
                            Text(number).font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(active ? .white : SetPal.muted(scheme))
                                .frame(width: 19, height: 19)
                                .background(active
                                            ? AnyShapeStyle(LinearGradient(
                                                colors: [SetPal.gold, SetPal.gold2],
                                                startPoint: .top, endPoint: .bottom))
                                            : AnyShapeStyle(SetPal.line(scheme)))
                                .clipShape(Circle())
                        }
                        Text(label).font(.system(size: 13.5, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? .white : SetPal.muted(scheme))
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(active ? SetPal.emerald : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(SetPal.hex(0xf1, 0xe9, 0xd6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var styleRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(setText("أسلوب الواجهة الثانية — جرّب التلاتة", "widgetStyle"))
                .font(.system(size: 14, weight: .bold)).foregroundStyle(SetPal.muted(scheme))
            HStack(spacing: 8) {
                stylePill("emerald", setText("زمردي", "widgetEmerald"),
                          SetPal.hex(0x0e, 0x6b, 0x4f),
                          setText("الأسلوب الزمردي — هوية سكينة", "widgetEmerald"))
                stylePill("blackGold", setText("أسود وذهبي", "widgetBlackGold"),
                          Color.black,
                          setText("أسلوب أسود وذهبي فاخر", "widgetBlackGold"))
                stylePill("glass", setText("زجاج سائل", "widgetGlass"),
                          SetPal.hex(0xbf, 0xe3, 0xc9),
                          setText("زجاج سائل شفاف فوق الخلفية", "widgetGlass"))
            }
        }
    }
    private func stylePill(_ id: String, _ label: String, _ dot: Color,
                           _ toast: String) -> some View {
        let active = style == id
        return Button {
            withAnimation(.easeInOut(duration: 0.35)) { style = id }
            haptic(true)
            toasts.show(toast, icon: "paintpalette.fill")
        } label: {
            HStack(spacing: 7) {
                Circle().fill(dot).frame(width: 17, height: 17)
                    .overlay(Circle().stroke(SetPal.gold, lineWidth: 1))
                Text(label).font(.system(size: 13, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(active ? .white : SetPal.muted(scheme))
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(active ? SetPal.emerald : SetPal.card(scheme))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(active ? SetPal.emerald : SetPal.line(scheme), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    // MARK: Stage (live phone preview)

    private var stage: some View {

    // MARK: Stage (live phone preview)

    private var stage: some View {
        Group {
            if previewTab == "compare" {
                HStack(alignment: .top, spacing: 12) {
                    compareColumn(faceID: "strong")
                    compareColumn(faceID: "calm")
                }
            } else {
                phonePreview(faceID: previewTab, mini: false, step: stageStep)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: style)
        .animation(.easeInOut(duration: 0.35), value: previewTab)
        .animation(.easeInOut(duration: 0.35), value: screenTab)
    }

    private func compareColumn(faceID: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(faceID == "calm" ? "١" : "٢")
                    .font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                               startPoint: .top, endPoint: .bottom))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(faceID == "calm" ? setText("الهدوء", "widgetCalm")
                         : setText("الأقوى", "widgetStrong"))
                        .font(.system(size: 17, weight: .bold)).lineLimit(1)
                    Text(faceID == "calm"
                         ? setText("بيضاء هادئة وواضحة", "widgetCalmSub")
                         : setText("زمردية بقوس شمس حي", "widgetStrongSub"))
                        .font(.system(size: 11.5)).foregroundStyle(SetPal.muted(scheme))
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            phonePreview(faceID: faceID, mini: true)
            VStack(alignment: .leading, spacing: 5) {
                ForEach(faceID == "calm"
                        ? [setText("قراءة أوضح في ضوء النهار", "widgetCalm"),
                           setText("شكل طبيعي قريب من ويدجت آيفون", "widgetCalm"),
                           setText("مناسبة للخلفيات الفاتحة", "widgetCalm")]
                        : [setText("قوس شمس يتحرك مع يومك", "widgetStrong"),
                           setText("حضور زمردي وذهبي مميز", "widgetStrong"),
                           setText("ثلاثة أساليب: زمردي وأسود وذهبي وزجاج", "widgetStrong")],
                        id: \.self) { line in
                    HStack(alignment: .top, spacing: 6) {
                        Text("◆").font(.system(size: 9)).foregroundStyle(SetPal.gold)
                            .padding(.top, 3)
                        Text(line).font(.system(size: 12))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Button {
                face = faceID
                previewTab = faceID
                haptic(true)
                toasts.show(setText("اخترت «\(faceID == "calm" ? "الهدوء" : "الأقوى")» للمعاينة على الشاشتين",
                                    "widgetFace"),
                            icon: "checkmark.circle.fill")
            } label: {
                Text(setText("شوفها كاملة على شاشة", "widgetSection"))
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(SetPal.emerald).clipShape(RoundedRectangle(cornerRadius: 13))
            }
            .buttonStyle(PressStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var comparisonExtras: some View {
        VStack(alignment: .leading, spacing: 12) {
            if verdictShown {
                Text(setText("الخلاصة: «الأقوى» للهوية والحضور وقوس الشمس، و«الهدوء» للبساطة والوضوح. الاتنين بنفس البيانات الحقيقية — اختر اللي يناسب شاشتك.",
                             "widgetSubtitle"))
                    .font(.system(size: 14, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [SetPal.gold.opacity(0.18),
                                                        SetPal.emerald2.opacity(0.12)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(SetPal.gold.opacity(0.6), lineWidth: 1))
            }
            Text(setText("مقارنة سريعة", "widgetSection")).font(.system(size: 17, weight: .bold))
            VStack(spacing: 0) {
                compareRow(setText("الشكل", "widgetSection"),
                           setText("بطاقات بيضاء هادئة", "widgetCalm"),
                           setText("زمردي وذهبي بقوس شمس", "widgetStrong"))
                Divider()
                compareRow(setText("البطل", "widgetSection"),
                           setText("الصلاة القادمة وعدّادها", "widgetCalm"),
                           setText("قوس الشمس الحي", "widgetStrong"))
                Divider()
                compareRow(setText("القراءة", "widgetSection"),
                           setText("أوضح في النهار", "widgetCalm"),
                           setText("أقوى حضورًا في الليل", "widgetStrong"))
                Divider()
                compareRow(setText("القفل", "widgetSection"),
                           setText("دوائر بيضاء بسيطة", "widgetCalm"),
                           setText("دوائر زجاجية بحلقة ذهبية", "widgetStrong"))
                Divider()
                compareRow(setText("تناسب", "widgetSection"),
                           setText("الخلفيات الفاتحة", "widgetCalm"),
                           setText("الخلفيات الداكنة والمميزة", "widgetStrong"))
            }
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
        }
    }
    private func compareRow(_ title: String, _ calm: String, _ strong: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .bold))
                .frame(width: 52, alignment: .leading)
            Text(calm).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(strong).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 10)
    }

    // MARK: All widgets + steps

    private var allWidgetsHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(setText("كل الويدجت", "widgetSection")).font(.system(size: 19, weight: .bold))
            Text(setText("اضغط أي ويدجت لتشوفه على الشاشة", "widgetSubtitle"))
                .font(.system(size: 13)).foregroundStyle(SetPal.muted(scheme))
        }
    }

    @ViewBuilder private func widgetRows(_ proxy: ScrollViewProxy) -> some View {
                widgetRow("hero", "sun.max.fill", setText("ويدجت البطل", "widgetSection"),
                          setText("قوس الشمس والصلاة القادمة والعدّاد الحي", "widgetStrong"),
                          setText("كبير", "widgetSection"), proxy)
                widgetRow("times", "clock.fill", setText("مواقيت اليوم", "todayTimesW"),
                          setText("المواقيت الستة لمدينتك مع تمييز القادمة", "todayTimesW"),
                          setText("متوسط / كبير", "widgetSection"), proxy)
                widgetRow("next", "moon.fill", setText("الصلاة القادمة", "nextPrayer"),
                          setText("اسم الصلاة ووقتها والوقت المتبقي", "nextPrayer"),
                          setText("صغير", "widgetSection"), proxy)
                widgetRow("ayah", "book.fill", setText("آية اليوم", "verseOfDay"),
                          setText("آية تتجدد كل يوم من المصحف", "verseOfDay"),
                          setText("صغير / متوسط", "widgetSection"), proxy)
                widgetRow("dhikr", "hands.sparkles.fill", setText("ذكر اليوم", "dhikrOfDayW"),
                          setText("ذكر اليوم وأقسام أذكارك المنجزة", "dhikrOfDayW"),
                          setText("صغير", "widgetSection"), proxy)
                widgetRow("tasbeeh", "circle.grid.cross.fill", setText("السبحة", "tasbeeh"),
                          setText("عدّاد سبحتك الحالي والمجموع", "tasbeeh"),
                          setText("صغير", "widgetSection"), proxy)
                widgetRow("hijri", "calendar", setText("التاريخ الهجري", "hijriCalendar"),
                          setText("اليوم والشهر والسنة والأيام البيض", "hijriCalendar"),
                          setText("متوسط", "widgetSection"), proxy)
                widgetRow("khatma", "book.pages.fill", setText("تقدم الختمة", "khatma"),
                          setText("صفحاتك من ٦٠٤ ونسبة تقدمك", "khatma"),
                          setText("صغير", "widgetSection"), proxy)
                widgetRow("salawat", "heart.fill", setText("الصلاة على النبي ﷺ", "salawat"),
                          setText("عدّاد صلواتك اليوم", "salawat"),
                          setText("صغير", "widgetSection"), proxy)
                widgetRow("lock", "lock.fill", setText("ويدجت شاشة القفل", "widgetSection"),
                          setText("الصلاة القادمة والهجري والسبحة على القفل", "widgetSection"),
                          setText("قفل", "widgetSection"), proxy)
    }

    private func widgetRow(_ id: String, _ icon: String, _ name: String,
                           _ desc: String, _ size: String,
                           _ proxy: ScrollViewProxy) -> some View {
        Button {
            if previewTab == "compare" { previewTab = face }
            screenTab = id == "lock" ? "lock" : "home"
            if !stageReady { stageReady = true; stageStep = 3 }
            withAnimation(.easeInOut(duration: 0.45)) {
                proxy.scrollTo("widgetStage", anchor: .top)
            }
            highlight = id
            haptic(true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                if highlight == id { highlight = nil }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(LinearGradient(colors: [SetPal.emerald2, SetPal.emerald],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(size: 15.5, weight: .bold)).foregroundStyle(.primary)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Text(desc).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(size).font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SetPal.gold)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(SetPal.gold.opacity(0.14)).clipShape(Capsule())
                    .lineLimit(1).fixedSize()
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(highlight == id ? SetPal.gold : SetPal.line(scheme),
                        lineWidth: highlight == id ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .revealOnAppear(0)
    }

    private var addSteps: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(setText("إزاي تضيف الويدجت؟", "widgetSection"))
                .font(.system(size: 19, weight: .bold))
            VStack(spacing: 0) {
                stepRow(1, setText("اضغط مطوّلًا على مكان فاضي في الشاشة الرئيسية", "widgetSection"))
                Divider().padding(.leading, 52)
                stepRow(2, setText("اضغط علامة + وابحث عن سكينة", "widgetSection"))
                Divider().padding(.leading, 52)
                stepRow(3, setText("اختر الويدجت والحجم — صغير أو متوسط أو كبير — واضغط «إضافة»",
                                   "widgetSection"))
                Divider().padding(.leading, 52)
                stepRow(4, setText("لشاشة القفل: اضغط مطوّلًا عليها ثم «تخصيص» واختر ويدجت سكينة",
                                   "widgetSection"))
            }
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
            Text(setText("دي معاينة بمواقيت مدينتك وعدّادك الحي — الإضافة الفعلية على شاشتك تتم من التطبيق، والواجهة والأسلوب اللي تختارهم هنا بيوصلوا للويدجت المثبتة.",
                         "widgetSubtitle"))
                .font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    private func stepRow(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(L10n.num(n)).font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                           startPoint: .top, endPoint: .bottom))
                .clipShape(Circle())
            Text(text).font(.system(size: 14.5))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
    }

    // MARK: Phone preview

    private struct WPal {
        var stage: [Color]; var card: Color; var ink: Color; var sub: Color
        var line: Color; var hero: [Color]; var heroInk: Color; var chip: Color
        var glass: Bool
    }
    private func palette(faceID: String) -> WPal {
        let dark = previewScheme == .dark
        if faceID == "calm" {
            return WPal(stage: dark ? [SetPal.hex(0x0d, 0x20, 0x19), SetPal.hex(0x06, 0x12, 0x0e)]
                                    : [SetPal.hex(0xe9, 0xf0, 0xe0), SetPal.hex(0xf7, 0xef, 0xdb)],
                        card: dark ? SetPal.hex(0x14, 0x2a, 0x21) : .white,
                        ink: dark ? .white : SetPal.hex(0x12, 0x24, 0x1c),
                        sub: dark ? SetPal.hex(0x9d, 0xb3, 0xa8) : SetPal.hex(0x5d, 0x72, 0x68),
                        line: dark ? SetPal.hex(0x1e, 0x35, 0x2a) : SetPal.hex(0xdc, 0xe6, 0xdf),
                        hero: dark ? [SetPal.hex(0x14, 0x2a, 0x21), SetPal.hex(0x0d, 0x20, 0x19)]
                                   : [.white, SetPal.hex(0xf7, 0xef, 0xdb)],
                        heroInk: dark ? .white : SetPal.hex(0x12, 0x24, 0x1c),
                        chip: dark ? Color.white.opacity(0.10) : SetPal.hex(0xee, 0xf3, 0xf0),
                        glass: false)
        }
        switch style {
        case "blackGold":
            return WPal(stage: [SetPal.hex(0x1c, 0x16, 0x0c), SetPal.hex(0x07, 0x05, 0x03),
                                 SetPal.hex(0x12, 0x0d, 0x06)],
                        card: SetPal.hex(0x21, 0x1a, 0x0e), ink: SetPal.hex(0xf5, 0xeb, 0xd7),
                        sub: SetPal.hex(0xc9, 0xb4, 0x8a), line: SetPal.hex(0x4a, 0x3a, 0x1c),
                        hero: [SetPal.hex(0x2c, 0x21, 0x10), SetPal.hex(0x14, 0x10, 0x0a)],
                        heroInk: SetPal.hex(0xf5, 0xeb, 0xd7),
                        chip: Color.white.opacity(0.08), glass: false)
        case "glass":
            return WPal(stage: [SetPal.hex(0x0e, 0x6b, 0x4f), SetPal.hex(0x04, 0x30, 0x1f),
                                 SetPal.hex(0x07, 0x50, 0x3c)],
                        card: Color.white.opacity(0.14), ink: .white,
                        sub: Color.white.opacity(0.78), line: SetPal.gold.opacity(0.55),
                        hero: [Color.white.opacity(0.18), Color.white.opacity(0.08)],
                        heroInk: .white, chip: Color.white.opacity(0.16), glass: true)
        default:
            return WPal(stage: dark ? [SetPal.hex(0x07, 0x12, 0x0e), SetPal.hex(0x04, 0x30, 0x1f)]
                                    : [SetPal.hex(0xe6, 0xef, 0xe4), SetPal.hex(0xf3, 0xe9, 0xd2)],
                        card: dark ? SetPal.hex(0x10, 0x21, 0x1a) : .white,
                        ink: dark ? .white : SetPal.hex(0x12, 0x24, 0x1c),
                        sub: dark ? SetPal.hex(0x9d, 0xb3, 0xa8) : SetPal.hex(0x5d, 0x72, 0x68),
                        line: dark ? SetPal.hex(0x1e, 0x35, 0x2a) : SetPal.hex(0xdc, 0xe6, 0xdf),
                        hero: [SetPal.hex(0x0e, 0x6b, 0x4f), SetPal.hex(0x04, 0x30, 0x1f)],
                        heroInk: .white,
                        chip: Color.white.opacity(0.16), glass: false)
        }
    }

    private func phonePreview(faceID: String, mini: Bool, step: Int = 3) -> some View {
        let pal = palette(faceID: faceID)
        return VStack(spacing: mini ? 8 : 12) {
            statusBar(pal, mini: mini)
            if screenTab == "lock" {
                lockPreview(faceID: faceID, pal: pal, mini: mini)
            } else {
                homePreview(faceID: faceID, pal: pal, mini: mini, step: step)
            }
        }
        .padding(mini ? 11 : 16)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: pal.stage, startPoint: .topLeading,
                                   endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: mini ? 26 : 34))
        .overlay(RoundedRectangle(cornerRadius: mini ? 26 : 34)
            .stroke(pal.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
    }

    private func statusBar(_ pal: WPal, mini: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            HStack {
                Text(Fmt.time(context.date))
                    .font(.system(size: mini ? 11 : 13, weight: .bold))
                    .environment(\.layoutDirection, .leftToRight)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "wifi").font(.system(size: mini ? 9 : 11))
                    Text(setText("٨٢٪", "widgetSection"))
                        .font(.system(size: mini ? 10 : 12, weight: .semibold))
                    Image(systemName: "battery.75").font(.system(size: mini ? 11 : 14))
                }
            }
            .foregroundStyle(pal.ink)
        }
    }

    private func homePreview(faceID: String, pal: WPal, mini: Bool, step: Int = 3) -> some View {
        VStack(spacing: mini ? 8 : 12) {
            heroCard(faceID: faceID, pal: pal, mini: mini)
                .highlightRing(highlight == "hero" || highlight == "next")
            if mini {
                smallCard("ayah", "book.fill", setText("آية اليوم", "verseOfDay"),
                          HomeData.verseOfDay.0, HomeData.verseOfDay.1, pal, mini)
                HStack(spacing: 8) {
                    smallCard("dhikr", "hands.sparkles.fill",
                              setText("ذكر اليوم", "dhikrOfDayW"),
                              dhikrLabel, adhkarLabel, pal, mini)
                    smallCard("salawat", "heart.fill", setText("الصلاة على النبي", "salawat"),
                              L10n.num(salawatCount), setText("اليوم", "todayWord"), pal, mini)
                }
                hijriCard(pal, mini)
            } else if step >= 2 {
                HStack(alignment: .top, spacing: 12) {
                    smallCard("ayah", "book.fill", setText("آية اليوم", "verseOfDay"),
                              HomeData.verseOfDay.0, HomeData.verseOfDay.1, pal, mini)
                    nextPrayerCard(pal)
                }
                HStack(alignment: .top, spacing: 12) {
                    smallCard("dhikr", "hands.sparkles.fill",
                              setText("ذكر اليوم", "dhikrOfDayW"),
                              dhikrLabel, adhkarLabel, pal, mini)
                    tasbeehCard(pal)
                }
                HStack(alignment: .top, spacing: 12) {
                    hijriCard(pal, mini)
                    khatmaCard(pal)
                }
                smallCard("salawat", "heart.fill", setText("الصلاة على النبي ﷺ", "salawat"),
                          L10n.num(salawatCount), setText("صلواتك اليوم", "salawat"), pal, mini)
                timesCard(pal)
            }
            if step >= 3 { dock(pal, mini: mini) }
        }
    }

    private var dhikrLabel: String {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour < 12 ? setText("أذكار الصباح", "morningAdhkar")
                         : setText("أذكار المساء", "eveningAdhkar")
    }
    private var adhkarLabel: String {
        let done = UserDefaults.standard.string(forKey: "adhkarDoneDate") == HomeData.todayKey
            ? UserDefaults.standard.integer(forKey: "adhkarDoneCount") : 0
        return setText("أنجزت \(L10n.num(done)) أقسام اليوم", "adhkar")
    }
    private var salawatCount: Int {
        UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
            ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
    }

    private func cardChrome(_ pal: WPal, mini: Bool) -> some View {
        RoundedRectangle(cornerRadius: mini ? 17 : 24)
            .fill(pal.card)
            .overlay(RoundedRectangle(cornerRadius: mini ? 17 : 24)
                .stroke(pal.line, lineWidth: 1))
    }
    private func caption(_ icon: String, _ title: String, _ size: String,
                         _ pal: WPal) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                .foregroundStyle(SetPal.gold)
            Text(title).font(.system(size: 11.5, weight: .bold)).foregroundStyle(pal.sub)
                .lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 2)
            Text(size).font(.system(size: 10.5, weight: .bold)).foregroundStyle(SetPal.gold)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(SetPal.gold.opacity(0.14)).clipShape(Capsule())
                .lineLimit(1).fixedSize()
        }
    }
    private func smallCard(_ id: String, _ icon: String, _ title: String,
                           _ value: String, _ sub: String, _ pal: WPal,
                           _ mini: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            caption(icon, title, setText("صغير", "widgetSection"), pal)
            Text(value).font(.system(size: mini ? 17 : 21, weight: .bold))
                .foregroundStyle(pal.ink).lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text(sub).font(.system(size: 12.5)).foregroundStyle(pal.sub)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(mini ? 11 : 14)
        .frame(maxWidth: .infinity, minHeight: mini ? 104 : 138, alignment: .leading)
        .background(cardChrome(pal, mini: mini))
        .highlightRing(highlight == id)
    }
    private func nextPrayerCard(_ pal: WPal) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let next = Prefs.calculator.nextAndPrevious(at: context.date).next
            VStack(alignment: .leading, spacing: 7) {
                caption("moon.fill", setText("الصلاة القادمة", "nextPrayer"),
                        setText("صغير", "widgetSection"), pal)
                Text(next.0.localizedName).font(.system(size: 27, weight: .bold))
                    .foregroundStyle(pal.ink).lineLimit(1).minimumScaleFactor(0.7)
                Text(Fmt.time(next.1)).font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(SetPal.gold)
                Spacer(minLength: 0)
                Text("\(setText("متبقي", "remainingWord")) \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                    .font(.system(size: 12.5)).foregroundStyle(pal.sub)
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 138, alignment: .leading)
            .background(cardChrome(pal, mini: false))
        }
        .highlightRing(highlight == "next")
    }
    private func tasbeehCard(_ pal: WPal) -> some View {
        let count = UserDefaults.standard.integer(forKey: "tasbeehCount")
        let total = UserDefaults.standard.integer(forKey: "tasbeehTotal")
        return VStack(alignment: .leading, spacing: 7) {
            caption("circle.grid.cross.fill", setText("السبحة", "tasbeeh"),
                    setText("صغير", "widgetSection"), pal)
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(SetPal.gold.opacity(0.30), lineWidth: 6)
                    Circle().trim(from: 0, to: Double(count % 33) / 33)
                        .stroke(SetPal.gold, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(L10n.num(count)).font(.system(size: 17, weight: .bold))
                        .foregroundStyle(pal.ink).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .frame(width: 66, height: 66)
                VStack(alignment: .leading, spacing: 3) {
                    Text(setText("العدد الحالي", "tasbeeh")).font(.system(size: 12.5))
                        .foregroundStyle(pal.sub)
                    Text("\(setText("المجموع", "totalWord")) \(L10n.num(total))")
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(pal.ink)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 138, alignment: .leading)
        .background(cardChrome(pal, mini: false))
        .highlightRing(highlight == "tasbeeh")
    }
    private func hijriCard(_ pal: WPal, _ mini: Bool) -> some View {
        let day = HomeData.hijriDay()
        let inside = (13...15).contains(day)
        return VStack(alignment: .leading, spacing: 7) {
            caption("calendar", setText("التاريخ الهجري", "hijriCalendar"),
                    setText("متوسط", "widgetSection"), pal)
            Text(Fmt.hijri(Date())).font(.system(size: mini ? 16 : 19, weight: .bold))
                .foregroundStyle(pal.ink).lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 7) {
                ForEach([13, 14, 15], id: \.self) { d in
                    Text(L10n.num(d)).font(.system(size: 13, weight: .bold))
                        .foregroundStyle(day == d ? .black : pal.ink)
                        .frame(width: 34, height: 34)
                        .background(day == d ? SetPal.gold : pal.chip)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                Text(inside ? setText("الأيام البيض الآن", "whiteDays")
                     : setText("متبقي \(L10n.num(HomeData.daysToWhiteDays())) أيام للأيام البيض",
                               "whiteDays"))
                    .font(.system(size: 12)).foregroundStyle(pal.sub)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(mini ? 11 : 14)
        .frame(maxWidth: .infinity, minHeight: mini ? 104 : 138, alignment: .leading)
        .background(cardChrome(pal, mini: mini))
        .highlightRing(highlight == "hijri")
    }
    private func khatmaCard(_ pal: WPal) -> some View {
        let pages = UserDefaults.standard.integer(forKey: "khatmaPagesTotal")
        let percent = pages * 100 / 604
        return VStack(alignment: .leading, spacing: 7) {
            caption("book.pages.fill", setText("تقدم الختمة", "khatma"),
                    setText("صغير", "widgetSection"), pal)
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(SetPal.gold.opacity(0.30), lineWidth: 6)
                    Circle().trim(from: 0, to: Double(pages) / 604)
                        .stroke(SetPal.gold, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(L10n.num(percent))٪").font(.system(size: 15, weight: .bold))
                        .foregroundStyle(pal.ink).lineLimit(1).minimumScaleFactor(0.6)
                }
                .frame(width: 66, height: 66)
                Text(setText("\(L10n.num(pages)) صفحة من ٦٠٤", "khatma"))
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(pal.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 138, alignment: .leading)
        .background(cardChrome(pal, mini: false))
        .highlightRing(highlight == "khatma")
    }
    private func timesCard(_ pal: WPal) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let today = Prefs.calculator.times(on: context.date)
            let next = Prefs.calculator.nextAndPrevious(at: context.date).next.0
            VStack(alignment: .leading, spacing: 10) {
                caption("clock.fill",
                        setText("مواقيت اليوم — \(Prefs.city.name)", "todayTimesW"),
                        setText("متوسط", "widgetSection"), pal)
                HStack(spacing: 4) {
                    ForEach(today.ordered, id: \.prayer) { item in
                        let isNext = item.prayer == next
                        VStack(spacing: 3) {
                            Text(item.prayer.localizedName)
                                .font(.system(size: 12.5, weight: isNext ? .bold : .regular))
                                .lineLimit(1).minimumScaleFactor(0.65)
                            Text(Fmt.time(item.time))
                                .font(.system(size: 13.5, weight: .semibold))
                                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        }
                        .foregroundStyle(isNext ? SetPal.hex(0x4a, 0x35, 0x08) : pal.ink)
                        .opacity(item.time < context.date && !isNext ? 0.45 : 1)
                        .frame(maxWidth: .infinity).padding(.vertical, 8).padding(.horizontal, 2)
                        .background(isNext
                                    ? AnyShapeStyle(LinearGradient(
                                        colors: [SetPal.gold, SetPal.gold2],
                                        startPoint: .top, endPoint: .bottom))
                                    : AnyShapeStyle(pal.chip))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardChrome(pal, mini: false))
        }
        .highlightRing(highlight == "times")
    }
    private func dock(_ pal: WPal, mini: Bool) -> some View {
        HStack(spacing: mini ? 10 : 16) {
            dockApp("moon.fill", setText("سكينة", "widgetSection"), SetPal.emerald2, pal, mini)
            dockApp("safari.fill", setText("سفاري", "widgetSection"),
                    SetPal.hex(0x1b, 0x6f, 0xd6), pal, mini)
            dockApp("message.fill", setText("رسائل", "widgetSection"),
                    SetPal.hex(0x2e, 0xc4, 0x4f), pal, mini)
            dockApp("photo.fill", setText("الصور", "widgetSection"),
                    SetPal.hex(0xf2, 0xb8, 0x05), pal, mini)
        }
        .padding(.horizontal, mini ? 12 : 18).padding(.vertical, mini ? 9 : 12)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }
    private func dockApp(_ icon: String, _ name: String, _ color: Color,
                         _ pal: WPal, _ mini: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: mini ? 16 : 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: mini ? 36 : 46, height: mini ? 36 : 46)
                .background(color).clipShape(RoundedRectangle(cornerRadius: 13))
            Text(name).font(.system(size: 10.5)).foregroundStyle(pal.ink).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func heroCard(faceID: String, pal: WPal, mini: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let calc = Prefs.calculator
            let today = calc.times(on: context.date)
            let next = calc.nextAndPrevious(at: context.date).next
            let remaining = next.1.timeIntervalSince(context.date)
            VStack(spacing: mini ? 7 : 10) {
                HStack {
                    Text(setText("سكينة — \(Prefs.city.name)", "widgetSection"))
                        .font(.system(size: mini ? 12 : 13.5, weight: .bold))
                    Spacer()
                    Text(Fmt.hijri(Date())).font(.system(size: mini ? 11 : 12.5))
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .foregroundStyle(pal.heroInk.opacity(0.85))
                if faceID == "strong" {
                    SunArcPreview(today: today, now: context.date, next: next.0)
                        .frame(height: mini ? 64 : 104)
                }
                Text(setText("الصلاة القادمة", "nextPrayer"))
                    .font(.system(size: mini ? 12.5 : 14, weight: .semibold))
                    .foregroundStyle(pal.heroInk.opacity(0.85))
                Text(next.0.localizedName)
                    .font(.system(size: mini ? 26 : 37, weight: .bold))
                    .foregroundStyle(pal.heroInk).lineLimit(1).minimumScaleFactor(0.7)
                Text(Fmt.time(next.1))
                    .font(.system(size: mini ? 15 : 19, weight: .semibold))
                    .foregroundStyle(SetPal.gold)
                Text("\(setText("متبقي", "remainingWord")) \(Fmt.countdown(remaining))")
                    .font(.system(size: mini ? 12.5 : 14, weight: .bold))
                    .foregroundStyle(pal.heroInk).monospacedDigit()
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(pal.chip).clipShape(Capsule())
                    .overlay(Capsule().stroke(SetPal.gold.opacity(0.55), lineWidth: 1))
                if faceID == "calm" {
                    let prev = calc.nextAndPrevious(at: context.date).previous
                    let span = max(1, next.1.timeIntervalSince(prev?.1 ?? context.date))
                    let done = min(1, max(0, context.date.timeIntervalSince(prev?.1 ?? context.date) / span))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(pal.line)
                            Capsule().fill(SetPal.gold)
                                .frame(width: geo.size.width * done)
                        }
                    }
                    .frame(height: 5)
                    .environment(\.layoutDirection, .leftToRight)
                }
                HStack(spacing: 4) {
                    ForEach(today.ordered, id: \.prayer) { item in
                        let isNext = item.prayer == next.0
                        VStack(spacing: 2) {
                            Text(item.prayer.localizedName)
                                .font(.system(size: mini ? 10 : 11.5,
                                              weight: isNext ? .bold : .regular))
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Text(Fmt.time(item.time))
                                .font(.system(size: mini ? 10 : 11.5, weight: .semibold))
                                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
                        }
                        .foregroundStyle(isNext ? SetPal.hex(0x4a, 0x35, 0x08) : pal.heroInk)
                        .opacity(item.time < context.date && !isNext ? 0.5 : 1)
                        .frame(maxWidth: .infinity).padding(.vertical, 6).padding(.horizontal, 1)
                        .background(isNext ? AnyShapeStyle(SetPal.gold)
                                    : AnyShapeStyle(pal.chip))
                        .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                }
                Text(setText("متبقي \(Fmt.countdown(remaining)) على \(next.0.localizedName)",
                             "remainingWord"))
                    .font(.system(size: mini ? 11.5 : 12.5, weight: .semibold))
                    .foregroundStyle(pal.heroInk.opacity(0.9)).monospacedDigit()
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(pal.chip).clipShape(Capsule())
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(mini ? 13 : 18)
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: pal.hero, startPoint: .topLeading,
                                       endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: mini ? 22 : 30))
            .overlay(RoundedRectangle(cornerRadius: mini ? 22 : 30)
                .stroke(SetPal.gold.opacity(0.45), lineWidth: 1))
            .shadow(color: .black.opacity(0.16), radius: 10, y: 5)
        }
    }

    private func lockPreview(faceID: String, pal: WPal, mini: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let next = Prefs.calculator.nextAndPrevious(at: context.date).next
            let hijriMonth = Calendar(identifier: .islamicUmmAlQura)
                .component(.month, from: context.date)
            let monthNames = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى",
                              "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال",
                              "ذو القعدة", "ذو الحجة"]
            VStack(spacing: mini ? 9 : 14) {
                VStack(spacing: 3) {
                    Text(Fmt.gregorian(context.date))
                        .font(.system(size: mini ? 12 : 14.5, weight: .semibold))
                    Text(Fmt.hijri(context.date))
                        .font(.system(size: mini ? 11 : 13))
                        .foregroundStyle(pal.ink.opacity(0.8))
                    Text(lockClock(context.date))
                        .font(.system(size: mini ? 46 : 74, weight: .bold, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .foregroundStyle(pal.ink)
                HStack(spacing: mini ? 9 : 14) {
                    lockCircle(icon: "moon.fill", value: next.0.localizedName,
                               label: Fmt.time(next.1), pal: pal, mini: mini,
                               ring: faceID == "strong")
                    lockCircle(icon: "calendar",
                               value: (1...12).contains(hijriMonth)
                                   ? monthNames[hijriMonth - 1] : "",
                               label: Fmt.hijri(context.date), pal: pal, mini: mini,
                               ring: false)
                    lockCircle(icon: "circle.grid.cross.fill",
                               value: L10n.num(UserDefaults.standard
                                   .integer(forKey: "tasbeehCount")),
                               label: setText("سبحة", "tasbeeh"), pal: pal, mini: mini,
                               ring: false)
                }
                HStack(spacing: 8) {
                    Image(systemName: "moon.fill").foregroundStyle(SetPal.gold)
                    Text("\(next.0.localizedName) \(Fmt.time(next.1))")
                        .font(.system(size: mini ? 13 : 15, weight: .bold))
                    Text("· \(Fmt.countdown(next.1.timeIntervalSince(context.date)))")
                        .font(.system(size: mini ? 13 : 15)).monospacedDigit()
                }
                .foregroundStyle(pal.ink)
                .padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: 320)
                .background(pal.chip).clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20)
                    .stroke(SetPal.gold.opacity(0.5), lineWidth: 1))
                .lineLimit(1).minimumScaleFactor(0.75)
                .highlightRing(highlight == "lock")
                HStack {
                    lockButton("flashlight.on.fill", pal, mini)
                    Spacer()
                    lockButton("camera.fill", pal, mini)
                }
                .padding(.horizontal, 6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, mini ? 8 : 16)
        }
    }
    private func lockClock(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm"
        return f.string(from: date)
    }
    private func lockCircle(icon: String, value: String, label: String,
                            pal: WPal, mini: Bool, ring: Bool) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon).font(.system(size: mini ? 13 : 17))
                .foregroundStyle(SetPal.gold)
            Text(value).font(.system(size: mini ? 12.5 : 16, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: mini ? 9.5 : 11))
                .foregroundStyle(pal.ink.opacity(0.75))
                .lineLimit(1).minimumScaleFactor(0.55)
        }
        .foregroundStyle(pal.ink)
        .frame(width: mini ? 47 : 72, height: mini ? 47 : 72)
        .background(pal.chip).clipShape(Circle())
        .overlay(Circle().stroke(ring ? SetPal.gold : pal.line,
                                 lineWidth: ring ? 2 : 1))
    }
    private func lockButton(_ icon: String, _ pal: WPal, _ mini: Bool) -> some View {
        Image(systemName: icon).font(.system(size: mini ? 15 : 19))
            .foregroundStyle(pal.ink)
            .frame(width: mini ? 38 : 50, height: mini ? 38 : 50)
            .background(pal.chip).clipShape(Circle())
    }
}

/// Gold highlight ring when a row in «كل الويدجت» is tapped (2.2s).
extension View {
    func highlightRing(_ on: Bool) -> some View {
        overlay(RoundedRectangle(cornerRadius: 24)
            .stroke(on ? SetPal.gold : Color.clear, lineWidth: 3))
            .shadow(color: on ? SetPal.gold.opacity(0.55) : .clear, radius: 10)
            .scaleEffect(on ? 1.02 : 1)
            .animation(.easeInOut(duration: 0.3), value: on)
    }
}

/// Sun arc for the widget preview hero: Fajr (right, RTL) to Isha
/// (left), gold progress, six prayer dots, sun/crescent marker.
struct SunArcPreview: View {
    let today: DayPrayerTimes
    let now: Date
    let next: Prayer
    @State private var pulse = false
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let items = today.ordered
            let start = items.first?.time ?? now
            let end = items.last?.time ?? now
            let span = max(1, end.timeIntervalSince(start))
            let nowT = min(1, max(0, now.timeIntervalSince(start) / span))
            let night = now < start || now > end
            ZStack {
                arcPath(w: w, h: h, from: 0, to: 1)
                    .stroke(Color.white.opacity(0.20),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round))
                arcPath(w: w, h: h, from: 0, to: nowT)
                    .stroke(LinearGradient(colors: [SetPal.gold, SetPal.gold2],
                                           startPoint: .trailing, endPoint: .leading),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round))
                ForEach(items, id: \.prayer) { item in
                    let t = min(1, max(0, item.time.timeIntervalSince(start) / span))
                    Circle()
                        .fill(item.prayer == next ? SetPal.gold : Color.white.opacity(0.35))
                        .frame(width: item.prayer == next ? 11 : 7,
                               height: item.prayer == next ? 11 : 7)
                        .position(arcPoint(t: t, w: w, h: h))
                }
                ZStack {
                    Circle().fill(SetPal.gold.opacity(0.35))
                        .frame(width: 34, height: 34)
                        .scaleEffect(1.12)
                    Image(systemName: night ? "moon.fill" : "sun.max.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(SetPal.gold2)
                }
                .position(arcPoint(t: nowT, w: w, h: h))

            }
            .onAppear { pulse = true }
        }
    }
    private func arcPoint(t: Double, w: CGFloat, h: CGFloat) -> CGPoint {
        // RTL: t=0 (Fajr) at right, t=1 (Isha) at left.
        let x = w - 14 - CGFloat(t) * (w - 28)
        let y = h - 8 - sin(CGFloat(t) * .pi) * (h - 26)
        return CGPoint(x: x, y: y)
    }
    private func arcPath(w: CGFloat, h: CGFloat, from: Double, to: Double) -> Path {
        Path { path in
            guard to > from else { return }
            let steps = 48
            for i in 0...steps {
                let t = from + (to - from) * Double(i) / Double(steps)
                let point = arcPoint(t: t, w: w, h: h)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }
}
