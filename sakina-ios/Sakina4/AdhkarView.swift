import SwiftUI
import UIKit

struct DhikrItem: Identifiable {
    let id: String
    let text: String
    let target: Int
}

enum AdhkarData {
static let morning: [DhikrItem] = [
    DhikrItem(id: "mk", text: "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌۭ وَلَا نَوْمٌۭ ۚ لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍۢ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ", target: 1),
    DhikrItem(id: "mm", text: "قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ", target: 3),
    DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
    DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", target: 1),
    DhikrItem(id: "m3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
    DhikrItem(id: "m4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
    DhikrItem(id: "m5", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", target: 3),
    DhikrItem(id: "m6", text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", target: 100),
]
static let evening: [DhikrItem] = [
    DhikrItem(id: "ek", text: "ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌۭ وَلَا نَوْمٌۭ ۚ لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ ۗ مَن ذَا ٱلَّذِى يَشْفَعُ عِندَهُۥٓ إِلَّا بِإِذْنِهِۦ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَىْءٍۢ مِّنْ عِلْمِهِۦٓ إِلَّا بِمَا شَآءَ ۚ وَسِعَ كُرْسِيُّهُ ٱلسَّمَٰوَٰتِ وَٱلْأَرْضَ ۖ وَلَا يَـُٔودُهُۥ حِفْظُهُمَا ۚ وَهُوَ ٱلْعَلِىُّ ٱلْعَظِيمُ", target: 1),
    DhikrItem(id: "em", text: "قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ ۝ مَلِكِ ٱلنَّاسِ ۝ إِلَٰهِ ٱلنَّاسِ ۝ مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ ۝ ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ ۝ مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ", target: 3),
    DhikrItem(id: "e1", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", target: 1),
    DhikrItem(id: "e2", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", target: 1),
    DhikrItem(id: "e3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
    DhikrItem(id: "e4", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
    DhikrItem(id: "e5", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", target: 3),
    DhikrItem(id: "e6", text: "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ", target: 10),
]
static let afterPrayer: [DhikrItem] = [
    DhikrItem(id: "p1", text: "أَسْتَغْفِرُ اللَّهَ", target: 3),
    DhikrItem(id: "p2", text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", target: 1),
    DhikrItem(id: "p3", text: "سُبْحَانَ اللَّهِ", target: 33),
    DhikrItem(id: "p4", text: "الْحَمْدُ لِلَّهِ", target: 33),
    DhikrItem(id: "p5", text: "اللَّهُ أَكْبَرُ", target: 33),
    DhikrItem(id: "p6", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 1),
]
static let sleep: [DhikrItem] = [
    DhikrItem(id: "s1", text: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا", target: 1),
    DhikrItem(id: "s2", text: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ", target: 3),
    DhikrItem(id: "s3", text: "سُبْحَانَ اللَّهِ", target: 33),
    DhikrItem(id: "s4", text: "الْحَمْدُ لِلَّهِ", target: 33),
    DhikrItem(id: "s5", text: "اللَّهُ أَكْبَرُ", target: 34),
    DhikrItem(id: "s6", text: "اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ", target: 1),
]
static let waking: [DhikrItem] = [
    DhikrItem(id: "w1", text: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ", target: 1),
    DhikrItem(id: "w2", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 10),
    DhikrItem(id: "w3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
]
static let home: [DhikrItem] = [
    DhikrItem(id: "h1", text: "بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى رَبِّنَا تَوَكَّلْنَا", target: 1),
    DhikrItem(id: "h2", text: "بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", target: 1),
    DhikrItem(id: "h3", text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ أَنْ أَضِلَّ أَوْ أُضَلَّ", target: 1),
]
static let mosque: [DhikrItem] = [
    DhikrItem(id: "q1", text: "اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ", target: 1),
    DhikrItem(id: "q2", text: "أَعُوذُ بِاللَّهِ الْعَظِيمِ، وَبِوَجْهِهِ الْكَرِيمِ، وَسُلْطَانِهِ الْقَدِيمِ، مِنَ الشَّيْطَانِ الرَّجِيمِ", target: 1),
    DhikrItem(id: "q3", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ", target: 1),
]
static let duas: [DhikrItem] = [
    DhikrItem(id: "d1", text: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", target: 1),
    DhikrItem(id: "d2", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ", target: 1),
    DhikrItem(id: "d3", text: "يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ", target: 3),
]
static let travel: [DhikrItem] = [
    DhikrItem(id: "t1", text: "اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ", target: 1),
    DhikrItem(id: "t2", text: "اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى", target: 1),
]
    static func items(for category: String) -> [DhikrItem] {
        switch category {
        case "evening": return evening
        case "prayer": return afterPrayer
        case "sleep": return sleep
        case "waking": return waking
        case "home": return home
        case "mosque": return mosque
        case "duas": return duas
        case "travel": return travel
        default: return morning
        }
    }
}

struct AdhkarView: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("dhikrCounts") private var countsRaw = ""
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("salawatOn") private var salawatOn = false
    @AppStorage("salawatCount") private var salawatCount = 0
    @State private var category = "morning"
    @State private var showQibla = false
    @State private var showCalendar = false
    @State private var showKhatma = false
    @State private var showMosques = false
    @EnvironmentObject var toasts: ToastCenter

    var dailyProgressCard: some View {
        let progress = HomeData.adhkarProgress()
        let percent = progress.total > 0 ? progress.done * 100 / progress.total : 0
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionTitle(title: L10n.t("todayProgress"))
                Text("\(percent)٪").font(.headline.monospacedDigit()).foregroundStyle(Theme.emerald)
            }
            ProgressView(value: Double(percent), total: 100).tint(Theme.gold)
            Text("\(progress.done) / \(progress.total)").font(.caption).foregroundStyle(.secondary)
        }
        .padding(14).background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    /// أدوات يومك من الموقع: قبلة / تقويم / مساجد / ختمة.
    var dayTools: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
            toolItem("location.north.fill", L10n.t("qiblaWord"), [Theme.emerald, .teal]) { showQibla = true }
            toolItem("calendar", L10n.t("calendar"), [Theme.gold, .orange]) { showCalendar = true }
            toolItem("building.columns.fill", L10n.t("nearbyMosques"), [.indigo, .purple]) {
                showMosques = true
            }
            toolItem("book.closed.fill", L10n.t("khatma"), [.pink, .orange]) { showKhatma = true }
        }
    }
    func toolItem(_ symbol: String, _ title: String, _ colors: [Color],
                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                GradientIcon(symbol: symbol, colors: colors, size: 46)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1)
            }
        }
        .buttonStyle(PressStyle())
    }

    var counts: [String: Int] {
        guard UserDefaults.standard.string(forKey: "dhikrCountsDate") == HomeData.todayKey else {
            return [:]
        }
        var result: [String: Int] = [:]
        for part in countsRaw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { result[String(pieces[0])] = v }
        }
        return result
    }
    func setCount(_ id: String, _ value: Int) {
        UserDefaults.standard.set(HomeData.todayKey, forKey: "dhikrCountsDate")
        var dict = counts
        dict[id] = value
        countsRaw = dict.map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    dailyProgressCard
                    dayTools
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach([("morning", L10n.t("morning")), ("evening", L10n.t("evening")),
                                     ("prayer", L10n.t("afterPrayer")), ("sleep", L10n.t("sleep")),
                                     ("waking", L10n.t("waking")), ("home", L10n.t("home")),
                                     ("mosque", L10n.t("mosque")), ("duas", L10n.t("duas")),
                                     ("travel", "السفر"), ("tasbeeh", L10n.t("tasbeeh"))], id: \.0) { key, label in
                                Button(label) { category = key }
                                    .padding(.horizontal, 14).frame(minHeight: 40)
                                    .background(category == key ? Theme.emerald : Theme.card(scheme))
                                    .foregroundStyle(category == key ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    if salawatOn {
                        Button { salawatCount += 1; haptic(hapticsOn) } label: {
                            VStack(spacing: 6) {
                                Text(L10n.t("salawat")).font(.headline).foregroundStyle(.primary)
                                Text("اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ").foregroundStyle(.primary)
                                RollingNumber(value: salawatCount, size: 28)
                            }
                            .padding().frame(maxWidth: .infinity)
                            .background(Theme.gold.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if category == "tasbeeh" {
                        TasbeehView()
                    } else {
                        ForEach(AdhkarData.items(for: category)) { item in
                            let count = counts[item.id] ?? 0
                            Button {
                                if count < item.target {
                                    setCount(item.id, count + 1)
                                    if count + 1 >= item.target {
                                        toasts.show(L10n.t("dhikrDone"), icon: "checkmark.seal.fill")
                                    }
                                }
                                haptic(hapticsOn)
                            } label: {
                                VStack(spacing: 8) {
                                    Text(item.text).font(AppFont.quran(size: 20)).foregroundStyle(.primary)
                                        .multilineTextAlignment(.center).lineSpacing(6)
                                    ProgressView(value: Double(min(count, item.target)), total: Double(item.target))
                                        .tint(Theme.gold)
                                    Text(count >= item.target ? L10n.t("doneReset") : "\(count) / \(item.target)")
                                        .font(.subheadline.bold()).foregroundStyle(Theme.emerald)
                                }
                                .padding(16).frame(maxWidth: .infinity)
                                .background(Theme.card(scheme)).clipShape(RoundedRectangle(cornerRadius: 18))
                            }
                        }
                        Button(L10n.t("resetSection")) {
                            let before = countsRaw
                            var dict = counts
                            for item in AdhkarData.items(for: category) { dict[item.id] = 0 }
                            countsRaw = dict.map { "\($0.key):\($0.value)" }.sorted().joined(separator: ",")
                            toasts.show(L10n.t("sectionResetDone"), icon: "arrow.counterclockwise") { countsRaw = before }
                        }
                        .foregroundStyle(.red).frame(minHeight: 44)
                    }
                }
                .padding(16).padding(.bottom, 90)
            }
            .background(Theme.bg(scheme, distinctive: false))
            .navigationTitle(L10n.t("adhkar"))
            .sheet(isPresented: $showQibla) { QiblaSheet() }
            .sheet(isPresented: $showCalendar) { CalendarSheet() }
            .sheet(isPresented: $showKhatma) { RamadanView() }
            .sheet(isPresented: $showMosques) { MosquesSheet() }
            .onAppear { applyPendingCategory() }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                applyPendingCategory()
            }
        }
    }
}

extension AdhkarView {
    func applyPendingCategory() {
        guard let pending = UserDefaults.standard.string(forKey: "adhkarCategory"), !pending.isEmpty else { return }
        UserDefaults.standard.set("", forKey: "adhkarCategory")
        if pending == "salawat" { salawatOn = true; category = "morning" }
        else { category = pending }
    }
}

struct TasbeehView: View {
    @AppStorage("tasbeehCount") private var count = 0
    @AppStorage("tasbeehTotal") private var total = 0
    @AppStorage("haptics") private var hapticsOn = true
    @State private var phraseIndex = 0
    @EnvironmentObject var toasts: ToastCenter
    let phrases = ["سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ", "اللَّهُ أَكْبَرُ", "أَسْتَغْفِرُ اللَّهَ",
                   "لَا إِلَهَ إِلَّا اللَّهُ", "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ ﷺ"]
    var body: some View {
        VStack(spacing: 18) {
            Picker(L10n.t("dhikr"), selection: $phraseIndex) {
                ForEach(Array(phrases.enumerated()), id: \.offset) { idx, phrase in
                    Text(phrase).tag(idx)
                }
            }
            .pickerStyle(.menu)
            Button {
                count += 1
                total += 1
                haptic(hapticsOn)
                WidgetSync.sync()
                if count % 33 == 0 { toasts.show(L10n.t("tasbeehDone"), icon: "checkmark.seal.fill") }
            } label: {
                ZStack {
                    Circle().fill(LinearGradient(colors: [Theme.emerald, Theme.emeraldDeep],
                                                 startPoint: .top, endPoint: .bottom))
                        .frame(width: 220, height: 220)
                    Circle().stroke(Theme.gold, lineWidth: 3).frame(width: 220, height: 220)
                    VStack(spacing: 6) {
                        Text(phrases[phraseIndex]).font(.title3.bold()).foregroundStyle(.white)
                        RollingNumber(value: count, size: 48).foregroundStyle(.white)
                    }
                }
            }
            HStack(spacing: 16) {
                Button(L10n.t("reset")) {
                    let before = count
                    count = 0
                    toasts.show(L10n.t("sectionResetDone"), icon: "arrow.counterclockwise") { count = before }
                }
                Text("\(L10n.t("target")): 33").foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 12)
    }
}
