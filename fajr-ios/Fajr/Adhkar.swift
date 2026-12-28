import SwiftUI

struct AdhkarView: View {
    @EnvironmentObject var store: Store
    @State private var selected = 0
    @State private var counts: [String: Int] = [:]
    @State private var tasbeehCount = 0
    @State private var showTasbeeh = false

    private var category: DhikrCategory { FajrData.categories[selected] }
    private func count(for item: Dhikr) -> Int {
        counts["\(category.id)-\(item.text.prefix(24))"] ?? 0
    }
    private func setCount(_ value: Int, for item: Dhikr) {
        counts["\(category.id)-\(item.text.prefix(24))"] = value
        let done = category.items.filter { count(for: $0) >= $0.count }.count
        store.recordAdhkarProgress(done: done, total: category.items.count)
    }
    private var doneItems: Int { category.items.filter { count(for: $0) >= $0.count }.count }
    private var totalRepeats: Int { category.items.reduce(0) { $0 + $1.count } }
    private var doneRepeats: Int {
        category.items.reduce(0) { $0 + min(count(for: $1), $1.count) }
    }
    private var progress: Double {
        totalRepeats == 0 ? 0 : Double(doneRepeats) / Double(totalRepeats)
    }
    private var currentIndex: Int? {
        category.items.firstIndex { count(for: $0) < $0.count }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    categoryTiles.cardMotion(0)
                    hero.cardMotion(1)
                    if doneItems == category.items.count {
                        completionCard.cardMotion(2)
                    }
                    ForEach(Array(category.items.enumerated()), id: \.element.id) { index, item in
                        dhikrCard(item: item, index: index).cardMotion(min(index + 2, 10))
                    }
                    duasCarousel.cardMotion(8)
                    focusEntry.cardMotion(9)
                    tasbeehEntry.cardMotion(9)
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 104)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(store.t("adhkar"))
            .sheet(isPresented: $showTasbeeh) {
                TasbeehSheet(count: $tasbeehCount)
            }
            .onAppear {
                let hour = Calendar.current.component(.hour, from: Date())
                if selected == 0 && hour >= 15 && hour < 22 { selected = 1 }
                if hour >= 22 || hour < 4 { selected = 3 }
            }
        }
    }

    private var categoryTiles: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(Array(FajrData.categories.enumerated()), id: \.element.id) { index, cat in
                let done = cat.items.filter {
                    (counts["\(cat.id)-\($0.text.prefix(24))"] ?? 0) >= $0.count
                }.count
                Button {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { selected = index }
                    store.haptic()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: cat.icon)
                            .font(.system(size: 24)).foregroundColor(.white)
                            .frame(width: 48, height: 48)
                            .background(RoundedRectangle(cornerRadius: 15).fill(cat.color))
                        Text(cat.title).font(store.font(16, .bold)).foregroundColor(.primary)
                        Text("\(done) من \(cat.items.count)")
                            .font(store.font(13)).foregroundColor(.secondary)
                        ProgressView(value: Double(done), total: Double(cat.items.count))
                            .tint(cat.color)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                        .overlay(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                            .stroke(selected == index ? cat.color : Color.clear, lineWidth: 2.5)))
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.3), lineWidth: 9)
                    .frame(width: 96, height: 96)
                Circle().trim(from: 0, to: progress)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .frame(width: 96, height: 96)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.85), value: progress)
                Text("\(Int(progress * 100))٪")
                    .font(store.font(22, .bold)).foregroundColor(.white)
                    .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(category.title).font(store.font(22, .bold)).foregroundColor(.white)
                Text("أنجزت \(doneItems) من \(category.items.count) أذكار")
                    .font(store.font(14)).foregroundColor(.white.opacity(0.92))
                Text("المتبقي \(totalRepeats - doneRepeats) تكرار")
                    .font(store.font(14)).foregroundColor(.white.opacity(0.92))
                Button("إعادة البدء") {
                    for item in category.items { setCount(0, for: item) }
                    store.haptic()
                }
                .font(store.font(14, .bold)).foregroundColor(category.color)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(Color.white))
                .buttonStyle(PressStyle())
            }
            Spacer()
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius) + 4)
            .fill(LinearGradient(colors: [category.color, category.color.opacity(0.72)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
    }

    private func dhikrCard(item: Dhikr, index: Int) -> some View {
        let current = count(for: item)
        let done = current >= item.count
        let isCurrent = currentIndex == index
        return Button {
            guard !done else { return }
            let next = current + 1
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                setCount(next, for: item)
            }
            store.haptic(next >= item.count ? .medium : .light)
            if next >= item.count {
                store.showToast("أتممت هذا الذِّكر ✓")
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Text("\(index + 1)")
                        .font(store.font(13, .bold)).foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(done ? hexColor(0x0E8A6D) : category.color))
                    Text("×\(item.count)")
                        .font(store.font(13, .bold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(category.color.opacity(0.14)))
                        .foregroundColor(category.color)
                    if done {
                        Label("أتممته", systemImage: "checkmark.circle.fill")
                            .font(store.font(13, .bold)).foregroundColor(hexColor(0x0E8A6D))
                    } else if isCurrent {
                        Text("الآن").font(store.font(13, .bold)).foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Capsule().fill(store.palette.accent))
                    }
                    Spacer()
                    ZStack {
                        Circle().stroke(Color.secondary.opacity(0.25), lineWidth: 5)
                            .frame(width: 54, height: 54)
                        Circle().trim(from: 0, to: item.count == 0 ? 1
                                      : Double(current) / Double(item.count))
                            .stroke(done ? hexColor(0x0E8A6D) : category.color,
                                    style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .frame(width: 54, height: 54)
                            .rotationEffect(.degrees(-90))
                        Text(done ? "✓" : "\(item.count - current)")
                            .font(store.font(15, .bold)).foregroundColor(.primary)
                            .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
                    }
                }
                Text(item.text)
                    .font(store.ayahFont(21))
                    .lineSpacing(CGFloat(store.lineSpacing) + 6)
                    .multilineTextAlignment(.leading)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if item.count <= 10 {
                    HStack(spacing: 6) {
                        ForEach(0..<item.count, id: \.self) { dot in
                            Circle()
                                .fill(dot < current ? category.color : Color.secondary.opacity(0.25))
                                .frame(width: 9, height: 9)
                        }
                    }
                } else {
                    ProgressView(value: Double(current), total: Double(item.count))
                        .tint(category.color)
                }
                HStack(spacing: 8) {
                    Image(systemName: "sparkles").foregroundColor(category.color)
                    Text(item.fadl).font(store.font(13)).foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(category.color.opacity(0.09)))
                Text(done ? "تقبل الله" : "اضغط البطاقة للعدّ")
                    .font(store.font(12, .semibold)).foregroundColor(.secondary)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                .fill(done ? hexColor(0x0E8A6D).opacity(0.10)
                      : Color(uiColor: .secondarySystemGroupedBackground))
                .overlay(RoundedRectangle(cornerRadius: CGFloat(store.cardRadius))
                    .stroke(isCurrent && !done ? store.palette.accent.opacity(0.7) : Color.clear,
                            lineWidth: 2)))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private var completionCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "party.popper.fill")
                .font(.system(size: 40)).foregroundColor(store.palette.accent)
            Text("أتممت \(category.title) 🎉")
                .font(store.font(20, .bold))
            Text("تقبل الله منك، وجعلها نورًا في يومك")
                .font(store.font(14)).foregroundColor(.secondary)
            Button("الوِرد التالي") {
                withAnimation { selected = (selected + 1) % FajrData.categories.count }
            }
            .font(store.font(15, .bold)).foregroundColor(.white)
            .padding(.horizontal, 22).padding(.vertical, 11)
            .background(Capsule().fill(store.palette.primary))
            .buttonStyle(PressStyle())
        }
        .frame(maxWidth: .infinity).padding(20).fajrCard(store)
    }

    private var duasCarousel: some View {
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
                        .frame(width: 250, alignment: .leading).padding(16).fajrCard(store)
                    }
                }.padding(.vertical, 2)
            }
        }
    }
    private var focusEntry: some View {
        Button {
            withAnimation { store.focusMode.toggle() }
            store.haptic()
            store.showToast(store.focusMode ? "وضع التركيز: البار مخفي" : "خرجت من وضع التركيز")
        } label: {
            HStack(spacing: 14) {
                Image(systemName: store.focusMode ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 26)).foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(RoundedRectangle(cornerRadius: 18).fill(hexColor(0x0E8A6D)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("وضع التركيز").font(store.font(17, .bold)).foregroundColor(.primary)
                    Text(store.focusMode ? "اضغط لإظهار البار" : "يخفي البار أثناء الوِرد")
                        .font(store.font(13)).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundColor(.secondary)
            }
            .padding(16).contentShape(Rectangle())
        }
        .buttonStyle(PressStyle()).fajrCard(store)
    }
    private var tasbeehEntry: some View {
        Button { showTasbeeh = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "circle.dotted.circle")
                    .font(.system(size: 28)).foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(RoundedRectangle(cornerRadius: 18).fill(hexColor(0x6D4AC8)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("السبحة").font(store.font(17, .bold)).foregroundColor(.primary)
                    Text("مجموع تسبيحك \(store.tasbeehTotal)")
                        .font(store.font(13)).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundColor(.secondary)
            }
            .padding(16).contentShape(Rectangle())
        }
        .buttonStyle(PressStyle()).fajrCard(store)
    }
}

struct TasbeehSheet: View {
    @EnvironmentObject var store: Store
    @Binding var count: Int
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Picker("الذِّكر", selection: $store.tasbeehPhrase) {
                    ForEach(Array(FajrData.tasbeehPhrases.enumerated()), id: \.offset) { index, phrase in
                        Text(phrase).tag(index)
                    }
                }
                .pickerStyle(.menu)
                .font(store.font(18, .bold))
                Button {
                    count += 1
                    store.tasbeehTotal += 1
                    store.syncWidgets()
                    if count >= store.tasbeehTarget {
                        store.haptic(.heavy)
                        store.showToast("أتممت \(store.tasbeehTarget) من «\(FajrData.tasbeehPhrases[store.tasbeehPhrase])»")
                        count = 0
                    } else {
                        store.haptic()
                    }
                } label: {
                    ZStack {
                        Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 14)
                            .frame(width: 240, height: 240)
                        Circle().trim(from: 0, to: Double(count) / Double(max(store.tasbeehTarget, 1)))
                            .stroke(store.palette.accent,
                                    style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .frame(width: 240, height: 240)
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: count)
                        VStack(spacing: 6) {
                            Text("\(count)").font(store.font(64, .bold)).foregroundColor(.primary)
                                .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
                            Text("من \(store.tasbeehTarget)").font(store.font(15)).foregroundColor(.secondary)
                            Text("اضغط للتسبيح").font(store.font(13)).foregroundColor(.secondary)
                        }
                    }
                }
                .buttonStyle(PressStyle())
                HStack(spacing: 10) {
                    ForEach([33, 99, 100, 500, 1000], id: \.self) { target in
                        Button("\(target)") { store.tasbeehTarget = target; count = 0 }
                            .font(store.font(14, .bold))
                            .foregroundColor(store.tasbeehTarget == target ? .white : .primary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(store.tasbeehTarget == target
                                                       ? store.palette.primary
                                                       : Color(uiColor: .secondarySystemGroupedBackground)))
                            .buttonStyle(PressStyle())
                    }
                }
                Button("تصفير العدّاد") { count = 0 }
                    .font(store.font(15, .semibold)).foregroundColor(.red)
                Spacer()
            }
            .padding(20)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("السبحة")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
