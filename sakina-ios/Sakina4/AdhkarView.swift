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
            // Unknown key: generic label, never morning's title
            // over another category's texts.
            return AdhkarCategory(key: key, title: L10n.t("adhkar"),
                                  subtitle: "", sheetSubtitle: "",
                                  symbol: "sparkles",
                                  colors: [SetPal.hex(0x0a, 0x8a, 0x68),
                                           SetPal.hex(0x05, 0x44, 0x33)])
        }
    }
}

/// Today's tap counters, shared with home progress. A new day
/// (selected city's day, BIG13) starts empty. Writes are coalesced
/// (MED-motion6): taps update an in-memory pending map merged into
/// every read, persisted after 0.7s idle, every 10 taps, on section
/// completion, or on flush() when a sheet closes — not a defaults
/// write + widget publish per tap.
enum DhikrCounts {
    static let allCategories = ["morning", "evening", "sleep", "prayer",
                                "duas", "ramadan", "waking", "home",
                                "mosque", "travel"]
    private static var pending: [String: Int] = [:]
    private static var pendingTaps = 0
    private static var flushWork: DispatchWorkItem?
    /// City-day the pending taps belong to. Taps made before
    /// midnight and flushed after it used to be stamped with the
    /// new day (misdated) or merged into it.
    private static var pendingDayKey: String? = nil
    /// Reset generation (build 99): a flush scheduled before
    /// a full reset must not revive counts after the wipe.
    private static var generation = 0

    static var today: [String: Int] {
        var result: [String: Int] = [:]
        if UserDefaults.standard.string(forKey: "dhikrCountsDate") == HomeData.todayKey {
            let raw = UserDefaults.standard.string(forKey: "dhikrCounts") ?? ""
            for part in raw.split(separator: ",") {
                let pieces = part.split(separator: ":")
                if pieces.count == 2, let v = Int(pieces[1]) {
                    result[String(pieces[0])] = v
                }
            }
        }
        if pendingDayKey == HomeData.todayKey {
            for (id, value) in pending { result[id] = value }
        }
        return result
    }

    private static var lastKnownTotal: Int? = nil

    static func set(_ id: String, _ value: Int) {
        if !pending.isEmpty, pendingDayKey != HomeData.todayKey {
            flush() // yesterday's taps land on yesterday first
        }
        if lastKnownTotal == nil { lastKnownTotal = allSectionsCompletedCount }
        pendingDayKey = HomeData.todayKey
        pending[id] = value
        pendingTaps += 1
        // A tap that completes (or un-completes) any of the TEN
        // sections flushes + syncs immediately, so the widget total
        // never waits on the coalescing timer (build 92 hook).
        let target = allCategories.lazy
            .flatMap { AdhkarData.items(for: $0) }
            .first { $0.id == id }?.target
        if let target, value >= target || value == target - 1 {
            let total = allSectionsCompletedCount
            if total != lastKnownTotal {
                lastKnownTotal = total
                flush()
                return
            }
        }
        if pendingTaps >= 10 {
            flush()
            return
        }
        flushWork?.cancel()
        let captured = generation
        let work = DispatchWorkItem {
            guard captured == generation else { return }
            flush()
        }
        flushWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    /// Persist pending taps now; reload widget timelines only when
    /// the completed-sections total actually changed.
    static func flush() {
        flushWork?.cancel()
        flushWork = nil
        guard !pending.isEmpty else { return }
        let dayKey = pendingDayKey ?? HomeData.todayKey
        let previous = UserDefaults.standard.string(forKey: "adhkarDoneDate") == HomeData.todayKey
            ? UserDefaults.standard.integer(forKey: "adhkarDoneCount") : 0
        var dict: [String: Int] = [:]
        if UserDefaults.standard.string(forKey: "dhikrCountsDate") == dayKey {
            for part in (UserDefaults.standard.string(forKey: "dhikrCounts") ?? "")
                .split(separator: ",") {
                let pieces = part.split(separator: ":")
                if pieces.count == 2, let v = Int(pieces[1]) {
                    dict[String(pieces[0])] = v
                }
            }
        }
        for (id, value) in pending { dict[id] = value }
        pending = [:]
        pendingTaps = 0
        pendingDayKey = nil
        UserDefaults.standard.set(dayKey, forKey: "dhikrCountsDate")
        UserDefaults.standard.set(
            dict.filter { $0.value > 0 }
                .map { "\($0.key):\($0.value)" }.sorted().joined(separator: ","),
            forKey: "dhikrCounts")
        publishDoneCount()
        lastKnownTotal = allSectionsCompletedCount
        if lastKnownTotal != previous { WidgetSync.sync() }
    }

    /// Drop pending taps without persisting (full data reset):
    /// a queued flush must not resurrect counts after the wipe.
    static func clearPending() {
        generation += 1
        flushWork?.cancel(); flushWork = nil
        pending = [:]; pendingTaps = 0; pendingDayKey = nil
        lastKnownTotal = nil
    }

    /// Reset one section's counters (MED-app22), persisted at once.
    static func resetSection(_ category: String) {
        if !pending.isEmpty, pendingDayKey != HomeData.todayKey { flush() }
        pendingDayKey = HomeData.todayKey
        for item in AdhkarData.items(for: category) { pending[item.id] = 0 }
        flush()
    }

    static func isComplete(_ category: String) -> Bool {
        let counts = today
        return AdhkarData.items(for: category)
            .allSatisfy { (counts[$0.id] ?? 0) >= $0.target }
    }
    /// Completed MAIN sections today (the six listed categories).
    /// WidgetSettings adds the four extra sections itself, so this
    /// keeps its 6-section meaning to avoid double counting there.
    static var completedCategoryCount: Int {
        AdhkarCats.list.filter { isComplete($0.key) }.count
    }
    /// Completed sections across ALL categories, including
    /// waking/home/mosque/travel (build 92 widget hook).
    static var allSectionsCompletedCount: Int {
        allCategories.filter { isComplete($0) }.count
    }
    /// Publishes the completed-sections counts. `adhkarDoneCount`
    /// (standard defaults) and App Group `sakina.adhkarDoneTotal`
    /// carry the ALL-sections total; `sakina.adhkarDone` keeps the
    /// 6-main-sections count WidgetSettings expects (it adds the
    /// four extra sections to the return value itself, so returning
    /// the total would double-count them there). Returns main count.
    @discardableResult
    static func publishDoneCount() -> Int {
        let main = completedCategoryCount
        let total = allSectionsCompletedCount
        let today = HomeData.todayKey
        UserDefaults.standard.set(total, forKey: "adhkarDoneCount")
        UserDefaults.standard.set(today, forKey: "adhkarDoneDate")
        if let group = UserDefaults(suiteName: WidgetSync.appGroup) {
            group.set(main, forKey: "sakina.adhkarDone")
            group.set(today, forKey: "sakina.adhkarDoneDate")
            group.set(total, forKey: "sakina.adhkarDoneTotal")
            group.set(today, forKey: "sakina.adhkarDoneTotalDate")
            group.set(allCategories.count, forKey: "sakina.adhkarSectionsTotal")
        }
        return main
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
    @Environment(\.pageIsActive) private var outerPageActive
    @State private var sheet: AdhkarSheet? = nil
    @State private var refresh = 0

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                // Lazy so below-fold cards mount/appear as they
                // scroll in and their entrance/reveal is seen.
                LazyVStack(spacing: 0) {
                    BarScrollReporter(tab: 3).id("pageTop")
                    header.scrollReveal(0, key: "adhkar-header")
                    categoryList
                    counterCards
                    SavedDuasCard().padding(.top, 14).scrollReveal(9, key: "adhkar-duas")
                    toolsHead.scrollReveal(10, key: "adhkar-toolshead")
                    toolsGrid
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 124) // clear of the floating bar
                .scrollReporter17(tab: 3, page: 3)
            }
            .onReceive(NotificationCenter.default.publisher(for: .scrollToTop)) { note in
                guard (note.userInfo?["tab"] as? Int) == 3 else { return }
                if MotionPrefs.scroll {
                    withAnimation(.easeInOut(duration: 0.45)) { proxy.scrollTo("pageTop", anchor: .top) }
                } else { proxy.scrollTo("pageTop", anchor: .top) }
            }
            }
            .coordinateSpace(name: "barScroll3")
            .barScrollTracking(tab: 3)
            .scrollProgressTracking(page: 3)
            .overlay(alignment: .top) { ScrollProgressOverlay(page: 3) }
            .background(SetPal.bg(scheme))
            .toolbar(.hidden, for: .navigationBar)
            .environment(\.pageIsActive, outerPageActive && sheet == nil)
            .sheet(item: $sheet, onDismiss: { refresh += 1 }) { item in
                Group {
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
                .presentedSheetContent()
            }
            .onAppear {
                applyPending()
                // Heal a widget count completed before it was ever
                // published (or left over from yesterday).
                let group = UserDefaults(suiteName: WidgetSync.appGroup)
                let stale = group?.string(forKey: "sakina.adhkarDoneTotalDate") != HomeData.todayKey
                    || (group?.integer(forKey: "sakina.adhkarDoneTotal") ?? 0)
                        != DhikrCounts.allSectionsCompletedCount
                DhikrCounts.publishDoneCount()
                if stale { WidgetSync.sync() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                applyPending()
            }
        }
    }

    var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    DynText(text: setText("الأذكار", "adhkar"), size: 27, weight: .bold)
                    Rectangle().fill(SetPal.gold).frame(width: 9, height: 9)
                        .rotationEffect(.degrees(45))
                }
                Text(L10n.t("fortifyDay")).font(AppFont.ui(size: 13)).foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
        }
        .padding(.bottom, 16)
    }

    /// Morning in the morning, evening later (build 106).
    var adhkarByTime: String {
        let h = CityDay.gregorian.component(.hour, from: Date())
        return (4..<15).contains(h) ? "morning" : "evening"
    }
    func categoryProgress(_ key: String) -> (done: Int, total: Int) {
        let items = AdhkarData.items(for: key)
        let counts = DhikrCounts.today
        return (items.filter { (counts[$0.id] ?? 0) >= $0.target }.count, items.count)
    }

    func categoryProgressBar(_ key: String) -> some View {
        let progress = categoryProgress(key)
        return HStack(spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(SetPal.emerald.opacity(0.12))
                    Capsule().fill(LinearGradient(
                        colors: [SetPal.gold2, SetPal.gold],
                        startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width
                               * CGFloat(progress.done)
                               / CGFloat(max(1, progress.total)))
                }
            }
            .frame(height: 5)
            Text("\(L10n.num(progress.done))/\(L10n.num(progress.total))")
                .font(AppFont.ui(size: 11.5, weight: .bold))
                .foregroundStyle(SetPal.muted(scheme))
                .monospacedDigit()
        }
        .padding(.top, 4)
    }

    var categoryList: some View {
        SetCard {
            ForEach(Array(AdhkarCats.list.enumerated()), id: \.element.id) { index, cat in
                if index > 0 { SetDivider() }
                Button { MotionPrefs.presentSheet { sheet = .category(cat.key) } } label: {
                    HStack(spacing: 13) {
                        SetIcon(symbol: cat.symbol, colors: cat.colors)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(cat.title).font(AppFont.ui(size: 15.5, weight: .semibold))
                                    .foregroundStyle(.primary)
                                if cat.key == adhkarByTime {
                                    Text(biText("الآن", "Now"))
                                        .font(AppFont.ui(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.emeraldText(scheme))
                                        .padding(.horizontal, 8).padding(.vertical, 2)
                                        .background(SetPal.emerald.opacity(0.12))
                                        .clipShape(Capsule())
                                }
                            }
                            Text(cat.subtitle).font(AppFont.ui(size: 12.5))
                                .foregroundStyle(SetPal.muted(scheme))
                            // Progress on the page, not only in
                            // the sheet (build 106).
                            categoryProgressBar(cat.key)
                        }
                        Spacer()
                        if DhikrCounts.isComplete(cat.key) {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark").font(AppFont.ui(size: 11, weight: .bold))
                                Text(L10n.t("doneBadge")).font(AppFont.ui(size: 11.5, weight: .bold))
                            }
                            .foregroundStyle(Theme.emeraldText(scheme))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                        }
                        Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right").font(AppFont.ui(size: 13, weight: .semibold))
                            .foregroundStyle(SetPal.muted(scheme))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .background(cat.key == adhkarByTime
                                ? SetPal.emerald.opacity(scheme == .dark ? 0.14 : 0.06)
                                : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                .scrollReveal(index + 1, key: "adhkar-cat-\(cat.key)")
            }
        }
        .id(refresh)
    }

    var counterCards: some View {
        HStack(spacing: 12) {
            bigCard(title: setText("السبحة", "tasbeeh"), subtitle: L10n.t("electronicCounter"),
                    symbol: "circle.grid.cross.fill",
                    colors: [SetPal.hex(0x6a, 0x5a, 0xe0), SetPal.hex(0x46, 0x36, 0xa8)],
                    reveal: 7) {
                MotionPrefs.presentSheet { sheet = .tasbeeh }
            }
            bigCard(title: setText("الصلاة على النبي ﷺ", "salawat"), subtitle: L10n.t("counterReminder"),
                    symbol: "heart.fill",
                    colors: [SetPal.hex(0x0a, 0x6b, 0x50), SetPal.hex(0x05, 0x44, 0x33)],
                    reveal: 8) {
                MotionPrefs.presentSheet { sheet = .salawat }
            }
        }
        .padding(.top, 14)
    }

    func bigCard(title: String, subtitle: String, symbol: String, colors: [Color],
                 reveal: Int = 7,
                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Circle()
                    .fill(LinearGradient(colors: [SetPal.gold2, SetPal.gold],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: symbol)
                        .font(AppFont.ui(size: 20, weight: .semibold)).foregroundStyle(.white))
                    .padding(.bottom, 10)
                Text(title).font(AppFont.ui(size: 17, weight: .bold)).foregroundStyle(.white)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(subtitle).font(AppFont.ui(size: 13)).foregroundStyle(.white.opacity(0.78))
                    .padding(.top, 3)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .scrollReveal(reveal, key: "adhkar-big-\(title)")
    }

    var toolsHead: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(L10n.t("dayTools")).font(AppFont.ui(size: 19, weight: .bold))
            Spacer()
            Text(L10n.t("toolsSub")).font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
        }
        .padding(.horizontal, 2)
        .padding(.top, 24).padding(.bottom, 12)
    }

    var toolsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            toolCard(title: setText("القبلة", "qiblaWord"), subtitle: L10n.t("liveCompassKaaba"),
                     symbol: "location.north.circle.fill", reveal: 11) { MotionPrefs.presentSheet { sheet = .qibla } }
            toolCard(title: L10n.t("hijriCalendar"), subtitle: L10n.t("andWhiteDays"),
                     symbol: "moon.fill", reveal: 12) { MotionPrefs.presentSheet { sheet = .calendar } }
            toolCard(title: setText("مساجد قريبة", "nearbyMosques"), subtitle: L10n.t("searchAround"),
                     symbol: "building.columns.fill", reveal: 13) { MotionPrefs.presentSheet { sheet = .mosques } }
            toolCard(title: setText("الختمة", "khatma"), subtitle: L10n.t("khatmaSub"),
                     symbol: "book.closed.fill", reveal: 14) { MotionPrefs.presentSheet { sheet = .khatma } }
        }
    }

    func toolCard(title: String, subtitle: String, symbol: String,
                  reveal: Int = 11,
                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Circle().fill(SetPal.emerald.opacity(scheme == .dark ? 0.22 : 0.10))
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: symbol)
                        .font(AppFont.ui(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.emeraldText(scheme)))
                    .padding(.bottom, 10)
                Text(title).font(AppFont.ui(size: 17, weight: .bold)).foregroundStyle(.primary)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(subtitle).font(AppFont.ui(size: 13)).foregroundStyle(SetPal.muted(scheme))
                    .padding(.top, 3)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SetPal.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(SetPal.line(scheme), lineWidth: 1))
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
        .scrollReveal(reveal, key: "adhkar-tool-\(title)")
    }

    func applyPending() {
        guard let pending = UserDefaults.standard.string(forKey: "adhkarCategory"),
              !pending.isEmpty else { return }
        UserDefaults.standard.set("", forKey: "adhkarCategory")
        switch pending {
        case "tasbeeh": MotionPrefs.presentSheet { sheet = .tasbeeh }
        case "salawat": MotionPrefs.presentSheet { sheet = .salawat }
        case "qibla": MotionPrefs.presentSheet { sheet = .qibla }
        case "calendar": MotionPrefs.presentSheet { sheet = .calendar }
        case "mosques": MotionPrefs.presentSheet { sheet = .mosques }
        case "khatma": MotionPrefs.presentSheet { sheet = .khatma }
        case "morning", "evening", "sleep", "prayer", "duas",
             "ramadan", "waking", "home", "mosque", "travel":
            MotionPrefs.presentSheet { sheet = .category(pending) }
        default:
            // Unknown destination: ignore instead of opening the
            // morning sheet under a wrong label.
            break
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
                        Text(title).font(AppFont.ui(size: 21, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                        if let subtitle {
                            Text(subtitle).font(AppFont.ui(size: 13.5))
                                .foregroundStyle(SetPal.muted(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer()
                    Button { MotionPrefs.presentSheet { dismiss() } } label: {
                        Image(systemName: "xmark").font(AppFont.ui(size: 14, weight: .bold))
                            .foregroundStyle(SetPal.muted(scheme))
                            .frame(width: 44, height: 44)
                            .background(SetPal.emerald.opacity(0.08)).clipShape(Circle())
                    }
                    .accessibilityLabel(biText("إغلاق", "Close"))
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
        Button { MotionPrefs.presentSheet { dismiss() } } label: {
            Text(setText("تم", "doneWord")).font(AppFont.ui(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(SetPal.emerald).clipShape(Capsule())
        }
        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
    }
}

// MARK: - Category sheet

struct AdhkarCategorySheet: View {
    let categoryKey: String
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    /// Set by quick search (Extras) to land on one dhikr: scroll to
    /// it, highlight it, then clear (build 92 hook).
    @AppStorage("pendingDhikrID") private var pendingDhikrID = ""
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var counts: [String: Int] = [:]
    @State private var highlightedID: String? = nil
    @State private var loadedDayKey = ""

    var meta: AdhkarCategory { AdhkarCats.meta(categoryKey) }
    var items: [DhikrItem] { AdhkarData.items(for: categoryKey) }
    var doneItems: Int { items.filter { (counts[$0.id] ?? 0) >= $0.target }.count }

    var body: some View {
        ScrollViewReader { proxy in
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
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        dhikrRow(item).id(item.id)
                            .scrollReveal(index, key: "dhikr-\(item.id)")
                    }
                    HStack(spacing: 10) {
                        Button { resetSection() } label: {
                            Text(L10n.t("resetSection"))
                                .font(AppFont.ui(size: 14, weight: .bold))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(Color.red.opacity(0.08)).clipShape(Capsule())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                        AdhkarDoneButton()
                    }
                    .padding(.top, 4)
                }
            }
            .onAppear {
                counts = DhikrCounts.today
                loadedDayKey = HomeData.todayKey
                consumePending(proxy: proxy)
            }
            .onChange(of: pendingDhikrID) { _, _ in consumePending(proxy: proxy) }
            .onDisappear { DhikrCounts.flush() }
            .onChange(of: scenePhase) { _, phase in
                // Kill/background must not lose coalesced taps.
                if phase != .active { DhikrCounts.flush() }
            }
        }
    }

    func consumePending(proxy: ScrollViewProxy) {
        let target = pendingDhikrID
        guard !target.isEmpty else { return }
        // Clear even when it belongs to another category, so a
        // stale id cannot highlight a later unrelated sheet.
        pendingDhikrID = ""
        guard items.contains(where: { $0.id == target }) else { return }
        highlightedID = target
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            MotionPrefs.perform("motionScroll", .easeInOut(duration: 0.45)) {
                proxy.scrollTo(target, anchor: .center)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            if highlightedID == target { highlightedID = nil }
        }
    }

    func dhikrRow(_ item: DhikrItem) -> some View {
        let done = counts[item.id] ?? 0
        let remaining = max(0, item.target - done)
        let finished = remaining == 0
        return HStack(spacing: 10) {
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
                                .font(AppFont.ui(size: 20, weight: .bold)).foregroundStyle(.white)
                        } else {
                            Text(arNum(remaining))
                                .font(AppFont.ui(size: 16, weight: .bold))
                                .foregroundStyle(Theme.emeraldText(scheme))
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
            .accessibilityLabel("\(item.text) — \(arNum(done)) \(L10n.t("of")) \(arNum(item.target))")
            if done > 0 {
                Button { decrement(item) } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(AppFont.ui(size: 24))
                        .foregroundStyle(SetPal.muted(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressVariantStyle(scale: 0.9, duration: 0.15))
                .accessibilityLabel(biText("إنقاص واحد", "Decrease by one"))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(highlightedID == item.id
                    ? SetPal.gold.opacity(0.22) : SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .stroke(highlightedID == item.id ? SetPal.gold : SetPal.line(scheme),
                    lineWidth: highlightedID == item.id ? 2 : 1))
        .opacity(finished ? 0.55 : 1)
    }

    func tap(_ item: DhikrItem) {
        if loadedDayKey != HomeData.todayKey {
            // Sheet stayed open across city midnight: yesterday's
            // local counts must not carry into today.
            counts = DhikrCounts.today
            loadedDayKey = HomeData.todayKey
        }
        let done = counts[item.id] ?? 0
        guard done < item.target else { return }
        let next = done + 1
        counts[item.id] = next
        DhikrCounts.set(item.id, next)
        haptic(hapticsOn)
        if next >= item.target { DhikrCounts.flush() }
        if doneItems >= items.count {
            DhikrCounts.flush()
            toastCenterOpt?.show("\(L10n.t("mayAccept")) — \(L10n.t("completedWord")) \(meta.title)", icon: "checkmark.seal.fill")
        }
    }

    func decrement(_ item: DhikrItem) {
        let done = counts[item.id] ?? 0
        guard done > 0 else { return }
        counts[item.id] = done - 1
        DhikrCounts.set(item.id, done - 1)
        haptic(hapticsOn)
    }

    func resetSection() {
        let before = counts
        for item in items { counts[item.id] = 0 }
        DhikrCounts.resetSection(categoryKey)
        toastCenterOpt?.show(L10n.t("sectionResetDone"), icon: "arrow.counterclockwise", undo: {
            // Only if no new taps since the reset (build 99).
            guard items.allSatisfy({ (counts[$0.id] ?? 0) == 0 }) else { return }
            counts = before
            for item in items {
                DhikrCounts.set(item.id, before[item.id] ?? 0)
            }
            DhikrCounts.flush()
        })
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
    /// Explicit decrement/reset (build 99): the salawat save
    /// merge-max used to silently undo both.
    var onLower: () -> Void = {}

    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    @Environment(\.toastCenter) private var toastCenterOpt

    var progress: Double {
        guard target > 0 else { return 0 }
        let inCycle = count % target
        return Double(inCycle == 0 && count > 0 ? target : inCycle) / Double(target)
    }

    var body: some View {
        AdhkarSheetChrome(title: title) {
            VStack(spacing: 14) {
                if choices.count > 1 {
                    FlowChips(items: choices, selected: phrase) { picked in
                        // Changing phrase keeps the count (MED-app22).
                        phrase = picked
                        onReset()
                    }
                } else {
                    Text(phrase).font(AppFont.quran(size: 21))
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 8) {
                    ForEach([33, 100, 500], id: \.self) { value in
                        Button {
                            // Changing goal keeps the count.
                            target = value
                            onReset()
                        } label: {
                            Text(arNum(value)).font(AppFont.ui(size: 15, weight: .bold))
                                .foregroundStyle(target == value ? .white : .primary)
                                .padding(.horizontal, 22).padding(.vertical, 9)
                                .background(target == value ? SetPal.emerald
                                            : SetPal.emerald.opacity(0.10))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                }
                ZStack {
                    Circle().stroke(SetPal.emerald.opacity(0.10), lineWidth: 7)
                        .frame(width: 196, height: 196)
                    Circle().trim(from: 0, to: progress)
                        .stroke(SetPal.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .frame(width: 196, height: 196)
                        .rotationEffect(.degrees(-90))
                    Button { increment() } label: {
                        ZStack {
                            Circle().fill(RadialGradient(
                                colors: [SetPal.hex(0x0d, 0x7a, 0x5a), SetPal.hex(0x04, 0x3d, 0x2c)],
                                center: UnitPoint(x: 0.35, y: 0.3), startRadius: 10, endRadius: 130))
                                .frame(width: 168, height: 168)
                                .shadow(color: SetPal.hex(0x04, 0x3d, 0x2c).opacity(0.4), radius: 18, y: 10)
                            VStack(spacing: 4) {
                                Text(arNum(count)).font(AppFont.ui(size: 52, weight: .bold))
                                    .foregroundStyle(.white)
                                    .monospacedDigit()
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.45)
                                Text("\(L10n.t("of")) \(arNum(target)) — \(L10n.t("tapToCount"))")
                                    .font(AppFont.ui(size: 13))
                                    .foregroundStyle(SetPal.hex(0xbf, 0xe3, 0xd2))
                            }
                        }
                    }
                    // Plain style: no scale animation stacked on
                    // every rapid tap (MED-motion10).
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(phrase) — \(arNum(count)) \(L10n.t("of")) \(arNum(target))")
                }
                .padding(.vertical, 4)
                HStack(spacing: 10) {
                    Button { decrement() } label: {
                        Image(systemName: "minus")
                            .font(AppFont.ui(size: 16, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(width: 52).padding(.vertical, 13)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    .accessibilityLabel(biText("إنقاص واحد", "Decrease by one"))
                    Button {
                        count = 0
                        onLower()
                        onReset()
                    } label: {
                        Text(L10n.t("reset")).font(AppFont.ui(size: 15, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    AdhkarDoneButton()
                }
                if let extra { extra }
                if let note {
                    Text(note).font(AppFont.ui(size: 12.5))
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
        if target > 0, count % target == 0 {
            toastCenterOpt?.show("\(L10n.t("completedWord")) \(arNum(target)) — \(L10n.t("mayAccept"))", icon: "checkmark.seal.fill")
        }
    }
    func decrement() {
        guard count > 0 else { return }
        count -= 1
        onLower()
        onReset()
        haptic(hapticsOn)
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
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                }
            }
        }
    }
}

struct TasbeehSheet: View {
    // Local state while counting; AppStorage writes + widget sync
    // coalesced (MED-motion6/10) instead of per tap.
    @Environment(\.scenePhase) private var scenePhase
    @State private var count = 0
    @State private var total = 0
    @State private var target = 33
    @State private var phrase = "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"
    @State private var loaded = false
    let phrases = ["سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", "سُبْحَانَ اللَّهِ", "الْحَمْدُ لِلَّهِ",
                   "اللَّهُ أَكْبَرُ", "لَا إِلَهَ إِلَّا اللَّهُ", "أَسْتَغْفِرُ اللَّهَ"]
    var body: some View {
        CounterSheet(title: setText("السبحة", "tasbeeh"), choices: phrases,
                     phrase: $phrase, count: $count, target: $target,
                     onCount: { total += 1 },
                     onReset: {})
            .onAppear {
                guard !loaded else { return }
                loaded = true
                let d = UserDefaults.standard
                count = d.integer(forKey: "tasbeehCount")
                total = d.integer(forKey: "tasbeehTotal")
                target = max(1, d.object(forKey: "tasbeehTarget") as? Int ?? 33)
                phrase = d.string(forKey: "tasbeehPhrase") ?? phrase
            }
            .task(id: "\(count)-\(total)-\(target)-\(phrase)") {
                guard loaded else { return }
                try? await Task.sleep(nanoseconds: 800_000_000)
                if !Task.isCancelled { persist(sync: true) }
            }
            .onDisappear { if loaded { persist(sync: true) } }
            .onChange(of: scenePhase) { _, phase in
                // App kill goes through background first: persist
                // then, so the last taps are never lost.
                if phase != .active, loaded { persist(sync: true) }
            }
    }
    func persist(sync: Bool) {
        let d = UserDefaults.standard
        d.set(count, forKey: "tasbeehCount")
        d.set(total, forKey: "tasbeehTotal")
        d.set(target, forKey: "tasbeehTarget")
        d.set(phrase, forKey: "tasbeehPhrase")
        if sync { WidgetSync.sync() }
    }
}

struct SalawatSheet: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var dayKey = ""
    @State private var suppressToggleToast = false
    @State private var target = 100
    @AppStorage("salawatOn") private var salawatOn = false
    @State private var phrase = "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ"
    @State private var count = 0
    @State private var loaded = false
    @State private var allowLower = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.toastCenter) private var toastCenterOpt

    var body: some View {
        CounterSheet(title: setText("الصلاة على النبي ﷺ", "salawat"), choices: [phrase],
                     phrase: $phrase, count: $count, target: $target,
                     note: L10n.t("salawatNote2"),
                     extra: AnyView(reminderRow),
                     onCount: {
                         if dayKey != HomeData.todayKey {
                             // First tap of the new city-day: the
                             // increment that just happened is
                             // today's first, not yesterday's total.
                             dayKey = HomeData.todayKey
                             count = 1
                         }
                     },
                     onReset: {},
                     onLower: { allowLower = true })
            .onAppear {
                guard !loaded else { return }
                loaded = true
                target = max(1, UserDefaults.standard.object(forKey: "salawatTarget") as? Int ?? 100)
                dayKey = HomeData.todayKey
                count = UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
                    ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
            }
            .task(id: "\(count)-\(target)") {
                guard loaded else { return }
                try? await Task.sleep(nanoseconds: 800_000_000)
                if !Task.isCancelled { save(sync: true) }
            }
            .onDisappear { if loaded { save(sync: true) } }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active, loaded { save(sync: true) }
            }
    }

    var reminderRow: some View {
        HStack(spacing: 12) {
            SetIcon(symbol: "bell.fill",
                    colors: [SetPal.hex(0x0a, 0x8a, 0x68), SetPal.hex(0x05, 0x44, 0x33)])
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("salawatReminderTitle")).font(AppFont.ui(size: 15.5, weight: .semibold))
                Text(L10n.t("hourlyAlert")).font(AppFont.ui(size: 12.5))
                    .foregroundStyle(SetPal.muted(scheme))
            }
            Spacer()
            Toggle("", isOn: $salawatOn)
                .labelsHidden()
                .tint(SetPal.emerald)
                .accessibilityLabel(L10n.t("salawatReminderTitle"))
                .onChange(of: salawatOn) { _, on in
                    if suppressToggleToast { suppressToggleToast = false; return }
                    guard on else {
                        SalawatReminder.setEnabled(false)
                        toastCenterOpt?.show(L10n.t("alertOff"), icon: "heart.fill")
                        return
                    }
                    // Denial is surfaced, never silent; switching
                    // off while the request is in flight wins —
                    // no late enable/toast after it.
                    let epoch = NotificationScheduler.epoch
                    NotifPermission.request { granted in
                        guard epoch == NotificationScheduler.epoch,
                              salawatOn else { return }
                        if granted {
                            SalawatReminder.setEnabled(true)
                            toastCenterOpt?.show(L10n.t("reminderOn"),
                                                 icon: "heart.fill")
                        } else {
                            suppressToggleToast = true
                            salawatOn = false
                            toastCenterOpt?.show(biText("الإشعارات مقفولة من إعدادات iOS — فعّلها من هناك الأول",
                                       "Notifications are blocked in iOS Settings — enable them there first"),
                                icon: "bell.slash.fill")
                        }
                    }
                }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(SetPal.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))
    }

    func save(sync: Bool) {
        // Never stamp yesterday's count with today's date.
        if dayKey != HomeData.todayKey {
            dayKey = HomeData.todayKey
            if UserDefaults.standard.string(forKey: "salawatDate") != HomeData.todayKey {
                count = 0
            }
        }
        let stored = UserDefaults.standard.string(forKey: "salawatDate") == HomeData.todayKey
            ? UserDefaults.standard.integer(forKey: "salawatCount") : 0
        // Merge-max only for increments; an explicit
        // decrement/reset is saved as-is (build 99).
        if !allowLower { count = max(count, stored) }
        allowLower = false
        UserDefaults.standard.set(HomeData.todayKey, forKey: "salawatDate")
        UserDefaults.standard.set(count, forKey: "salawatCount")
        UserDefaults.standard.set(target, forKey: "salawatTarget")
        if sync { WidgetSync.sync() }
    }
}

// MARK: - Qibla sheet (live compass, website face)

struct AdhkarQiblaSheet: View {
    @StateObject private var compass = HeadingManager()
    @Environment(\.colorScheme) private var scheme
    var origin: QiblaOrigin { QiblaOrigin.current(device: compass.coordinate) }

    var body: some View {
        AdhkarSheetChrome(title: setText("القبلة", "qiblaWord"),
                          subtitle: "\(origin.label) — \(arNum(Int(origin.bearing.rounded())))° \(L10n.t("fromNorth"))") {
            VStack(spacing: 14) {
                StaticQiblaCompass(bearing: origin.bearing, heading: compass.heading,
                                   distanceKm: origin.distanceKm,
                                   live: compass.hasHeading)
                    .frame(maxWidth: .infinity)
                Text("\(setText("المسافة إلى الكعبة", "qiblaDistanceWord")): \(L10n.num(Int(origin.distanceKm.rounded()))) \(L10n.t("km"))")
                    .font(AppFont.ui(size: 15, weight: .bold)).foregroundStyle(Theme.emeraldText(scheme))
                Text(compassAccuracyNote(compass))
                    .font(AppFont.ui(size: 12.5)).foregroundStyle(SetPal.muted(scheme))
                    .multilineTextAlignment(.center)
                AdhkarDoneButton()
            }
        }
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }
}

// MARK: - Khatma sheet (website plans + real page progress)

struct KhatmaSheet: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("haptics") private var hapticsOn = true
    @AppStorage("khatmaPagesTotal") private var pages = 0
    @AppStorage("khatmaPlanName") private var planName = "ختمة في شهر"
    @AppStorage("khatmaPlanPages") private var planPages = 21
    @Environment(\.toastCenter) private var toastCenterOpt
    @State private var wirdToday = 0

    // 604 pages: a month needs 21/day, two months 11/day, Ramadan
    // 21/day (a juz' is ~20 pages; 20x30=600 leaves 4 pages unread).
    var plans: [(String, Int, String)] {
        [(setText("ختمة في شهر", "khatmaPlanMonth"), 21,
          "\(L10n.num(21)) \(setText("صفحة يوميًا", "pagesPerDayWord"))"),
         (setText("ختمة في شهرين", "khatmaPlanTwoMonths"), 11,
          "\(L10n.num(11)) \(setText("صفحة يوميًا", "pagesPerDayWord"))"),
         (setText("ختمة في رمضان", "khatmaPlanRamadan"), 21,
          "\(L10n.num(21)) \(setText("صفحة يوميًا", "pagesPerDayWord"))")]
    }
    var percent: Int { min(100, max(0, pages) * 100 / 604) }
    var juz: Int { min(30, Int(Double(pages) / 20.13) + 1) }

    var body: some View {
        AdhkarSheetChrome(title: setText("الختمة", "khatma"),
                          subtitle: pages == 0
                            ? setText("لسه ما بدأتش — اختر خطتك وابدأ ورد اليوم", "khatmaNotStarted")
                            : setTextFmt("أنت في الجزء \(arNum(juz)) من ٣٠ — أنجزت \(arNum(pages)) صفحة", "khatmaJuzProgress", "\(arNum(juz))", "\(arNum(pages))")) {
            VStack(spacing: 14) {
                VStack(spacing: 12) {
                    progressRow(setText("تقدّم الختمة", "khatmaProgressWord"),
                                L10n.percent(percent),
                                Double(min(604, max(0, pages))) / 604)
                    progressRow(setText("ورد اليوم", "wirdTodayWord"),
                                "\(L10n.num(wirdToday)) / \(L10n.num(HomeData.wirdGoal))",
                                Double(min(wirdToday, HomeData.wirdGoal)) / Double(max(1, HomeData.wirdGoal)))
                }
                .padding(16)
                .background(SetPal.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(SetPal.line(scheme), lineWidth: 1))

                HStack {
                    Text(setText("خطتك", "yourPlanWord")).font(AppFont.ui(size: 19, weight: .bold))
                    Spacer()
                }
                SetCard {
                    ForEach(Array(plans.enumerated()), id: \.offset) { index, plan in
                        if index > 0 { SetDivider() }
                        Button {
                            planName = ["ختمة في شهر", "ختمة في شهرين", "ختمة في رمضان"][index]
                            planPages = plan.1
                            haptic(hapticsOn)
                            toastCenterOpt?.show(setTextFmt("خطتك: \(plan.0) — وردك \(arNum(plan.1)) صفحات في اليوم", "yourPlanDetail", "\(plan.0)", "\(arNum(plan.1))"),
                                        icon: "book.fill")
                        } label: {
                            HStack(spacing: 13) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(plan.0).font(AppFont.ui(size: 15.5, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Text(plan.2).font(AppFont.ui(size: 12.5))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                                Spacer()
                                if planPages == plan.1 && planName == ["ختمة في شهر", "ختمة في شهرين", "ختمة في رمضان"][index] {
                                    Text(setText("الحالية", "currentWord")).font(AppFont.ui(size: 11.5, weight: .bold))
                                        .foregroundStyle(Theme.emeraldText(scheme))
                                        .padding(.horizontal, 11).padding(.vertical, 4)
                                        .background(SetPal.emerald.opacity(0.10))
                                        .clipShape(Capsule())
                                } else {
                                    Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                        .font(AppFont.ui(size: 13, weight: .semibold))
                                        .foregroundStyle(SetPal.muted(scheme))
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    }
                }

                HStack(spacing: 10) {
                    Button { markPage() } label: {
                        Text(setText("علّم صفحة كمقروءة", "markPageRead")).font(AppFont.ui(size: 15, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(SetPal.emerald.opacity(0.10)).clipShape(Capsule())
                    }
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
                    AdhkarDoneButton()
                }
                if pages > 0 {
                    Button(setText("ابدأ ختمة جديدة", "newKhatma")) {
                        let before = pages
                        let beforeWird = wirdToday
                        pages = 0
                        wirdToday = 0
                        saveWird()
                        WidgetSync.sync()
                        toastCenterOpt?.show(setText("بدأت ختمة جديدة", "khatmaStarted"), icon: "arrow.counterclockwise", undo: {
                            guard pages == 0, wirdToday == 0 else { return }
                            pages = before
                            wirdToday = beforeWird
                            saveWird()
                            WidgetSync.sync()
                        })
                    }
                    .font(AppFont.ui(size: 14, weight: .semibold))
                    .foregroundStyle(.red)
                    .frame(minHeight: 44)
                    .buttonStyle(PressVariantStyle(scale: 0.97, duration: 0.18))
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
                Text(label).font(AppFont.ui(size: 14))
                Spacer()
                Text(value).font(AppFont.ui(size: 14, weight: .bold))
                    .foregroundStyle(Theme.emeraldText(scheme))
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
        if UserDefaults.standard.string(forKey: "khatmaWirdDate") != HomeData.todayKey {
            wirdToday = 0 // sheet open across city midnight
        }
        guard pages < 604 else {
            toastCenterOpt?.show(setText("أتممت الختمة — تقبل الله", "khatmaDoneWord"),
                        icon: "checkmark.seal.fill")
            return
        }
        pages += 1
        wirdToday += 1
        saveWird()
        WidgetSync.sync()
        haptic(hapticsOn)
        toastCenterOpt?.show(wirdToday >= HomeData.wirdGoal
                    ? setText("أتممت ورد اليوم — تقبّل الله", "wirdDoneWord")
                    : setTextFmt("صفحة تمّت — ورد اليوم \(arNum(wirdToday)) من \(arNum(HomeData.wirdGoal))", "wirdPageDone", "\(arNum(wirdToday))", "\(arNum(HomeData.wirdGoal))"),
                    icon: "book.fill")
        if pages >= 604 {
            toastCenterOpt?.show(setText("أتممت الختمة — تقبل الله", "khatmaDoneWord"),
                        icon: "checkmark.seal.fill")
        }
    }
}
