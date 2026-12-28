import SwiftUI

struct AdhkarView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @State private var duaPage = 0
    @State private var pulse = false
    @State private var scrollTarget: Int? = nil

    private var category: DhikrCategory { FajrData.categories[min(max(store.adhkarCategory, 0), FajrData.categories.count - 1)] }
    private func count(category cat: DhikrCategory, index: Int) -> Int {
        store.adhkarCount(category: cat.id, index: index)
    }
    private func doneItems(_ cat: DhikrCategory) -> Int {
        cat.items.enumerated().filter { count(category: cat, index: $0.offset) >= $0.element.count }.count
    }
    private func progress(_ cat: DhikrCategory) -> Double {
        let total = cat.items.reduce(0) { $0 + $1.count }
        let done = cat.items.enumerated().reduce(0) {
            $0 + min(count(category: cat, index: $1.offset), $1.element.count)
        }
        return total == 0 ? 0 : Double(done) / Double(total)
    }
    private var currentIndex: Int? {
        category.items.enumerated().first {
            count(category: category, index: $0.offset) < $0.element.count
        }?.offset
    }

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScrollViewReader { proxy in
            ScreenScroll {
                categoryGrid(theme).cardMotion(0)
                wirdPanel.cardMotion(1)
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("أذكار الوِرد"), badge: store.tr("الآن يعني الذكر الحالي"))
                    ForEach(Array(category.items.enumerated()), id: \.offset) { index, item in
                        dhikrCard(item: item, index: index, theme: theme)
                            .id(index)
                            .cardMotion(min(index + 2, 10))
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("أدعية مختارة"))
                    duasCarousel
                }.cardMotion(8)
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("السبحة"), badge: store.tr("تدخل في إنجاز اليوم"))
                    tasbeehCard(theme)
                }.cardMotion(9)
            }
            .onChange(of: scrollTarget) { target in
                if let target {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                        proxy.scrollTo(target, anchor: .center)
                    }
                    scrollTarget = nil
                }
            }
        }
        .onAppear {
            guard !store.adhkarCategoryChosen else { return }
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = store.city.timeZone
            let hour = cal.component(.hour, from: Date())
            if hour >= 22 || hour < 4 { store.adhkarCategory = 3 }
            else if hour >= 15 { store.adhkarCategory = 1 }
            else if hour >= 12 { store.adhkarCategory = 2 }
            else { store.adhkarCategory = 0 }
        }
    }

    private func categoryGrid(_ theme: Theme) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(Array(FajrData.categories.enumerated()), id: \.element.id) { index, cat in
                let done = doneItems(cat)
                let complete = done == cat.items.count
                Button {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        store.adhkarCategory = index
                        store.adhkarCategoryChosen = true
                    }
                    store.haptic()
                } label: {
                    VStack(alignment: .leading, spacing: 9) {
                        IconTile(icon: cat.icon, color: cat.color, size: 46)
                        Text(store.tr(cat.title)).font(store.font(16, .bold)).foregroundColor(theme.ink)
                        Text(store.tr("\(cat.items.count) أذكار · \(cat.items.reduce(0) { $0 + $1.count }) تكرارًا"))
                            .font(store.font(12)).foregroundColor(theme.ink2)
                        DSProgress(value: progress(cat), color: cat.color, track: theme.surface2)
                        Text(complete ? store.tr("اكتملت بحمد الله")
                             : store.tr("\(Int(progress(cat) * 100))٪ · باقي \(cat.items.count - done) أذكار"))
                            .font(store.font(12, .semibold))
                            .foregroundColor(complete ? DS.green600 : theme.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(theme.surface)
                        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(store.adhkarCategory == index ? cat.color : theme.border,
                                    lineWidth: store.adhkarCategory == index ? 2.5 : 1))
                        .shadow(color: store.adhkarCategory == index
                                ? cat.color.opacity(0.25) : Color.black.opacity(0.04),
                                radius: 12, y: 5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    private var wirdPanel: some View {
        let complete = doneItems(category) == category.items.count
        let remainingItems = category.items.count - doneItems(category)
        let remainingRepeats = category.items.enumerated().reduce(0) {
            $0 + max($1.element.count - count(category: category, index: $1.offset), 0)
        }
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [DS.green950, DS.green700],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().stroke(DS.amber.opacity(0.3), lineWidth: 1.5)
                .frame(width: 190, height: 190).offset(x: -70, y: -90)
            VStack(spacing: 16) {
                HStack(spacing: 18) {
                    DSRing(value: progress(category))
                    VStack(alignment: .leading, spacing: 7) {
                        Text(store.tr("وِردك الآن"))
                            .font(store.font(12, .bold)).foregroundColor(DS.amberPale)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.16)))
                        Text(store.tr(category.title)).font(store.ayahFont(25)).foregroundColor(.white)
                        Text(store.tr("اضغط بطاقة الذكر أو عدّاده الدائري للعدّ"))
                            .font(store.font(13)).foregroundColor(.white.opacity(0.85))
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                }
                DSProgress(value: progress(category), color: DS.amberLight,
                           track: Color.white.opacity(0.22))
                Text(complete ? store.tr("اكتمل الوِرد بحمد الله · سلسلتك \(store.streakCount) أيام")
                     : store.tr("باقي \(remainingItems) أذكار · \(remainingRepeats) تكرارًا · سلسلتك \(store.streakCount) أيام"))
                    .font(store.font(13, .semibold)).foregroundColor(.white.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 10) {
                    FajrButton(title: complete ? store.tr("ابدأ الوِرد من جديد") : store.tr("أكمل من حيث وقفت"),
                               kind: .amber) {
                        if complete {
                            let old = category.items.indices.map {
                                count(category: category, index: $0)
                            }
                            for i in category.items.indices {
                                store.setAdhkarCount(0, category: category.id, index: i)
                            }
                            store.showToast(store.tr("بدأت \(category.title) من جديد")) {
                                for (i, value) in old.enumerated() {
                                    store.setAdhkarCount(value, category: category.id, index: i)
                                }
                            }
                        } else if let currentIndex {
                            scrollTarget = currentIndex
                        }
                    }
                    FajrButton(title: store.tr("وضع التركيز"), kind: .glass) {
                        withAnimation { store.focusAdhkarCategory = store.adhkarCategory }
                    }
                }
            }
            .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: DS.green950.opacity(0.3), radius: 16, y: 9)
    }

    private func dhikrCard(item: Dhikr, index: Int, theme: Theme) -> some View {
        let current = count(category: category, index: index)
        let done = current >= item.count
        let isCurrent = currentIndex == index
        return Button {
            guard !done else { return }
            let next = current + 1
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                store.setAdhkarCount(next, category: category.id, index: index)
            }
            store.haptic(next >= item.count ? .medium : .light)
            store.recordAdhkarProgress(done: doneItems(category), total: category.items.count)
            if next >= item.count {
                if doneItems(category) == category.items.count {
                    store.markStreakDay()
                    store.showToast(store.tr("أتممت \(category.title) ✓")) {
                        store.setAdhkarCount(current, category: category.id, index: index)
                    }
                } else {
                    store.showToast(store.tr("أتممت هذا الذِّكر ✓"))
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    DiamondNumber(number: index + 1, filled: done)
                    Text(store.tr("يُقال \(item.count) " + (item.count == 1 ? "مرة" : "مرات")))
                        .font(store.font(12, .bold)).foregroundColor(hexColor(0x8A5A10))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(DS.amberPale))
                    Spacer()
                    Text(done ? store.tr("أتممته") : (isCurrent ? store.tr("الآن") : store.tr("باقي")))
                        .font(store.font(12, .bold))
                        .foregroundColor(done || isCurrent ? .white : theme.ink2)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(done ? DS.green600
                                                   : (isCurrent ? DS.amber : theme.surface2)))
                }
                Text(item.text)
                    .font(store.ayahFont(21))
                    .lineSpacing(CGFloat(store.lineSpacing) + 7)
                    .multilineTextAlignment(.leading)
                    .foregroundColor(theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(theme.surface2, lineWidth: 6).frame(width: 70, height: 70)
                        Circle().trim(from: 0, to: item.count == 0 ? 1
                                      : Double(current) / Double(item.count))
                            .stroke(done ? DS.green600 : DS.amber,
                                    style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 70, height: 70)
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                                       value: current)
                        VStack(spacing: 0) {
                            if done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(DS.green600)
                            } else {
                                Text("\(item.count - current)")
                                    .font(store.font(19, .bold)).foregroundColor(theme.ink)
                                    .contentTransition(store.mNumbers && store.motionActive
                                                       ? .numericText() : .identity)
                                Text(store.tr("باقي من \(item.count)"))
                                    .font(store.font(10)).foregroundColor(theme.ink2)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 7) {
                            Image(systemName: "sparkles").foregroundColor(DS.amber)
                            Text(item.fadl).font(store.font(13)).foregroundColor(theme.ink2)
                                .multilineTextAlignment(.leading)
                        }
                        DSProgress(value: item.count == 0 ? 1
                                   : Double(current) / Double(item.count),
                                   color: done ? DS.green600 : DS.amber,
                                   track: theme.surface2, height: 6)
                    }
                }
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(theme.surface)
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(isCurrent && !done ? DS.amber : theme.border,
                            lineWidth: isCurrent && !done ? 2 : 1))
                .shadow(color: isCurrent && !done
                        ? DS.amber.opacity(0.28) : Color.black.opacity(0.04),
                        radius: 12, y: 5))
            .opacity(done ? 0.82 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private var duasCarousel: some View {
        let duas = FajrData.duas
        return VStack(spacing: 10) {
            TabView(selection: $duaPage) {
                ForEach(Array(duas.enumerated()), id: \.offset) { index, dua in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.tr(dua.0)).font(store.font(15, .bold))
                            .foregroundColor(DS.amberLight)
                        Text(dua.1).font(store.ayahFont(22)).lineSpacing(CGFloat(store.lineSpacing) + 4)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        FajrButton(title: store.tr("اصنع فيديو"), icon: "video.fill", kind: .glass) {
                            store.selectedAyahText = dua.1
                            store.selectedAyahSource = dua.0
                            store.studioKind = 1
                            store.showStudio = true
                        }
                        .frame(width: 170)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [DS.green900, DS.green700],
                                             startPoint: .top, endPoint: .bottom)))
                    .padding(.horizontal, 2)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 224)
            HStack(spacing: 6) {
                ForEach(0..<duas.count, id: \.self) { i in
                    Capsule().fill(i == duaPage ? DS.amber : Color.secondary.opacity(0.3))
                        .frame(width: i == duaPage ? 22 : 7, height: 7)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: duaPage)
                }
            }
        }
    }

    private func tasbeehCard(_ theme: Theme) -> some View {
        VStack(spacing: 18) {
            ChipRow(options: Array(FajrData.tasbeehPhrases.enumerated())
                        .map { (String($0.offset), $0.element) },
                    selection: Binding(
                        get: { String(store.tasbeehPhrase) },
                        set: { store.tasbeehPhrase = Int($0) ?? 0; store.tasbeehCurrent = 0 }))
            Button {
                store.tasbeehCurrent += 1
                store.addTasbeeh()
                store.syncWidgets()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { pulse = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { pulse = false }
                }
                if store.tasbeehCurrent >= store.tasbeehTarget {
                    store.tasbeehRounds += 1
                    store.haptic(.heavy)
                    store.showToast(store.tr("أتممت \(store.tasbeehTarget) من «\(FajrData.tasbeehPhrases[min(max(store.tasbeehPhrase, 0), FajrData.tasbeehPhrases.count - 1)])» ✓"))
                    store.tasbeehCurrent = 0
                } else {
                    store.haptic()
                }
            } label: {
                ZStack {
                    Circle().stroke(theme.surface2, lineWidth: 12).frame(width: 216, height: 216)
                    Circle().trim(from: 0, to: Double(store.tasbeehCurrent)
                                  / Double(max(store.tasbeehTarget, 1)))
                        .stroke(DS.amber, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .frame(width: 216, height: 216)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.4, dampingFraction: 0.85),
                                   value: store.tasbeehCurrent)
                    Circle()
                        .fill(LinearGradient(colors: [DS.green800, DS.green950],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 188, height: 188)
                    VStack(spacing: 5) {
                        Text(FajrData.tasbeehPhrases[min(max(store.tasbeehPhrase, 0), FajrData.tasbeehPhrases.count - 1)])
                            .font(store.ayahFont(21)).foregroundColor(DS.amberLight)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18)
                        Text("\(store.tasbeehCurrent)").font(store.font(52, .bold))
                            .foregroundColor(.white)
                            .contentTransition(store.mNumbers && store.motionActive
                                               ? .numericText() : .identity)
                        Text(store.tr("من \(store.tasbeehTarget) · اضغط للعدّ"))
                            .font(store.font(13)).foregroundColor(.white.opacity(0.85))
                    }
                }
                .scaleEffect(pulse && store.motionActive ? 1.04 : 1)
            }
            .buttonStyle(.plain)
            HStack(spacing: 10) {
                Segmented2(options: [("33", store.tr("٣٣")), ("99", store.tr("٩٩")), ("100", store.tr("١٠٠"))],
                           selection: Binding(
                            get: { String(store.tasbeehTarget) },
                            set: { store.tasbeehTarget = Int($0) ?? 33; store.tasbeehCurrent = 0 }))
                Button {
                    let old = store.tasbeehCurrent
                    store.tasbeehCurrent = 0
                    store.showToast(store.tr("صُفّرت السبحة")) { store.tasbeehCurrent = old }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(theme.ink)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(theme.surface2))
                }
                .buttonStyle(PressStyle())
                Button {
                    store.studioKind = 3
                    store.showStudio = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(DS.amber))
                }
                .buttonStyle(PressStyle())
            }
            HStack(spacing: 10) {
                stat(store.tr("مجموع تسبيح اليوم"), "\(store.tasbeehTodayCount())", theme)
                stat(store.tr("جولات مكتملة"), "\(store.tasbeehRounds)", theme)
                stat(store.tr("سلسلة الأذكار"), store.tr("\(store.streakCount) أيام"), theme)
            }
        }
        .padding(20)
        .dsCard(theme, radius: 28)
    }
    private func stat(_ title: String, _ value: String, _ theme: Theme) -> some View {
        VStack(spacing: 4) {
            Text(value).font(store.font(19, .bold)).foregroundColor(theme.ink)
            Text(title).font(store.font(11)).foregroundColor(theme.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(theme.surface2))
    }
}
