import SwiftUI
import UIKit

// MARK: - Website Adhkar page (صفحة الأذكار بنظامها وألوانها)
// Approved preview skyn-tsmym-l-dhkr, copied from the trial website:
// cream ground, grouped list of six coloured categories, violet tasbeeh +
// emerald salawat cards, «أدوات يومك» grid, bottom sheets with real texts,
// count circles counting down, gold progress, «تم» button.

struct DhikrItem: Identifiable {
    let id: String
    let text: String
    let target: Int
}

enum AdhkarData {
    // Website texts, exactly as in the trial website / approved preview.
    static let morning: [DhikrItem] = [
        DhikrItem(id: "m1", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ", target: 1),
        DhikrItem(id: "m2", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", target: 1),
        DhikrItem(id: "m3", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", target: 100),
        DhikrItem(id: "m4", text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", target: 10),
        DhikrItem(id: "m5", text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", target: 3),
        DhikrItem(id: "m6", text: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", target: 1),
        DhikrItem(id: "m7", text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", target: 3),
        DhikrItem(id: "m8", text: "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", target: 3),
        DhikrItem(id: "m9", text: "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", target: 3),
        DhikrItem(id: "m10", text: "سَيِّدُ الِاسْتِغْفَارِ: اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ", target: 1),
    ]
    static let evening: [DhikrItem] = [
        DhikrItem(id: "e1", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ", target: 1),
        DhikrItem(id: "e2", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", target: 1),
        DhikrItem(id: "e3", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", target: 3),
        DhikrItem(id: "e4", text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ", target: 3),
        DhikrItem(id: "e5", text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", target: 3),
        DhikrItem(id: "e6", text: "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", target: 3),
        DhikrItem(id: "e7", text: "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", target: 3),
        DhikrItem(id: "e8", text: "اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ", target: 4),
    ]
    static let sleep: [DhikrItem] = [
        DhikrItem(id: "s1", text: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا", target: 1),
        DhikrItem(id: "s2", text: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ", target: 3),
        DhikrItem(id: "s3", text: "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَاللَّهُ أَكْبَرُ", target: 33),
        DhikrItem(id: "s4", text: "اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ، وَبِنَبِيِّكَ الَّذِي أَرْسَلْتَ", target: 1),
        DhikrItem(id: "s5", text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", target: 3),
    ]
    static let afterPrayer: [DhikrItem] = [
        DhikrItem(id: "p1", text: "أَسْتَغْفِرُ اللَّهَ", target: 3),
        DhikrItem(id: "p2", text: "اللَّهُمَّ أَنْتَ السَّلَامُ، وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", target: 1),
        DhikrItem(id: "p3", text: "سُبْحَانَ اللَّهِ", target: 33),
        DhikrItem(id: "p4", text: "الْحَمْدُ لِلَّهِ", target: 33),
        DhikrItem(id: "p5", text: "اللَّهُ أَكْبَرُ", target: 33),
    ]
    static let duas: [DhikrItem] = [
        DhikrItem(id: "d1", text: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", target: 1),
        DhikrItem(id: "d2", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ", target: 1),
        DhikrItem(id: "d3", text: "يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ", target: 1),
        DhikrItem(id: "d4", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى", target: 1),
        DhikrItem(id: "d5", text: "رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرُّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا", target: 1),
        DhikrItem(id: "d6", text: "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ", target: 10),
    ]
    static let ramadan: [DhikrItem] = [
        DhikrItem(id: "r1", text: "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ", target: 1),
        DhikrItem(id: "r2", text: "اللَّهُمَّ لَكَ صُمْتُ وَعَلَى رِزْقِكَ أَفْطَرْتُ", target: 1),
        DhikrItem(id: "r3", text: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي", target: 10),
        DhikrItem(id: "r4", text: "اللَّهُمَّ أَهِلَّهُ عَلَيْنَا بِالْأَمْنِ وَالْإِيمَانِ وَالسَّلَامَةِ وَالْإِسْلَامِ، رَبِّي وَرَبُّكَ اللَّهُ", target: 1),
        DhikrItem(id: "r5", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ بِرَحْمَتِكَ الَّتِي وَسِعَتْ كُلَّ شَيْءٍ أَنْ تَغْفِرَ لِي", target: 1),
        DhikrItem(id: "r6", text: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ", target: 3),
        DhikrItem(id: "r7", text: "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ", target: 100),
        DhikrItem(id: "r8", text: "اللَّهُمَّ بَلِّغْنَا رَمَضَانَ وَأَعِنَّا عَلَى صِيَامِهِ وَقِيَامِهِ وَتَقَبَّلْهُ مِنَّا", target: 1),
    ]
    // Legacy categories still reachable from home/search entries.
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
    static let travel: [DhikrItem] = [
        DhikrItem(id: "t1", text: "اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ", target: 1),
        DhikrItem(id: "t2", text: "اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى", target: 1),
    ]
    static func items(for category: String) -> [DhikrItem] {
        switch category {
        case "evening": return evening
        case "prayer", "after": return afterPrayer
        case "sleep": return sleep
        case "duas", "dua": return duas
        case "ramadan": return ramadan
        case "waking": return waking
        case "home": return home
        case "mosque": return mosque
        case "travel": return travel
        default: return morning
        }
    }
}

/// Arabic-Indic numerals, as in the website preview (٣٣ / ١٠٠ / ٥٠٠).
func arNum(_ n: Int) -> String { L10n.num(n) }

struct AdhkarCategory: Identifiable {
    let key: String
    let title: String
    let subtitle: String
    let sheetSubtitle: String
    let symbol: String
    let colors: [Color]
    var id: String { key }
}

enum AdhkarCats {
    static var list: [AdhkarCategory] { [
        AdhkarCategory(key: "morning", title: L10n.t("morningAdhkar"), subtitle: L10n.t("afterFajr"),
                       sheetSubtitle: L10n.t("fortifyDay"), symbol: "sun.max.fill",
                       colors: [SetPal.hex(0xf6, 0xb7, 0x3c), SetPal.hex(0xe0, 0x7f, 0x13)]),
        AdhkarCategory(key: "evening", title: L10n.t("eveningAdhkar"), subtitle: L10n.t("afterAsr"),
                       sheetSubtitle: L10n.t("fortifyDay"), symbol: "moon.fill",
                       colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)]),
        AdhkarCategory(key: "sleep", title: L10n.t("sleepAdhkar"), subtitle: L10n.t("beforeSleep"),
                       sheetSubtitle: L10n.t("beforeSleep"), symbol: "star.fill",
                       colors: [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)]),
        AdhkarCategory(key: "prayer", title: L10n.t("afterPrayer"), subtitle: L10n.t("afterEachPrayer"),
                       sheetSubtitle: L10n.t("afterEachPrayer"), symbol: "checkmark",
                       colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)]),
        AdhkarCategory(key: "duas", title: L10n.t("duas"), subtitle: L10n.t("fromQuranSunnah"),
                       sheetSubtitle: L10n.t("fromQuranSunnah"), symbol: "hands.sparkles.fill",
                       colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)]),
        AdhkarCategory(key: "ramadan", title: L10n.t("ramadanDuas"), subtitle: L10n.t("ramadanDuasSub"),
                       sheetSubtitle: L10n.t("ramadanDuasSub"), symbol: "moon.stars.fill",
                       colors: [SetPal.hex(0x1b, 0x24, 0x40), SetPal.hex(0x0d, 0x14, 0x28)]),
    ] }
    static func meta(_ key: String) -> AdhkarCategory {
        if let found = list.first(where: { $0.key == key }) { return found }
        switch key {
        case "waking":
            return AdhkarCategory(key: key, title: L10n.t("wakingAdhkar"), subtitle: L10n.t("onWaking"),
                                  sheetSubtitle: L10n.t("onWaking"), symbol: "sunrise.fill",
                                  colors: [SetPal.hex(0xf6, 0xb7, 0x3c), SetPal.hex(0xe0, 0x7f, 0x13)])
        case "home":
            return AdhkarCategory(key: key, title: L10n.t("homeAdhkar"), subtitle: L10n.t("inOut"),
                                  sheetSubtitle: L10n.t("inOut"), symbol: "house.fill",
                                  colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)])
        case "mosque":
            return AdhkarCategory(key: key, title: L10n.t("mosqueAdhkar"), subtitle: L10n.t("inOut"),
                                  sheetSubtitle: L10n.t("inOut"), symbol: "building.columns.fill",
                                  colors: [SetPal.hex(0x14, 0xb8, 0xa6), SetPal.hex(0x0d, 0x7a, 0x6e)])
        case "travel":
            return AdhkarCategory(key: key, title: L10n.t("travelAdhkar"), subtitle: L10n.t("travelDua"),
                                  sheetSubtitle: L10n.t("travelDua"), symbol: "airplane",
                                  colors: [SetPal.hex(0x7a, 0x68, 0xe8), SetPal.hex(0x46, 0x36, 0xa8)])
        default:
            return list[0]
        }
    }
}

/// Today's tap counters, shared with home progress. A new day starts empty.
enum DhikrCounts {
    static var today: [String: Int] {
        guard UserDefaults.standard.string(forKey: "dhikrCountsDate") == HomeData.todayKey else {
            return [:]
        }
        var result: [String: Int] = [:]
        let raw = UserDefaults.standard.string(forKey: "dhikrCounts") ?? ""
        for part in raw.split(separator: ",") {
            let pieces = part.split(separator: ":")
            if pieces.count == 2, let v = Int(pieces[1]) { result[String(pieces[0])] = v }
        }
        return result
    }
    static func set(_ id: String, _ value: Int) {
        var dict = today
        dict[id] = value
        UserDefaults.standard.set(HomeData.todayKey, forKey: "dhikrCountsDate")
        UserDefaults.standard.set(dict.map { "\($0.key):\($0.value)" }.sorted().joined(separator: ","),
                                  forKey: "dhikrCounts")
    }
    static func isComplete(_ category: String) -> Bool {
        let counts = today
        return AdhkarData.items(for: category).allSatisfy { (counts[$0.id] ?? 0) >= $0.target }
    }
}

enum AdhkarSheet: Identifiable {
    case category(String)
    case tasbeeh
    case salawat
    case qibla
    case calendar
    case mosques
    case khatma
    var id: String {
        switch self {
        case .category(let key): return "cat-\(key)"
        case .tasbeeh: return "tasbeeh"
        case .salawat: return "salawat"
        case .qibla: return "qibla"
        case .calendar: return "calendar"
        case .mosques: return "mosques"
        case .khatma: return "khatma"
        }
    }
}

struct AdhkarView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var sheet: AdhkarSheet? = nil
    @State private var refresh = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    BarScrollReporter(tab: 3)
                    header.staggeredEntry(0)
                    categoryList.staggeredEntry(1)
                    counterCards.staggeredEntry(2)
                    toolsHead
                    toolsGrid
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .coordinateSpace(name: "barScroll3")
            .barScrollTracking(tab: 3)
            .scrollProgressTracking()
            .overlay(alignment: .top) { ScrollProgressOverlay() }
            .background(SetPal.bg(scheme))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheet, onDismiss: { refresh += 1 }) { item in
                switch item {
                case .category(let key): AdhkarCategorySheet(categoryKey: key)
                case .tasbeeh: TasbeehSheet()
                case .salawat: SalawatSheet()
                case .qibla: AdhkarQiblaSheet()
                case .calendar: CalendarSheet()
                case .mosques: MosquesSheet()
                case .khatma: KhatmaSheet()
                }
            }
            .onAppear { applyPending() }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                applyPending()
            }
        }
    }

    var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(setText("الأذكار", "adhkar")).font(.system(size: 27, weight: .bold))
                    Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                        .rotationEffect(.degrees(45))
                }
                Text(L10n.t("fortifyDay")).font(.system(size: 13)).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
        }
        .padding(.bottom, 16)
    }

    var categoryList: some View {
        SetCard {
            ForEach(Array(AdhkarCats.list.enumerated()), id: \.element.id) { index, cat in
                if index > 0 { SetDivider() }
                Button { sheet = .category(cat.key) } label: {
                    HStack(spacing: 13) {
                        SetIcon(symbol: cat.symbol, colors: cat.colors)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cat.title).font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text(cat.subtitle).font(.system(size: 12.5))
                                .foregroundStyle(SetPal.muted(scheme))
                        }
                        Spacer()
                        if DhikrCounts.isComplete(cat.key) {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                                Text(L10n.t("doneBadge")).font(.system(size: 11.5, weight: .bold))
                            }
                            .foregroundStyle(SetPal.emerald2)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                        }
                        Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(SetPal.muted(scheme))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
        .id(refresh)
    }

    var counterCards: some View {
        HStack(spacing: 12) {
            bigCard(title: setText("السبحة", "tasbeeh"), subtitle: L10n.t("electronicCounter"),
                    symbol: "circle.grid.cross.fill",
                    colors: [SetPal.hex(0x6a, 0x5a, 0xe0), SetPal.hex(0x46, 0x36, 0xa8)]) {
                sheet = .tasbeeh
            }
            bigCard(title: setText("الصلاة على النبي ﷺ", "salawat"), subtitle: L10n.t("counterReminder"),
                    symbol: "heart.fill",
                    colors: [SetPal.hex(0x0a, 0x6b, 0x50), SetPal.hex(0x05, 0x44, 0x33)]) {
                sheet = .salawat
            }
        }
        .padding(.top, 14)
    }

    func bigCard(title: String, subtitle: String, symbol: String, colors: [Color],
                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Circle()
                    .fill(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: symbol)
                        .font(.system(size: 20, weight: .semibold)).foregroundStyle(.white))
                    .padding(.bottom, 10)
                Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(.white.opacity(0.78))
                    .padding(.top, 3)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(PressStyle())
    }

    var toolsHead: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(L10n.t("dayTools")).font(.system(size: 19, weight: .bold))
            Spacer()
            Text(L10n.t("toolsSub")).font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
        }
        .padding(.horizontal, 2)
        .padding(.top, 24).padding(.bottom, 12)
    }

    var toolsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            toolCard(title: setText("القبلة", "qiblaWord"), subtitle: L10n.t("liveCompassKaaba"),
                     symbol: "location.north.circle.fill") { sheet = .qibla }
            toolCard(title: L10n.t("hijriCalendar"), subtitle: L10n.t("andWhiteDays"),
                     symbol: "moon.fill") { sheet = .calendar }
            toolCard(title: setText("مساجد قريبة", "nearbyMosques"), subtitle: L10n.t("searchAround"),
                     symbol: "building.columns.fill") { sheet = .mosques }
            toolCard(title: setText("الختمة", "khatma"), subtitle: L10n.t("khatmaSub"),
                     symbol: "book.closed.fill") { sheet = .khatma }
        }
    }

    func toolCard(title: String, subtitle: String, symbol: String,
                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Circle().fill(SetPal.emerald.opacity(scheme == .dark ? 0.22 : 0.10))
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(SetPal.emerald2))
                    .padding(.bottom, 10)
                Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(SetPal.muted(scheme))
                    .padding(.top, 3)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(SetPal.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressStyle())
    }

    func applyPending() {
        guard let pending = UserDefaults.standard.string(forKey: "adhkarCategory"),
              !pending.isEmpty else { return }
        UserDefaults.standard.set("", forKey: "adhkarCategory")
        switch pending {
        case "tasbeeh": sheet = .tasbeeh
        case "salawat": sheet = .salawat
        case "qibla": sheet = .qibla
        case "calendar": sheet = .calendar
        case "mosques": sheet = .mosques
        case "khatma": sheet = .khatma
        default: sheet = .category(pending)
        }
    }
}

// MARK: - Sheet chrome (website bottom sheet)

struct AdhkarSheetChrome<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Capsule().fill(SetPal.line(scheme)).frame(width: 44, height: 5)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 16)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.system(size: 21, weight: .bold))
                        if let subtitle {
                            Text(subtitle).font(.system(size: 13.5))
                                .foregroundStyle(SetPal.muted(scheme))
                        }
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .bold))
                            .foregroundStyle(SetPal.muted(scheme))
                            .frame(width: 36, height: 36)
                            .background(SetPal.emerald.opacity(0.08)).clipShape(Circle())
                    }
                }
                .padding(.bottom, 16)
                content
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(SetPal.bg(scheme))
        .presentationDragIndicator(.hidden)
    }
}

struct AdhkarDoneButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { dismiss() } label: {
            Text(setText("تم", "doneWord")).font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(SetPal.emerald).clipShape(Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - Category sheet

struct AdhkarCategorySheet: View {
    let categoryKey: String
    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    @EnvironmentObject var toasts: ToastCenter
    @State private var counts: [String: Int] = [:]

    var meta: AdhkarCategory { AdhkarCats.meta(categoryKey) }
    var items: [DhikrItem] { AdhkarData.items(for: categoryKey) }
    var doneItems: Int { items.filter { (counts[$0.id] ?? 0) >= $0.target }.count }

    var body: some View {
        AdhkarSheetChrome(title: meta.title,
                          subtitle: "\(meta.sheetSubtitle) — \(L10n.t("tapDhikrCount"))") {
            VStack(spacing: 10) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(SetPal.emerald.opacity(0.10))
                        Capsule()
                            .fill(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(doneItems) / CGFloat(max(1, items.count)))
                    }
                }
                .frame(height: 6)
                .padding(.bottom, 6)
                ForEach(items) { item in
                    let done = counts[item.id] ?? 0
                    let remaining = max(0, item.target - done)
                    let finished = remaining == 0
                    Button { tap(item) } label: {
                        HStack(spacing: 12) {
                            Text(item.text)
                                .font(AppFont.quran(size: 19))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            ZStack {
                                Circle().fill(finished ? SetPal.emerald
                                              : SetPal.emerald.opacity(scheme == .dark ? 0.22 : 0.10))
                                    .frame(width: 52, height: 52)
                                if finished {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                                } else {
                                    Text(arNum(remaining))
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(SetPal.emerald2)
                                }
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 14)
                        .background(SetPal.card(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18)
                            .stroke(SetPal.line(scheme), lineWidth: 1))
                        .opacity(finished ? 0.55 : 1)
                    }
                    .buttonStyle(PressStyle())
                }
                AdhkarDoneButton().padding(.top, 4)
            }
        }
        .onAppear { counts = DhikrCounts.today }
    }

    func tap(_ item: DhikrItem) {
        let done = counts[item.id] ?? 0
        guard done < item.target else { return }
        let next = done + 1
        counts[item.id] = next
        DhikrCounts.set(item.id, next)
        haptic(hapticsOn)
        if doneItems >= items.count {
            toasts.show("\(L10n.t("mayAccept")) — \(L10n.t("completedWord")) \(meta.title)", icon: "checkmark.seal.fill")
        }
    }
}

// MARK: - Counter sheet (tasbeeh / salawat)

struct CounterSheet: View {
    let title: String
    let choices: [String]
    @Binding var phrase: String
    @Binding var count: Int
    @Binding var target: Int
    var note: String? = nil
    var extra: AnyView? = nil
    var onCount: () -> Void = {}
    var onReset: () -> Void = {}

    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    @EnvironmentObject var toasts: ToastCenter

    var progress: Double {
        let inCycle = count % target
        return Double(inCycle == 0 && count > 0 ? target : inCycle) / Double(target)
    }

    var body: some View {
        AdhkarSheetChrome(title: title) {
            VStack(spacing: 14) {
                if choices.count > 1 {
                    FlowChips(items: choices, selected: phrase) { picked in
                        phrase = picked
                        count = 0
                        onReset()
                    }
                } else {
                    Text(phrase).font(AppFont.quran(size: 21))
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 8) {
                    ForEach([33, 100, 500], id: \.self) { value in
                        Button {
                            target = value
                            count = 0
                            onReset()
                        } label: {
                            Text(arNum(value)).font(.system(size: 15, weight: .bold))
                                .foregroundStyle(target == value ? .white : .primary)
                                .padding(.horizontal, 22).padding(.vertical, 9)
                                .background(target == value ? SetPal.emerald
                                            : SetPal.emerald.opacity(0.10))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                ZStack {
                    Circle().stroke(SetPal.emerald.opacity(0.10), lineWidth: 7)
                        .frame(width: 196, height: 196)
                    Circle().trim(from: 0, to: progress)
                        .stroke(SetPal.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .frame(width: 196, height: 196)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.2), value: progress)
                    Button { increment() } label: {
                        ZStack {
                            Circle().fill(RadialGradient(
                                colors: [SetPal.hex(0x0d, 0x7a, 0x5a), SetPal.hex(0x04, 0x3d, 0x2c)],
                                center: UnitPoint(x: 0.35, y: 0.3), startRadius: 10, endRadius: 130))
                                .frame(width: 168, height: 168)
                                .shadow(color: SetPal.hex(0x04, 0x3d, 0x2c).opacity(0.4), radius: 18, y: 10)
                            VStack(spacing: 4) {
                                Text(arNum(count)).font(.system(size: 52, weight: .bold))
                                .contentTransition(MotionPrefs.rolling ? .numericText() : .identity)
                                .animation(MotionPrefs.rolling ? .spring(response: 0.35, dampingFraction: 0.8) : nil, value: count)
                                    .foregroundStyle(.white)
                                Text("\(L10n.t("of")) \(arNum(target)) — \(L10n.t("tapToCount"))")
                                    .font(.system(size: 13))
                                    .foregroundStyle(SetPal.hex(0xbf, 0xe3, 0xd2))
                            }
                        }
                    }
                    .buttonStyle(PressStyle())
                }
                .padding(.vertical, 4)
                HStack(spacing: 10) {
                    Button {
                        count = 0
                        onReset()
                    } label: {
                        Text(L10n.t("reset")).font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                    }
                    .buttonStyle(PressStyle())
                    AdhkarDoneButton()
                }
                if let extra { extra }
                if let note {
                    Text(note).font(.system(size: 12.5))
                        .foregroundStyle(SetPal.muted(scheme))
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    func increment() {
        count += 1
        onCount()
        haptic(hapticsOn)
        if count % target == 0 {
            toasts.show("\(L10n.t("completedWord")) \(arNum(target)) — \(L10n.t("mayAccept"))", icon: "checkmark.seal.fill")
        }
    }
}

/// Wrapping chips without a layout library: rows of two.
struct FlowChips: View {
    let items: [String]
    let selected: String
    var onPick: (String) -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { start in
                HStack(spacing: 8) {
                    ForEach(items[start..<min(start + 2, items.count)], id: \.self) { item in
                        Button { onPick(item) } label: {
                            Text(item).font(AppFont.quran(size: 16))
                                .foregroundStyle(selected == item ? .white : SetPal.muted(scheme))
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .background(selected == item
                                            ? SetPal.hex(0x5b, 0x4b, 0xc4)
                                            : SetPal.card(scheme))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(SetPal.line(scheme), lineWidth: 1))
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
        }
    }
}

struct TasbeehSheet: View {
    @AppStorage("tasbeehCount") private var count = 0
    @AppStorage("tasbeehTotal") private var total = 0
    @AppStorage("tasbeehTarget") private var target = 33
    @AppStorage("tasbeehPhrase") private var phrase = "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"
    let phrases = ["سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", "سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ",
                   "اللَّهُ أَكْبَرُ", "لَا إِلَهَ إِلَّا اللَّهُ", "أَسْتَغْفِرُ اللَّهَ"]
    var body: some View {
        CounterSheet(title: setText("السبحة", "tasbeeh"), choices: phrases,
                     phrase: $phrase, count: $count, target: $target,
                     onCount: {
                         total += 1
                         WidgetSync.sync()
                     },
                     onReset: { WidgetSync.sync() })
    }
}

struct SalawatSheet: View {
    @AppStorage("salawatCount") private var storedCount = 0
    @AppStorage("salawatTarget") private var target = 100
    @AppStorage("salawatOn") private var salawatOn = false
    @State private var phrase = "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ"
    @State private var count = 0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        CounterSheet(title: setText("الصلاة على النبي ﷺ", "salawat"), choices: [phrase],
                     phrase: $phrase, count: $count, target: $target,
                     note: L10n.t("salawatNote2"),
                     extra: AnyView(reminderRow),
                     onCount: { save() },
                     onReset: { save() })
            .onAppear {
                count = UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
                    ? storedCount : 0
            }
    }

    var reminderRow: some View {
        HStack(spacing: 12) {
            SetIcon(symbol: "bell.fill",
                    colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)])
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("salawatReminderTitle")).font(.system(size: 15.5, weight: .semibold))
                Text(L10n.t("hourlyAlert")).font(.system(size: 12.5))
                    .foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            Toggle("", isOn: $salawatOn)
                .labelsHidden()
                .tint(SetPal.emerald)
                .onChange(of: salawatOn) { _, on in SalawatReminder.setEnabled(on) }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
    }

    func save() {
        UserDefaults.standard.set(HomeData.todayKey, forKey: "salawatDate")
        storedCount = count
    }
}

// MARK: - Qibla sheet (live compass, website face)

struct AdhkarQiblaSheet: View {
    @StateObject private var compass = HeadingManager()
    @Environment(\.colorScheme) private var scheme

    var bearing: Double {
        let lat1 = Prefs.city.latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLon = (39.8262 - Prefs.city.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        var deg = atan2(y, x) * 180 / .pi
        if deg < 0 { deg += 360 }
        return deg
    }
    var distanceKm: Double {
        let r = 6371.0
        let lat1 = Prefs.city.latitude * .pi / 180, lat2 = 21.4225 * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (39.8262 - Prefs.city.longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }

    var body: some View {
        AdhkarSheetChrome(title: setText("القبلة", "qiblaWord"),
                          subtitle: "\(L10n.t("qiblaFrom")) \(CityNames.display(Prefs.city.name)) — \(arNum(Int(bearing.rounded())))° \(L10n.t("fromNorth"))") {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(SetPal.card(scheme)).frame(width: 220, height: 220)
                    Circle().stroke(SetPal.line(scheme), lineWidth: 2).frame(width: 220, height: 220)
                    Text("الكعبة").font(.system(size: 13, weight: .bold))
                        .foregroundStyle(SetPal.gold).offset(y: -88)
                    Text("شمال").font(.system(size: 11, weight: .bold))
                        .foregroundStyle(SetPal.muted(scheme)).offset(y: -64)
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 74)).foregroundStyle(SetPal.gold)
                        .rotationEffect(.degrees(bearing - compass.heading))
                        .animation(.easeOut(duration: 0.25), value: compass.heading)
                    Text("\(Int(bearing.rounded()))°")
                        .font(.system(size: 15, weight: .bold)).offset(y: 82)
                }
                .frame(maxWidth: .infinity)
                Text("المسافة إلى الكعبة: \(arNum(Int(distanceKm.rounded()))) كم")
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(SetPal.emerald2)
                Text(compass.denied
                     ? "البوصلة محتاجة إذن الموقع — فعّله من إعدادات الجهاز"
                     : "البوصلة الحية شغالة — حرّك هاتفك حتى يستقر السهم على الكعبة")
                    .font(.system(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                    .multilineTextAlignment(.center)
                AdhkarDoneButton()
            }
        }
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }
}

// MARK: - Hijri calendar sheet (white days + aligned month grid)

struct AdhkarCalendarSheet: View {
    @Environment(\.colorScheme) private var scheme
    @State private var monthOffset = 0

    var hijri: Calendar { Calendar(identifier: .islamicUmmAlQura) }
    var baseDate: Date {
        Calendar.current.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
    }
    var hijriDayToday: Int { hijri.component(.day, from: Date()) }
    var inWhiteDays: Bool { (13...15).contains(hijriDayToday) }

    var body: some View {
        AdhkarSheetChrome(title: L10n.t("hijriCalendar"), subtitle: L10n.t("andWhiteDays")) {
            VStack(spacing: 14) {
                VStack(spacing: 6) {
                    Circle()
                        .fill(RadialGradient(colors: [SetPal.hex(0xf6, 0xe3, 0xae),
                                                      SetPal.hex(0xd9, 0xb4, 0x5c)],
                                             center: UnitPoint(x: 0.35, y: 0.35),
                                             startRadius: 4, endRadius: 34))
                        .frame(width: 52, height: 52)
                    Text(Fmt.hijri(Date())).font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white).multilineTextAlignment(.center)
                    Text(inWhiteDays
                         ? "النهارده من الأيام البيض — صيامها سنة عن النبي ﷺ"
                         : "الأيام البيض: ١٣ و١٤ و١٥ من كل شهر هجري")
                        .font(.system(size: 13.5))
                        .foregroundStyle(SetPal.hex(0xb9, 0xc2, 0xdd))
                        .multilineTextAlignment(.center)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(LinearGradient(colors: [SetPal.hex(0x1b, 0x24, 0x40),
                                                    SetPal.hex(0x0d, 0x14, 0x28)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 22))

                HStack {
                    Text(L10n.t("whiteDaysW")).font(.system(size: 19, weight: .bold))
                    Spacer()
                    Text("كل شهر هجري").font(.system(size: 12.5))
                        .foregroundStyle(SetPal.muted(scheme))
                }
                HStack(spacing: 10) {
                    whiteDayCard(13, "اليوم الأول")
                    whiteDayCard(14, "اليوم الثاني")
                    whiteDayCard(15, "اليوم الثالث")
                }

                monthGrid
                AdhkarDoneButton()
            }
        }
    }

    func whiteDayCard(_ day: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(arNum(day)).font(.system(size: 22, weight: .bold)).foregroundStyle(SetPal.gold)
            Text(label).font(.system(size: 12)).foregroundStyle(SetPal.muted(scheme))
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(hijriDayToday == day ? SetPal.gold : SetPal.line(scheme),
                    lineWidth: hijriDayToday == day ? 2 : 1))
    }

    var monthTitle: String {
        let f = DateFormatter(); f.locale = Locale(identifier: L10n.lang)
        f.dateFormat = "MMMM yyyy"
        return f.string(from: baseDate)
    }

    /// Cells with leading blanks so day 1 sits under its real weekday.
    var cells: [Int?] {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month], from: baseDate)
        comps.day = 1
        guard let first = cal.date(from: comps) else { return [] }
        // Weekday: 1 = Sunday. Grid starts Sunday.
        let blanks = cal.component(.weekday, from: first) - 1
        let days = cal.range(of: .day, in: .month, for: baseDate)?.count ?? 30
        return Array(repeating: nil, count: blanks) + (1...days).map { Optional($0) }
    }

    func dateFor(day: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month], from: baseDate)
        comps.day = day
        return Calendar.current.date(from: comps) ?? baseDate
    }

    var monthGrid: some View {
        VStack(spacing: 10) {
            HStack {
                Button { monthOffset -= 1 } label: {
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
                        .foregroundStyle(SetPal.emerald2)
                        .frame(width: 36, height: 36)
                        .background(SetPal.emerald.opacity(0.08)).clipShape(Circle())
                }
                Spacer()
                Text(monthTitle).font(.system(size: 16, weight: .bold))
                Spacer()
                Button { monthOffset += 1 } label: {
                    Image(systemName: "chevron.left").font(.system(size: 15, weight: .bold))
                        .foregroundStyle(SetPal.emerald2)
                        .frame(width: 36, height: 36)
                        .background(SetPal.emerald.opacity(0.08)).clipShape(Circle())
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7),
                      spacing: 6) {
                ForEach(["أحد", "اثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"], id: \.self) { day in
                    Text(day).font(.system(size: 11, weight: .bold))
                        .foregroundStyle(SetPal.muted(scheme)).lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        let date = dateFor(day: day)
                        let hDay = hijri.component(.day, from: date)
                        let isToday = Calendar.current.isDateInToday(date)
                        VStack(spacing: 1) {
                            Text(arNum(day)).font(.system(size: 14, weight: .bold))
                                .foregroundStyle(isToday ? .white : .primary)
                            Text(arNum(hDay)).font(.system(size: 10))
                                .foregroundStyle(isToday ? .white.opacity(0.85)
                                                 : SetPal.muted(scheme))
                            Circle().fill((13...15).contains(hDay) ? SetPal.gold : .clear)
                                .frame(width: 5, height: 5)
                        }
                        .frame(height: 46)
                        .frame(maxWidth: .infinity)
                        .background(isToday ? SetPal.emerald : .clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    } else {
                        Color.clear.frame(height: 46)
                    }
                }
            }
            Text("النقطة الذهبية: الأيام البيض ١٣ و١٤ و١٥ هجري")
                .font(.system(size: 12)).foregroundStyle(SetPal.muted(scheme))
        }
        .padding(16)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
    }
}

// MARK: - Khatma sheet (website plans + real page progress)

struct KhatmaSheet: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("khatmaPagesTotal") private var pages = 0
    @AppStorage("khatmaPlanName") private var planName = "ختمة في شهر"
    @AppStorage("khatmaPlanPages") private var planPages = 4
    @EnvironmentObject var toasts: ToastCenter
    @State private var wirdToday = 0

    let plans: [(String, Int, String)] = [
        ("ختمة في شهر", 4, "٤ صفحات يوميًا"),
        ("ختمة في شهرين", 2, "صفحتان يوميًا"),
        ("ختمة في رمضان", 20, "جزء كامل يوميًا"),
    ]
    var percent: Int { pages * 100 / 604 }
    var juz: Int { min(30, Int(Double(pages) / 20.13) + 1) }

    var body: some View {
        AdhkarSheetChrome(title: setText("الختمة", "khatma"),
                          subtitle: pages == 0
                            ? "لسه ما بدأتش — اختر خطتك وابدأ ورد اليوم"
                            : "أنت في الجزء \(arNum(juz)) من ٣٠ — أنجزت \(arNum(pages)) صفحة") {
            VStack(spacing: 14) {
                VStack(spacing: 12) {
                    progressRow("تقدّم الختمة", "\(arNum(percent))٪",
                                Double(pages) / 604)
                    progressRow("ورد اليوم",
                                "\(arNum(wirdToday)) من \(arNum(planPages)) صفحات",
                                Double(min(wirdToday, planPages)) / Double(max(1, planPages)))
                }
                .padding(16)
                .background(SetPal.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))

                HStack {
                    Text("خطتك").font(.system(size: 19, weight: .bold))
                    Spacer()
                }
                SetCard {
                    ForEach(Array(plans.enumerated()), id: \.offset) { index, plan in
                        if index > 0 { SetDivider() }
                        Button {
                            planName = plan.0
                            planPages = plan.1
                            haptic(hapticsOn)
                            toasts.show("خطتك: \(plan.0) — وردك \(arNum(plan.1)) صفحات في اليوم",
                                        icon: "book.fill")
                        } label: {
                            HStack(spacing: 13) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(plan.0).font(.system(size: 15.5, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Text(plan.2).font(.system(size: 12.5))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                Spacer()
                                if plan.0 == planName {
                                    Text("الحالية").font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(SetPal.emerald2)
                                        .padding(.horizontal, 11).padding(.vertical, 4)
                                        .background(SetPal.emerald.opacity(0.10))
                                        .clipShape(Capsule())
                                } else {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                    }
                }

                HStack(spacing: 10) {
                    Button { markPage() } label: {
                        Text("علّم صفحة كمقروءة").font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                    }
                    .buttonStyle(PressStyle())
                    AdhkarDoneButton()
                }
                if pages > 0 {
                    Button("ابدأ ختمة جديدة") {
                        let before = pages
                        pages = 0
                        wirdToday = 0
                        saveWird()
                        toasts.show("بدأت ختمة جديدة", icon: "arrow.counterclockwise") {
                            pages = before
                        }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.red)
                    .frame(minHeight: 40)
                }
            }
        }
        .onAppear {
            wirdToday = UserDefaults.standard.string(forKey: "khatmaWirdDate") == HomeData.todayKey
                ? UserDefaults.standard.integer(forKey: "khatmaWirdToday") : 0
        }
    }

    func progressRow(_ label: String, _ value: String, _ fraction: Double) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(label).font(.system(size: 14))
                Spacer()
                Text(value).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(SetPal.emerald2)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(SetPal.emerald.opacity(0.10))
                    Capsule()
                        .fill(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(min(1, max(0, fraction))))
                }
            }
            .frame(height: 7)
        }
    }

    func saveWird() {
        UserDefaults.standard.set(HomeData.todayKey, forKey: "khatmaWirdDate")
        UserDefaults.standard.set(wirdToday, forKey: "khatmaWirdToday")
    }

    func markPage() {
        guard pages < 604 else {
            toasts.show("أتممت الختمة — تقبل الله", icon: "checkmark.seal.fill")
            return
        }
        pages += 1
        if wirdToday < planPages { wirdToday += 1 }
        saveWird()
        HomeData.addWirdPage()
        haptic(hapticsOn)
        toasts.show(wirdToday >= planPages
                    ? "أتممت ورد اليوم — تقبّل الله"
                    : "صفحة تمّت — ورد اليوم \(arNum(wirdToday)) من \(arNum(planPages))",
                    icon: "book.fill")
        if pages >= 604 {
            toasts.show("أتممت الختمة — تقبل الله", icon: "checkmark.seal.fill")
        }
    }
}
