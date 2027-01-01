import Foundation
import UIKit
import UserNotifications
import CoreLocation

struct DhikrItem: Identifiable {
    let text: String
    let count: Int
    let source: String
    var id: String { text }
}

enum AdhkarData {
    static let morning: [DhikrItem] = [
        .init(text: "اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", count: 1, source: "آية الكرسي · البقرة ٢٥٥"),
        .init(text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", count: 3, source: "سورة الإخلاص"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", count: 3, source: "سورة الفلق"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", count: 3, source: "سورة الناس"),
        .init(text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ", count: 1, source: "رواه مسلم"),
        .init(text: "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ", count: 1, source: "رواه الترمذي"),
        .init(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", count: 100, source: "متفق عليه"),
        .init(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 10, source: "متفق عليه"),
        .init(text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", count: 3, source: "رواه أبو داود والترمذي"),
        .init(text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا", count: 1, source: "رواه ابن ماجه"),
        .init(text: "حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ", count: 7, source: "رواه أبو داود"),
        .init(text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", count: 3, source: "رواه أبو داود والترمذي"),
        .init(text: "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ", count: 3, source: "رواه أبو داود"),
        .init(text: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ", count: 1, source: "رواه الحاكم"),
        .init(text: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ", count: 1, source: "سيد الاستغفار · رواه البخاري"),
        .init(text: "اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ", count: 4, source: "رواه أبو داود"),
        .init(text: "اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ", count: 1, source: "رواه أبو داود"),
        .init(text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", count: 100, source: "متفق عليه"),
    ]
    static let evening: [DhikrItem] = [
        .init(text: "اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", count: 1, source: "آية الكرسي · البقرة ٢٥٥"),
        .init(text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", count: 3, source: "سورة الإخلاص"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", count: 3, source: "سورة الفلق"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", count: 3, source: "سورة الناس"),
        .init(text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ", count: 1, source: "رواه مسلم"),
        .init(text: "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ", count: 1, source: "رواه الترمذي"),
        .init(text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", count: 100, source: "متفق عليه"),
        .init(text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", count: 3, source: "رواه مسلم"),
        .init(text: "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", count: 3, source: "رواه أبو داود والترمذي"),
        .init(text: "اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ", count: 4, source: "رواه أبو داود"),
        .init(text: "حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ", count: 7, source: "رواه أبو داود"),
        .init(text: "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا", count: 3, source: "رواه أبو داود والترمذي"),
        .init(text: "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ", count: 3, source: "رواه أبو داود"),
        .init(text: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ", count: 1, source: "رواه الحاكم"),
        .init(text: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ", count: 1, source: "سيد الاستغفار · رواه البخاري"),
        .init(text: "اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ", count: 1, source: "رواه أبو داود"),
        .init(text: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", count: 100, source: "متفق عليه"),
    ]
    static let afterPrayer: [DhikrItem] = [
        .init(text: "أَسْتَغْفِرُ اللَّهَ", count: 3, source: "رواه مسلم"),
        .init(text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ", count: 1, source: "رواه مسلم"),
        .init(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ", count: 1, source: "متفق عليه"),
        .init(text: "اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", count: 1, source: "آية الكرسي · البقرة ٢٥٥"),
        .init(text: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", count: 1, source: "سورة الإخلاص"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", count: 1, source: "سورة الفلق"),
        .init(text: "قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", count: 1, source: "سورة الناس"),
        .init(text: "سُبْحَانَ اللَّهِ", count: 33, source: "رواه مسلم"),
        .init(text: "الْحَمْدُ لِلَّهِ", count: 33, source: "رواه مسلم"),
        .init(text: "اللَّهُ أَكْبَرُ", count: 33, source: "رواه مسلم"),
        .init(text: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 1, source: "تمام المائة · رواه مسلم"),
        .init(text: "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ", count: 1, source: "رواه أبو داود والنسائي")
    ]
    static let duas: [DhikrItem] = [
        .init(text: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", count: 1, source: "سورة البقرة · ٢٠١"),
        .init(text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ", count: 3, source: "رواه الترمذي"),
        .init(text: "اللَّهُمَّ اغْفِرْ لِي ذَنْبِي كُلَّهُ، دِقَّهُ وَجِلَّهُ، وَأَوَّلَهُ وَآخِرَهُ، وَعَلَانِيَتَهُ وَسِرَّهُ", count: 1, source: "رواه مسلم"),
        .init(text: "يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ", count: 3, source: "رواه الترمذي"),
        .init(text: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي", count: 3, source: "رواه الترمذي"),
        .init(text: "رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي", count: 1, source: "سورة طه · ٢٥"),
        .init(text: "اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا، وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا", count: 1, source: "رواه ابن حبان"),
        .init(text: "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", count: 7, source: "سورة آل عمران · ١٧٣"),
        .init(text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ، وَغَلَبَةِ الرِّجَالِ", count: 1, source: "رواه البخاري"),
        .init(text: "رَبَّنَا اغْفِرْ لَنَا ذُنُوبَنَا وَإِسْرَافَنَا فِي أَمْرِنَا وَثَبِّتْ أَقْدَامَنَا وَانصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ", count: 1, source: "سورة آل عمران · ١٤٧"),
        .init(text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَأَعُوذُ بِكَ مِنَ النَّارِ", count: 3, source: "رواه أبو داود"),
        .init(text: "رَبِّ هَبْ لِي مِن لَّدُنكَ ذُرِّيَّةً طَيِّبَةً ۖ إِنَّكَ سَمِيعُ الدُّعَاءِ", count: 1, source: "سورة آل عمران · ٣٨")
    ]
    static let phrases = ["سبحان الله", "الحمد لله", "الله أكبر", "لا إله إلا الله",
                          "أستغفر الله", "سبحان الله وبحمده", "اللهم صلِّ على محمد ﷺ"]
}

/// Foreground presentation + tap routing: a prayer notification
/// arriving while the app is open still shows a banner and sound,
/// and tapping one lands on the right section (after the intro,
/// which the user wants on every open).
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    weak var store: Store?
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler:
                                    @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        DispatchQueue.main.async { [weak self] in
            guard let store = self?.store else { return }
            if let cat = info["adhkarCat"] as? Int {
                store.adhkarCat = min(max(cat, 0), 3)
                store.tab = 1
            } else {
                store.tab = 3
            }
        }
        completionHandler()
    }
}

enum Notifications {
    static let delegate = NotificationDelegate()
    /// Ask once (never over the intro), then schedule. A refusal is
    /// reported back so toggles never pretend to be working.
    static func requestAndReschedule(store: Store, completion: ((Bool) -> Void)? = nil) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                DispatchQueue.main.async {
                    store.notifAuthorized = true
                    reschedule(store: store)
                    completion?(true)
                }
            case .denied:
                DispatchQueue.main.async {
                    store.notifAuthorized = false
                    completion?(false)
                }
            case .notDetermined:
                store.notifAsked = true
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    DispatchQueue.main.async {
                        store.notifAuthorized = granted
                        if granted { reschedule(store: store) }
                        completion?(granted)
                    }
                }
            @unknown default:
                DispatchQueue.main.async { completion?(false) }
            }
        }
    }

    /// On launch / foreground / day change: refresh the real
    /// authorization state and top the schedule back up.
    static func refreshAndSchedule(store: Store, requestIfNeeded: Bool = false) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                switch settings.authorizationStatus {
                case .authorized, .provisional, .ephemeral:
                    store.notifAuthorized = true
                    reschedule(store: store)
                case .denied:
                    store.notifAuthorized = false
                    // Forget the dedupe signature so re-granting the
                    // permission within the hour reschedules at once.
                    lastSignature = ""
                case .notDetermined:
                    store.notifAuthorized = nil
                    if requestIfNeeded && !store.notifAsked
                        && (store.notifPrayer || store.notifAdhkar) {
                        requestAndReschedule(store: store)
                    }
                @unknown default:
                    break
                }
            }
        }
    }

    /// Awaitable variant for the background refresh task, so the
    /// system does not suspend the app before rescheduling happens.
    static func refreshAndScheduleAndWait(store: Store) async {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                DispatchQueue.main.async {
                    switch settings.authorizationStatus {
                    case .authorized, .provisional, .ephemeral:
                        store.notifAuthorized = true
                        reschedule(store: store)
                    case .denied:
                        store.notifAuthorized = false
                        lastSignature = ""
                    case .notDetermined:
                        store.notifAuthorized = nil
                    @unknown default:
                        break
                    }
                    continuation.resume()
                }
            }
        }
    }

    private static var lastSignature = ""
    private static var lastScheduledAt = Date.distantPast
    static func reschedule(store: Store) {
        // Dedupe: foreground/settings entries with unchanged inputs
        // must not wipe and rebuild the whole schedule every time.
        let signature = [store.dayKeyInCity(), store.cityName,
                         "\(store.latitude)", "\(store.longitude)",
                         store.methodRaw, store.madhabRaw,
                         "\(store.minuteAdjustment)", "\(store.notifPrayer)",
                         "\(store.notifAdhkar)", "\(store.remindBefore)",
                         "\(store.adhkarReminderDelay)", store.adhanSound,
                         store.adhkarSound, store.bellOffRaw,
                         store.city.timeZone.identifier].joined(separator: "|")
        if signature == lastSignature,
           Date().timeIntervalSince(lastScheduledAt) < 3600 { return }
        lastSignature = signature
        lastScheduledAt = Date()
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard store.notifPrayer || store.notifAdhkar else { return }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.city.timeZone
        struct Event {
            let date: Date; let id: String; let title: String
            let body: String; let tier: Int; let adhkar: Bool
            let tab: Int; let cat: Int
        }
        var events: [Event] = []
        // Priority tiers inside the 62-slot system budget (limit 64),
        // balanced so every kind actually exists at defaults:
        // adhan 7 days (35) + adhkar 7 days (14) leaves 13 slots for
        // pre-prayer reminders nearest-first (~2-3 days). The old
        // 9-day adhan tier left only 3 reminder slots total.
        for dayOffset in 0..<14 {
            guard let day = cal.date(byAdding: .day, value: dayOffset, to: Date()) else { continue }
            let times = store.prayerTimes(on: day)
            if store.notifPrayer {
                for item in times.ordered where item.prayer.isPrayer && store.bellOn(item.prayer) {
                    let adhkarSuffix = store.notifAdhkar
                        && store.adhkarReminderDelay == 0
                        && (item.prayer == .fajr || item.prayer == .maghrib)
                        ? " — وبعدها \(item.prayer == .fajr ? "أذكار الصباح" : "أذكار المساء")" : ""
                    events.append(Event(
                        date: item.time,
                        id: "zain-\(store.dayKeyInCity(day))-\(item.prayer.rawValue)-adhan",
                        title: "حان وقت صلاة \(item.prayer.name)",
                        body: "حي على الصلاة — \(store.cityName)\(adhkarSuffix)",
                        tier: dayOffset < 7 ? 0 : 3, adhkar: false, tab: 3, cat: -1))
                    if store.remindBefore > 0 {
                        events.append(Event(
                            date: item.time.addingTimeInterval(-Double(store.remindBefore) * 60),
                            id: "zain-\(store.dayKeyInCity(day))-\(item.prayer.rawValue)-remind",
                            title: "صلاة \(item.prayer.name) بعد \(store.remindBefore) دقيقة",
                            body: store.cityName,
                            tier: 2, adhkar: false, tab: 3, cat: -1))
                    }
                }
            }
            if store.notifAdhkar {
                // Tied to the prayers themselves, not fixed clock times.
                // At delay 0 the adhan notification already fires that
                // minute, so do not double-notify.
                let morningCovered = store.adhkarReminderDelay == 0
                    && store.notifPrayer && store.bellOn(.fajr)
                let eveningCovered = store.adhkarReminderDelay == 0
                    && store.notifPrayer && store.bellOn(.maghrib)
                if !morningCovered {
                    events.append(Event(
                        date: times.time(for: .fajr).addingTimeInterval(Double(store.adhkarReminderDelay) * 60),
                        id: "zain-\(store.dayKeyInCity(day))-adhkar-morning",
                        title: "أذكار الصباح", body: "حصنك اليومي في زين",
                        tier: dayOffset < 7 ? 1 : 3, adhkar: true, tab: 1, cat: 0))
                }
                if !eveningCovered {
                    events.append(Event(
                        date: times.time(for: .maghrib).addingTimeInterval(Double(store.adhkarReminderDelay) * 60),
                        id: "zain-\(store.dayKeyInCity(day))-adhkar-evening",
                        title: "أذكار المساء", body: "حصنك اليومي في زين",
                        tier: dayOffset < 7 ? 1 : 3, adhkar: true, tab: 1, cat: 1))
                }
            }
        }
        let upcoming = events.filter { $0.date > Date().addingTimeInterval(2) }
            .sorted { ($0.tier, $0.date) < ($1.tier, $1.date) }
            .prefix(62)
        for event in upcoming {
            let content = UNMutableNotificationContent()
            content.title = event.title
            content.body = event.body
            // Adhan and adhkar sounds are separate choices.
            let silent = event.adhkar ? store.adhkarSound == "none"
                                      : store.adhanSound == "none"
            content.sound = silent ? nil : .default
            content.userInfo = event.cat >= 0
                ? ["tab": event.tab, "adhkarCat": event.cat]
                : ["tab": event.tab]
            let trigger: UNNotificationTrigger
            if event.date.timeIntervalSinceNow < 120 {
                // Too near for a calendar trigger to land reliably.
                trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(event.date.timeIntervalSinceNow, 2),
                    repeats: false)
            } else {
                var comps = cal.dateComponents(
                    [.year, .month, .day, .hour, .minute, .second],
                    from: event.date)
                // Fire at the city's wall time even when the phone is
                // in another time zone.
                comps.timeZone = store.city.timeZone
                trigger = UNCalendarNotificationTrigger(
                    dateMatching: comps, repeats: false)
            }
            center.add(UNNotificationRequest(
                identifier: event.id, content: content, trigger: trigger))
        }
    }
}

final class LocationHelper: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var heading: Double = 0
    @Published var coordinate: CLLocationCoordinate2D? = nil
    @Published var denied = false
    /// Permission was already asked for once (or granted "Allow Once", which
    /// iOS resets to notDetermined on the next launch) — show an in-app
    /// button instead of auto-prompting on every entry.
    @Published var needsPermission = false
    @Published var authorized = false
    @Published var headingAccuracy: Double = -1
    /// True only after a real compass reading arrived; the initial
    /// heading 0 must never read as "facing north / aligned".
    @Published var hasHeading = false
    @Published var usingTrueHeading = false
    private let manager = CLLocationManager()
    private var wantsHeading = false
    private var smoothedHeading: Double? = nil
    private static let askedKey = "zain.location.askedOnce"

    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 1
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        refreshStatus()
    }

    private var status: CLAuthorizationStatus { manager.authorizationStatus }

    func refreshAuthorization() { refreshStatus() }

    private func refreshStatus() {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            denied = false
            needsPermission = false
            authorized = true
        case .denied, .restricted:
            denied = true
            needsPermission = false
            authorized = false
        case .notDetermined:
            denied = false
            authorized = false
            needsPermission = UserDefaults.standard.bool(forKey: Self.askedKey)
        @unknown default:
            denied = false
            authorized = false
            needsPermission = false
        }
    }

    /// Called when the qibla screen appears. Never prompts by itself:
    /// permission is requested only from the user's own tap on
    /// "تفعيل البوصلة", so entering the section stays calm.
    func startHeading() {
        wantsHeading = true
        refreshStatus()
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            beginHeading()
            manager.requestLocation()
        } else if status == .notDetermined {
            needsPermission = true
        }
    }

    /// Explicit tap on the in-app "تفعيل البوصلة" / "فتح الإعدادات" button.
    func requestPermission() {
        wantsHeading = true
        switch status {
        case .notDetermined:
            UserDefaults.standard.set(true, forKey: Self.askedKey)
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .authorizedWhenInUse, .authorizedAlways:
            beginHeading()
            manager.requestLocation()
        @unknown default:
            break
        }
    }

    private func beginHeading() {
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }

    func stopHeading() {
        wantsHeading = false
        hasHeading = false
        smoothedHeading = nil
        manager.stopUpdatingHeading()
    }

    func locationManagerShouldDisplayHeadingCalibration(
        _ manager: CLLocationManager) -> Bool { true }

    func requestLocation() {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .notDetermined, .denied, .restricted:
            requestPermission()
        @unknown default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        refreshStatus()
        if authorized {
            manager.requestLocation()
            if wantsHeading { beginHeading() }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        headingAccuracy = newHeading.headingAccuracy
        usingTrueHeading = newHeading.trueHeading >= 0
        let raw = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        guard raw >= 0, newHeading.headingAccuracy >= 0 else { return }
        hasHeading = true
        // Circular smoothing so the dial settles instead of jittering,
        // and publish only real movement (>= 0.5 degree).
        if let current = smoothedHeading {
            var delta = raw - current
            while delta > 180 { delta -= 360 }
            while delta < -180 { delta += 360 }
            var next = current + delta * 0.35
            while next < 0 { next += 360 }
            while next >= 360 { next -= 360 }
            smoothedHeading = next
            var change = abs(next - heading)
            if change > 180 { change = 360 - change }
            if change >= 0.5 { heading = next }
        } else {
            smoothedHeading = raw
            heading = raw
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Reject stale or very imprecise fixes: "current location"
        // must not silently be yesterday's city.
        guard let location = locations.last,
              CLLocationCoordinate2DIsValid(location.coordinate),
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= 1000,
              abs(location.timestamp.timeIntervalSinceNow) <= 120
        else { return }
        coordinate = location.coordinate
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Only a real refusal counts; transient errors (locationUnknown)
        // must not mark the permission as denied.
        if (error as? CLError)?.code == .denied {
            denied = true
            authorized = false
        }
    }
}
