/// Widget-extension L10n subset (build 95): GENERATED from
/// Sakina/L10n.swift — only the keys SakinaWidgets uses, so
/// the appex does not carry the full ~800-key table. This
/// file is committed so the source tree is self-contained;
/// CI may regenerate it in place from the same source.
/// Regenerate when widget keys change: keep lang/num/
/// percent/isRTL identical to Sakina/L10n.swift.
import Foundation

enum L10n {
    static let supported = ["ar","en","tr","fr","ur","id","ms"]
    /// Device language if supported, else Arabic. Never written back
    /// as a concrete choice: "follow device" must keep following it
    /// when the user changes the iPhone language (build 92).
    static var deviceLang: String {
        for pref in Locale.preferredLanguages {
            let code = String(pref.prefix(2)).lowercased()
            if supported.contains(code) { return code }
        }
        return "ar"
    }
    /// Widget extension process (appex bundle): its standard
    /// defaults are its own, so the explicit language must come
    /// from the App Group. In the app, standard defaults are the
    /// source of truth and one read per access keeps a language
    /// change instant (no stale cache) — previously every t() call
    /// read BOTH suites plus Locale.preferredLanguages in render.
    private static let isExtension =
        Bundle.main.bundlePath.hasSuffix(".appex")
    private static var widgetLangCache: (value: String, at: Date)?
    private static let langLock = NSLock()
    static var lang: String {
        // Only a validated explicit choice wins; ""/unknown (device
        // option, stale or restored junk) follows the device.
        if isExtension {
            langLock.lock()
            if let cached = widgetLangCache,
               Date().timeIntervalSince(cached.at) < 2 {
                langLock.unlock()
                return cached.value
            }
            langLock.unlock()
            let value: String
            if let saved = UserDefaults(suiteName: "group.com.dx.sakina")?
                .string(forKey: "sakina.language"),
               supported.contains(saved) {
                value = saved
            } else {
                value = deviceLang
            }
            langLock.lock()
            widgetLangCache = (value, Date())
            langLock.unlock()
            return value
        }
        if let saved = UserDefaults.standard.string(forKey: "language"),
           supported.contains(saved) { return saved }
        return deviceLang
    }
    static let table: [String:[String:String]] = [
        "adhkar":["ar":"الأذكار","en":"Adhkar","tr":"Zikirler","fr":"Invocations","ur":"اذکار","id":"Zikir","ms":"Zikir"],
        "adhkarWidgetDesc":["ar":"أقسام أذكارك المنجزة اليوم","en":"Your completed adhkar sections today","tr":"Bugün tamamlanan zikir bölümleriniz","fr":"Vos sections d’invocations terminées aujourd’hui","ur":"آج آپ کے مکمل اذکار حصے","id":"Bagian zikir Anda yang selesai hari ini","ms":"Bahagian zikir anda yang selesai hari ini"],
        "adhkarWidgetName":["ar":"أذكار سكينة","en":"Sakina Adhkar","tr":"Sakina Zikirleri","fr":"Invocations Sakina","ur":"سکینہ اذکار","id":"Zikir Sakina","ms":"Zikir Sakina"],
        "asr":["ar":"العصر","en":"Asr","tr":"İkindi","fr":"Asr","ur":"عصر","id":"Asar","ms":"Asar"],
        "dhuhr":["ar":"الظهر","en":"Dhuhr","tr":"Öğle","fr":"Dhuhr","ur":"ظہر","id":"Dzuhur","ms":"Zohor"],
        "fajr":["ar":"الفجر","en":"Fajr","tr":"İmsak","fr":"Fajr","ur":"فجر","id":"Subuh","ms":"Subuh"],
        "isha":["ar":"العشاء","en":"Isha","tr":"Yatsı","fr":"Isha","ur":"عشاء","id":"Isya","ms":"Isyak"],
        "maghrib":["ar":"المغرب","en":"Maghrib","tr":"Akşam","fr":"Maghrib","ur":"مغرب","id":"Magrib","ms":"Maghrib"],
        "sunrise":["ar":"الشروق","en":"Sunrise","tr":"Güneş","fr":"Lever du soleil","ur":"طلوع آفتاب","id":"Terbit","ms":"Syuruk"],
        "afterWord":["ar":"بعد","en":"in","tr":"sonra","fr":"dans","ur":"بعد میں","id":"lagi","ms":"lagi"],
        "daysWord":["ar":"يومًا","en":"days","tr":"gün","fr":"jours","ur":"دن","id":"hari","ms":"hari"],
        "dhikrOfDayW":["ar":"ذكر اليوم","en":"Dhikr of the day","tr":"Günün zikri","fr":"Dhikr du jour","ur":"آج کا ذکر","id":"Zikir hari ini","ms":"Zikir hari ini"],
        "dhikrWidgetDesc":["ar":"ذكر اليوم وأقسام أذكارك المنجزة","en":"Dhikr of the day and your completed sections","tr":"Günün zikri ve tamamlanan bölümleriniz","fr":"Dhikr du jour et vos sections terminées","ur":"آج کا ذکر اور آپ کے مکمل حصے","id":"Zikir hari ini dan bagian Anda yang selesai","ms":"Zikir hari ini dan bahagian anda yang selesai"],
        "hijriCalendar":["ar":"التقويم الهجري","en":"Hijri calendar","tr":"Hicri takvim","fr":"Calendrier hégirien","ur":"ہجری تقویم","id":"Kalender Hijriah","ms":"Kalendar Hijrah"],
        "hijriShortW":["ar":"هـ","en":"AH","tr":"H","fr":"H","ur":"ہجری","id":"H","ms":"H"],
        "hijriWidgetDesc":["ar":"التاريخ الهجري اليوم","en":"Today Hijri date","tr":"Bugünün Hicri tarihi","fr":"Date hégirienne du jour","ur":"آج کی ہجری تاریخ","id":"Tanggal Hijriah hari ini","ms":"Tarikh Hijrah hari ini"],
        "khatma":["ar":"الختمة","en":"Khatma","tr":"Hatim","fr":"Khatma","ur":"ختم","id":"Khatam","ms":"Khatam"],
        "khatmaWidgetDesc":["ar":"تقدم ختمتك من 604 صفحات","en":"Your khatma progress of 604 pages","tr":"604 sayfadan hatim ilerlemeniz","fr":"Votre progression de khatma sur 604 pages","ur":"604 صفحات میں سے آپ کے ختم کی پیش رفت","id":"Kemajuan khatam Anda dari 604 halaman","ms":"Kemajuan khatam anda dari 604 halaman"],
        "khatmaWidgetName":["ar":"ختمة سكينة","en":"Sakina Khatma","tr":"Sakina Hatmi","fr":"Khatma Sakina","ur":"سکینہ ختم","id":"Khatam Sakina","ms":"Khatam Sakina"],
        "nextPrayer":["ar":"الصلاة القادمة","en":"Next Prayer","tr":"Sonraki Namaz","fr":"Prochaine prière","ur":"اگلی نماز","id":"Salat Berikutnya","ms":"Solat Seterusnya"],
        "nextWord":["ar":"القادمة","en":"Next","tr":"Sonraki","fr":"Prochaine","ur":"اگلی","id":"Berikutnya","ms":"Seterusnya"],
        "pagesOf604":["ar":"صفحة من 604","en":"pages of 604","tr":"604 sayfadan","fr":"pages sur 604","ur":"604 میں سے صفحے","id":"halaman dari 604","ms":"halaman dari 604"],
        "prayerWidgetDesc":["ar":"الصلاة القادمة والعدّاد ومواقيت اليوم والتاريخ الهجري","en":"Next prayer, countdown, today times and Hijri date","tr":"Sonraki namaz, geri sayım, günün vakitleri ve Hicri tarih","fr":"Prochaine prière, compte à rebours, horaires du jour et date hégirienne","ur":"اگلی نماز، الٹی گنتی، آج کے اوقات اور ہجری تاریخ","id":"Salat berikutnya, hitung mundur, jadwal hari ini dan tanggal Hijriah","ms":"Solat seterusnya, kira detik, waktu hari ini dan tarikh Hijrah"],
        "prayerWidgetName":["ar":"مواقيت سكينة","en":"Sakina Prayer Times","tr":"Sakina Namaz Vakitleri","fr":"Horaires Sakina","ur":"سکینہ نماز اوقات","id":"Jadwal Salat Sakina","ms":"Waktu Solat Sakina"],
        "remainingWord":["ar":"تبقّى","en":"Remaining","tr":"Kalan","fr":"Restant","ur":"باقی","id":"Tersisa","ms":"Baki"],
        "salawat":["ar":"الصلاة على النبي ﷺ","en":"Salawat upon the Prophet ﷺ","tr":"Peygamber'e Salavat ﷺ","fr":"Prière sur le Prophète ﷺ","ur":"نبی ﷺ پر درود","id":"Salawat kepada Nabi ﷺ","ms":"Selawat ke atas Nabi ﷺ"],
        "salawatWidgetDesc":["ar":"عدّاد صلواتك اليوم من سكينة","en":"Your salawat counter today from Sakina","tr":"Sakina’dan bugünkü salavat sayacınız","fr":"Votre compteur de salawat du jour depuis Sakina","ur":"سکینہ سے آج آپ کا درود کاؤنٹر","id":"Penghitung salawat Anda hari ini dari Sakina","ms":"Pembilang selawat anda hari ini dari Sakina"],
        "sectionsDoneToday":["ar":"أقسام منجزة اليوم","en":"sections done today","tr":"bugün tamamlanan bölüm","fr":"sections terminées aujourd’hui","ur":"آج مکمل حصے","id":"bagian selesai hari ini","ms":"bahagian selesai hari ini"],
        "tasbeeh":["ar":"السبحة","en":"Tasbeeh","tr":"Tesbih","fr":"Tasbih","ur":"تسبیح","id":"Tasbih","ms":"Tasbih"],
        "tasbeehW":["ar":"سبحة","en":"Tasbeeh","tr":"Tesbih","fr":"Tasbih","ur":"تسبیح","id":"Tasbih","ms":"Tasbih"],
        "tasbeehWidgetDesc":["ar":"عدّاد السبحة الحالي والمجموع من التطبيق","en":"Current tasbeeh count and total from the app","tr":"Uygulamadan mevcut tesbih sayısı ve toplam","fr":"Compteur tasbih actuel et total depuis l’app","ur":"ایپ سے موجودہ تسبیح گنتی اور مجموعہ","id":"Hitungan tasbih saat ini dan total dari aplikasi","ms":"Kiraan tasbih semasa dan jumlah dari aplikasi"],
        "tasbeehWidgetName":["ar":"سبحة سكينة","en":"Sakina Tasbeeh","tr":"Sakina Tesbihi","fr":"Tasbih Sakina","ur":"سکینہ تسبیح","id":"Tasbih Sakina","ms":"Tasbih Sakina"],
        "todayTimesW":["ar":"مواقيت اليوم","en":"Today's times","tr":"Bugünün vakitleri","fr":"Horaires du jour","ur":"آج کے اوقات","id":"Jadwal hari ini","ms":"Waktu hari ini"],
        "todayWord":["ar":"اليوم","en":"Today","tr":"Bugün","fr":"Aujourd'hui","ur":"آج","id":"Hari ini","ms":"Hari ini"],
        "totalWord":["ar":"المجموع","en":"Total","tr":"Toplam","fr":"Total","ur":"مجموعہ","id":"Total","ms":"Jumlah"],
        "verseOfDayW":["ar":"آية اليوم","en":"Verse of the day","tr":"Günün ayeti","fr":"Verset du jour","ur":"آج کی آیت","id":"Ayat hari ini","ms":"Ayat hari ini"],
        "verseRef1":["ar":"الشرح ٦","en":"Ash-Sharh 6","tr":"İnşirah 6","fr":"Ash-Sharh 6","ur":"الشرح 6","id":"Asy-Syarh 6","ms":"Asy-Syarh 6"],
        "verseRef2":["ar":"الرعد ٢٨","en":"Ar-Ra'd 28","tr":"Ra'd 28","fr":"Ar-Ra'd 28","ur":"الرعد 28","id":"Ar-Ra'd 28","ms":"Ar-Ra'd 28"],
        "verseRef3":["ar":"طه ١١٤","en":"Ta-Ha 114","tr":"Taha 114","fr":"Ta-Ha 114","ur":"طہ 114","id":"Thaha 114","ms":"Taha 114"],
        "verseRef4":["ar":"البقرة ١٥٣","en":"Al-Baqarah 153","tr":"Bakara 153","fr":"Al-Baqarah 153","ur":"البقرہ 153","id":"Al-Baqarah 153","ms":"Al-Baqarah 153"],
        "verseRef5":["ar":"البقرة ١٥٢","en":"Al-Baqarah 152","tr":"Bakara 152","fr":"Al-Baqarah 152","ur":"البقرہ 152","id":"Al-Baqarah 152","ms":"Al-Baqarah 152"],
        "verseWidgetDesc":["ar":"آية اليوم تتجدد كل يوم","en":"Verse of the day, renewed daily","tr":"Günün ayeti, her gün yenilenir","fr":"Verset du jour, renouvelé chaque jour","ur":"آج کی آیت، روزانہ تجدید","id":"Ayat hari ini, diperbarui tiap hari","ms":"Ayat hari ini, diperbaharui setiap hari"],
        "widgetDefaultNote":["ar":"بيانات افتراضية — افتح سكينة للمزامنة","en":"Default data — open Sakina to sync","tr":"Varsayılan veriler — eşitlemek için Sakina'yı açın","fr":"Données par défaut — ouvrez Sakina pour synchroniser","ur":"طے شدہ ڈیٹا — ہم آہنگی کے لیے سکینہ کھولیں","id":"Data bawaan — buka Sakina untuk sinkron","ms":"Data lalai — buka Sakina untuk segerak"],
        "widgetStaleNote":["ar":"بيانات قديمة — افتح سكينة للتحديث","en":"Stale data — open Sakina to refresh","tr":"Eski veriler — yenilemek için Sakina'yı açın","fr":"Données anciennes — ouvrez Sakina pour actualiser","ur":"پرانا ڈیٹا — تازہ کرنے کے لیے سکینہ کھولیں","id":"Data lama — buka Sakina untuk memperbarui","ms":"Data lama — buka Sakina untuk kemas kini"],
        "whiteDaysW":["ar":"الأيام البيض","en":"White days","tr":"Eyyam-ı biyz","fr":"Jours blancs","ur":"ایام بیض","id":"Hari-hari putih","ms":"Hari putih"],
        "whiteDaysWidgetDesc":["ar":"أيام 13 و14 و15 من الشهر الهجري","en":"Days 13, 14 and 15 of the Hijri month","tr":"Hicri ayın 13, 14 ve 15. günleri","fr":"Jours 13, 14 et 15 du mois hégirien","ur":"ہجری مہینے کے دن 13، 14 اور 15","id":"Hari 13, 14 dan 15 bulan Hijriah","ms":"Hari 13, 14 dan 15 bulan Hijrah"],
    ]
    static func t(_ key:String)->String{ table[key]?[lang] ?? table[key]?["ar"] ?? key }
    /// NumberFormatters are expensive to create and num() runs in
    /// render loops; cache one per language+style (build 94).
    private static var formatterCache: [String: NumberFormatter] = [:]
    private static let formatterLock = NSLock()
    private static func formatter(_ style: NumberFormatter.Style,
                                  maxFraction: Int = 0) -> NumberFormatter {
        let key = lang + "|" + String(style.rawValue) + "|" + String(maxFraction)
        formatterLock.lock()
        defer { formatterLock.unlock() }
        if let cached = formatterCache[key] { return cached }
        let f = NumberFormatter()
        f.locale = Locale(identifier: lang)
        f.numberStyle = style
        f.maximumFractionDigits = maxFraction
        f.minimumFractionDigits = 0
        formatterCache[key] = f
        return f
    }
    /// Numbers follow the chosen language (Arabic-Indic in Arabic,
    /// Western digits in en/tr/fr/id/ms, Urdu digits in Urdu).
    static func num(_ n: Int) -> String {
        formatter(.none).string(from: NSNumber(value: n)) ?? "\(n)"
    }
    static var isRTL: Bool { lang=="ar" || lang=="ur" }
    /// Percent with the sign/digits of the chosen language
    /// (٪ in ar/ur, % elsewhere) — never a hard-coded Arabic sign.
    /// Input is clamped: a khatma past 604 pages read >100%.
    static func percent(_ value: Int) -> String {
        let clamped = min(100, max(0, value))
        return formatter(.percent)
            .string(from: NSNumber(value: Double(clamped) / 100))
            ?? "\(num(clamped))%"
    }
}
