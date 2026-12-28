import SwiftUI


struct AchievementCard: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme

    private var prayedCount: Int { store.achievement.prayed }
    private var percent: Int { Int((store.achievement.value * 100).rounded()) }

    var body: some View {
        let theme = Theme(scheme: scheme)
        HStack(spacing: 16) {
            DSRing(value: Double(percent) / 100, color: DS.amber,
                   track: theme.surface2, labelColor: theme.ink)
            VStack(spacing: 9) {
                row("moon.stars.fill", "الصلوات", "\(prayedCount) / ٥",
                    Double(prayedCount) / 5, theme)
                row("sparkles", "الأذكار", "\(Int(store.achievement.adhkar * 100))٪",
                    store.achievement.adhkar, theme)
                row("circle.dotted.circle", "السبحة",
                    "\(min(store.tasbeehTodayCount(), 33)) / ٣٣",
                    Double(min(store.tasbeehTodayCount(), 33)) / 33, theme)
                row("book.fill", "الوِرد", "\(Int(store.wardToday() * 100))٪",
                    store.wardToday(), theme)
            }
        }
        .padding(18)
        .dsCard(theme, radius: 28)
    }
    private func row(_ icon: String, _ title: String, _ value: String,
                     _ progress: Double, _ theme: Theme) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 17))
                .foregroundColor(scheme == .dark ? DS.amberLight : DS.green700)
                .frame(width: 22)
            Text(title).font(store.font(13.5)).foregroundColor(theme.ink)
            DSProgress(value: progress, color: DS.green600, track: theme.surface2, height: 6)
                .frame(minWidth: 44)
            Text(value).font(store.font(13.5, .semibold)).foregroundColor(theme.ink)
                .monospacedDigit()
        }
    }
}

struct QuickSearchSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""

    private struct Entry: Identifiable {
        let id: String
        let title: String
        let kind: String
        let icon: String
        let action: () -> Void
    }
    private var entries: [Entry] {
        [
            Entry(id: "الرئيسية", title: "الرئيسية", kind: "قسم", icon: "house.fill") { store.tab = 0 },
            Entry(id: "المواقيت والقبلة", title: "المواقيت والقبلة", kind: "قسم", icon: "clock.fill") { store.tab = 1 },
            Entry(id: "المصحف", title: "المصحف", kind: "قسم", icon: "book.fill") { store.tab = 2 },
            Entry(id: "أذكار الصباح", title: "أذكار الصباح", kind: "ذكر", icon: "sunrise.fill") {
                store.adhkarCategory = 0; store.tab = 3
            },
            Entry(id: "أذكار المساء", title: "أذكار المساء", kind: "ذكر", icon: "sunset.fill") {
                store.adhkarCategory = 1; store.tab = 3
            },
            Entry(id: "السبحة", title: "السبحة", kind: "أداة", icon: "circle.dotted.circle") { store.tab = 3 },
            Entry(id: "وضع تركيز الوِرد", title: "وضع تركيز الوِرد", kind: "إجراء", icon: "eye.fill") {
                withAnimation { store.focusWard = true }
            },
            Entry(id: "اصنع فيديو من آية", title: "اصنع فيديو من آية", kind: "استوديو", icon: "video.fill") {
                store.studioKind = 0; store.showStudio = true
            },
            Entry(id: "بطاقة إنجاز وسلسلة", title: "بطاقة إنجاز وسلسلة", kind: "استوديو", icon: "flame.fill") {
                store.studioKind = 3; store.showStudio = true
            },
            Entry(id: "الإعدادات", title: "الإعدادات", kind: "قسم", icon: "slider.horizontal.3") { store.tab = 4 },
            Entry(id: "مساعد فجر", title: "مساعد فجر", kind: "مساعد", icon: "sparkles") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    store.showAssistant = true
                }
            }
        ] + QuranNames.names.enumerated().map { index, name in
            Entry(id: "surah-\(index + 1)", title: "سورة \(name)", kind: "سورة", icon: "book.fill") {
                store.requestedSurah = index + 1
                store.tab = 2
            }
        } + FajrData.categories.enumerated().flatMap { categoryIndex, category in
            category.items.enumerated().map { _, item in
                Entry(id: "dhikr-\(category.id)-\(item.text.prefix(24))",
                      title: String(item.text.prefix(48)), kind: category.title,
                      icon: category.icon) {
                    store.adhkarCategory = categoryIndex
                    store.adhkarCategoryChosen = true
                    store.tab = 3
                }
            }
        }
    }

    var body: some View {
        let theme = Theme(scheme: scheme)
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundColor(theme.ink3)
                    TextField("ابحث عن قسم أو سورة أو ذكر أو إجراء…", text: $query)
                        .font(store.font(16)).foregroundColor(theme.ink)
                }
                .padding(.horizontal, 18).padding(.vertical, 17)
                Divider().background(theme.border)
                let filtered = entries.filter {
                    query.isEmpty
                        || normalizedArabic($0.title).contains(normalizedArabic(query))
                        || normalizedArabic($0.kind).contains(normalizedArabic(query))
                }
                if filtered.isEmpty {
                    Text("لا نتائج — جرّب: كهف، أذكار، فيديو")
                        .font(store.font(14)).foregroundColor(theme.ink2)
                        .frame(maxWidth: .infinity).padding(20)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { index, entry in
                                Button {
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                        entry.action()
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: entry.icon)
                                            .font(.system(size: 19))
                                            .foregroundColor(scheme == .dark
                                                             ? DS.amberLight : DS.green700)
                                            .frame(width: 26)
                                        Text(entry.title).font(store.font(14.5, .medium))
                                            .foregroundColor(theme.ink)
                                        Spacer()
                                        Text(entry.kind).font(store.font(12))
                                            .foregroundColor(theme.ink3)
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 14)
                                        .fill(Color.clear))
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(8)
                    }
                }
            }
            .background(theme.surface)
            .navigationTitle("بحث سريع")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.medium, .large])
    }
}

struct AssistantSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var messages: [(Bool, String)] = []
    @State private var typing = false
    @State private var status = "جاهز"

    var body: some View {
        let theme = Theme(scheme: scheme)
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Text("يرتّب يومك حول الصلاة والوِرد.")
                        .font(store.font(13.5)).foregroundColor(theme.ink2)
                    Spacer()
                    Text(status).font(store.font(11.5, .semibold))
                        .foregroundColor(hexColor(0x8A5C10))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(DS.amberPale))
                }
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { _, message in
                            VStack(alignment: .leading, spacing: 3) {
                                if !message.0 {
                                    Text("مساعد فجر").font(store.font(11.5, .bold))
                                        .foregroundColor(DS.amber)
                                }
                                Text(message.1).font(store.font(14.5)).lineSpacing(6)
                                    .foregroundColor(message.0 ? .white : theme.ink)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(message.0 ? DS.green800 : theme.surface)
                                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(message.0 ? Color.clear : theme.border, lineWidth: 1)))
                            .frame(maxWidth: .infinity,
                                   alignment: message.0 ? .leading : .trailing)
                        }
                        if typing {
                            HStack(spacing: 5) {
                                ForEach(0..<3, id: \.self) { i in
                                    Circle().fill(theme.ink3).frame(width: 7, height: 7)
                                        .opacity(0.6)
                                        .offset(y: typing ? -3 : 0)
                                        .animation(.easeInOut(duration: 0.5)
                                            .repeatForever()
                                            .delay(Double(i) * 0.15), value: typing)
                                }
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 22).fill(theme.surface))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        quickChip("جهّز خطتي", theme) {
                            let next = store.nextPrayer()
                            reply(question: "جهّز خطتي",
                                  answer: "إنجازك اليوم \(Int(store.achievement.value * 100))٪. الصلاة القادمة \(store.t(next.0.rawValue)) الساعة \(store.timeString(next.1))، ووِردك عند سورة \(QuranNames.names[safe: store.bookmarkSurah - 1] ?? "الكهف") الآية \(store.bookmarkAyah). ابدأ بأذكار \(store.adhkarCategory == 1 ? "المساء" : "الصباح") ثم أكمل الوِرد.")
                        }
                        quickChip("أذكار الصباح الآن", theme) {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                store.adhkarCategory = 0
                                store.tab = 3
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        quickChip("وضع تركيز للوِرد", theme) {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                withAnimation { store.focusWard = true }
                            }
                        }
                        quickChip("فعّل منبه الصلاة", theme) {
                            store.alarmOn = true
                            store.remindBefore = 10
                            Notifications.requestAndReschedule(store: store)
                            reply(question: "فعّل منبه الصلاة",
                                  answer: "فعّلت منبه الصلاة مع تذكير قبل الأذان بعشر دقائق، وجدولته من مواقيت \(store.cityName).")
                        }
                    }
                }
                Text("مساعد محلي داخل التطبيق، يجيب من بيانات فجر دون اتصال أو ذكاء خارجي.")
                    .font(store.font(11)).foregroundColor(theme.ink3)
            }
            .padding(20)
            .background(theme.bg)
            .navigationTitle("مساعد فجر")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") { dismiss() }
                }
            }
            .onAppear {
                if messages.isEmpty {
                    let next = store.nextPrayer()
                    messages = [(false, "إنجازك اليوم \(Int(store.achievement.value * 100))٪، والصلاة القادمة \(store.t(next.0.rawValue)) الساعة \(store.timeString(next.1)). أجهّز لك خطة من بياناتك الفعلية؟")]
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.medium, .large])
    }
    private func quickChip(_ title: String, _ theme: Theme,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(store.font(13.5, .semibold)).foregroundColor(theme.ink)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Capsule().fill(theme.surface)
                    .overlay(Capsule().stroke(theme.border, lineWidth: 1)))
        }
        .buttonStyle(PressStyle())
    }
    private func reply(question: String, answer: String) {
        messages.append((true, question))
        status = "يكتب…"
        typing = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            typing = false
            status = "جاهز"
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                messages.append((false, answer))
            }
        }
    }
}

// MARK: - Focus screens

struct WardFocusView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ZStack {
            LinearGradient(colors: [hexColor(0x03130D), DS.green900, DS.green700],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 22) {
                HStack {
                    Text("وضع تركيز الوِرد")
                        .font(store.font(12, .bold)).foregroundColor(DS.amberPale)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.14)))
                    Spacer()
                    Button { withAnimation { store.focusWard = false } } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.white.opacity(0.14))
                                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1)))
                    }
                    .buttonStyle(PressStyle())
                }
                Spacer()
                VStack(spacing: 16) {
                    Text("﴿إِنَّ هَٰذَا الْقُرْآنَ يَهْدِي لِلَّتِي هِيَ أَقْوَمُ وَيُبَشِّرُ الْمُؤْمِنِينَ﴾")
                        .font(store.ayahFont(32)).lineSpacing(14)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    Text("سورة الإسراء · الآية ٩")
                        .font(store.font(16)).foregroundColor(hexColor(0xCFE3D6))
                }
                Spacer()
                DSProgress(value: store.wardToday(), color: DS.amberLight,
                           track: Color.white.opacity(0.22))
                Text("أنجزت \(Int(store.wardToday() * 100))٪ من وِرد اليوم · سورة \(QuranNames.names[safe: store.bookmarkSurah - 1] ?? "الكهف")")
                    .font(store.font(14)).foregroundColor(hexColor(0xCFE3D6))
                FajrButton(title: "أتممت الوِرد", icon: "checkmark", kind: .amber) {
                    let old = store.wardToday()
                    store.setWardToday(1)
                    store.markStreakDay()
                    store.syncWidgets()
                    withAnimation { store.focusWard = false }
                    store.showToast("أتممت وِرد اليوم ✓") { store.setWardToday(old) }
                }
            }
            .padding(.horizontal, 26).padding(.vertical, 24)
        }
    }
}

struct AdhkarFocusView: View {
    @EnvironmentObject var store: Store
    let categoryIndex: Int
    @State private var pulse = false

    private var category: DhikrCategory { FajrData.categories[min(max(categoryIndex, 0), FajrData.categories.count - 1)] }
    private func count(_ index: Int) -> Int {
        store.adhkarCount(category: category.id, index: index)
    }
    private var currentIndex: Int? {
        category.items.enumerated().first { count($0.offset) < $0.element.count }?.offset
    }
    private var progress: Double {
        let total = category.items.reduce(0) { $0 + $1.count }
        let done = category.items.enumerated().reduce(0) {
            $0 + min(count($1.offset), $1.element.count)
        }
        return total == 0 ? 0 : Double(done) / Double(total)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [hexColor(0x03130D), DS.green900, DS.green700],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    Text("تركيز · \(category.title)")
                        .font(store.font(12, .bold)).foregroundColor(DS.amberPale)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.14)))
                    Spacer()
                    Button { withAnimation { store.focusAdhkarCategory = nil } } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.white.opacity(0.14))
                                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1)))
                    }
                    .buttonStyle(PressStyle())
                }
                Spacer()
                if let index = currentIndex {
                    let item = category.items[index]
                    VStack(spacing: 14) {
                        Text(item.text)
                            .font(store.ayahFont(30)).lineSpacing(14)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        Text(item.fadl)
                            .font(store.font(13.5)).foregroundColor(hexColor(0xCFE3D6))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                        Button {
                            let next = count(index) + 1
                            store.setAdhkarCount(next, category: category.id, index: index)
                            store.haptic(next >= item.count ? .medium : .light)
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                                pulse = true
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    pulse = false
                                }
                            }
                            if currentIndex == nil {
                                store.markStreakDay()
                                store.showToast("اكتملت \(category.title) ✓")
                            }
                        } label: {
                            ZStack {
                                Circle().stroke(Color.white.opacity(0.2), lineWidth: 9)
                                    .frame(width: 176, height: 176)
                                Circle().trim(from: 0, to: Double(count(index))
                                              / Double(max(item.count, 1)))
                                    .stroke(DS.amberLight,
                                            style: StrokeStyle(lineWidth: 9, lineCap: .round))
                                    .frame(width: 176, height: 176)
                                    .rotationEffect(.degrees(-90))
                                    .animation(.spring(response: 0.45, dampingFraction: 0.85),
                                               value: count(index))
                                Circle().fill(Color.white.opacity(0.10))
                                    .overlay(Circle().stroke(Color.white.opacity(0.35),
                                                             lineWidth: 1))
                                    .frame(width: 144, height: 144)
                                VStack(spacing: 4) {
                                    Text("\(item.count - count(index))")
                                        .font(store.font(46, .bold)).foregroundColor(.white)
                                        .contentTransition(store.mNumbers && store.motionActive
                                                           ? .numericText() : .identity)
                                    Text("باقي من \(item.count) · اضغط للعدّ")
                                        .font(store.font(12.5)).foregroundColor(hexColor(0xCFE3D6))
                                }
                            }
                            .scaleEffect(pulse && store.motionActive ? 1.05 : 1)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    VStack(spacing: 14) {
                        Text("اكتملت \(category.title) بحمد الله")
                            .font(store.ayahFont(30)).foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        Text("تقبل الله منك — سلسلتك \(store.streakCount) أيام دون انقطاع.")
                            .font(store.font(14)).foregroundColor(hexColor(0xCFE3D6))
                        Button { withAnimation { store.focusAdhkarCategory = nil } } label: {
                            ZStack {
                                Circle().stroke(DS.amberLight, lineWidth: 9)
                                    .frame(width: 176, height: 176)
                                Circle().fill(Color.white.opacity(0.10))
                                    .frame(width: 144, height: 144)
                                VStack(spacing: 4) {
                                    Text("✓").font(store.font(46, .bold)).foregroundColor(.white)
                                    Text("أتممت الوِرد")
                                        .font(store.font(12.5)).foregroundColor(hexColor(0xCFE3D6))
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer()
                DSProgress(value: progress, color: DS.amberLight,
                           track: Color.white.opacity(0.22))
                Text(currentIndex.map {
                    "الذكر \($0 + 1) من \(category.items.count) · أنجزت \(Int(progress * 100))٪ من \(category.title)"
                } ?? "أنجزت ١٠٠٪ من الوِرد")
                    .font(store.font(14)).foregroundColor(hexColor(0xCFE3D6))
            }
            .padding(.horizontal, 26).padding(.vertical, 24)
        }
    }
}
