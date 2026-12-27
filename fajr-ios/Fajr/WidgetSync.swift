import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

// App <-> widget data bridge. The app mirrors its real settings and
// progress into the App Group; widget buttons write counters back
// and the app merges them on return. If free signing drops the
// group, widgets fall back to Cairo defaults and their own counters
// instead of crashing or showing fake data.

extension Store {
    func syncWidgets(reload: Bool = true) {
        let d = FajrWidgetData.defaults
        d.set(cityName, forKey: FajrWidgetKeys.city)
        d.set(latitude, forKey: FajrWidgetKeys.lat)
        d.set(longitude, forKey: FajrWidgetKeys.lon)
        d.set(methodRaw, forKey: FajrWidgetKeys.method)
        d.set(madhabRaw, forKey: FajrWidgetKeys.madhab)
        d.set(hour24, forKey: FajrWidgetKeys.hour24)
        d.set(arabicNumerals, forKey: FajrWidgetKeys.arabicNumerals)
        d.set(adjustmentsRaw, forKey: FajrWidgetKeys.adjustments)
        d.set(paletteID, forKey: FajrWidgetKeys.palette)
        d.set(salawatGoal, forKey: FajrWidgetKeys.salawatGoal)
        d.set(salawatText, forKey: FajrWidgetKeys.salawatText)
        d.set(bookmarkSurah, forKey: FajrWidgetKeys.bookmarkSurah)
        d.set(bookmarkAyah, forKey: FajrWidgetKeys.bookmarkAyah)
        d.set(tasbeehPhrase, forKey: FajrWidgetKeys.tasbeehPhrase)
        d.set(tasbeehTarget, forKey: FajrWidgetKeys.tasbeehTarget)
        d.set(widgetShowCountdown, forKey: FajrWidgetKeys.showCountdown)
        d.set(widgetShowHijri, forKey: FajrWidgetKeys.showHijri)
        d.set(widgetStyle, forKey: FajrWidgetKeys.style)
        d.set(widgetLiveActivity, forKey: FajrWidgetKeys.liveActivity)
        // Progress: never overwrite a higher widget-side count for today.
        let key = FajrWidgetData.dayKey(Date(), city.timeZone)
        if d.string(forKey: FajrWidgetKeys.salawatDay) == key {
            let widgetCount = d.integer(forKey: FajrWidgetKeys.salawatCount)
            if widgetCount > salawatToday() {
                salawatDay = key
                salawatCount = widgetCount
            } else {
                d.set(salawatToday(), forKey: FajrWidgetKeys.salawatCount)
            }
        } else {
            d.set(key, forKey: FajrWidgetKeys.salawatDay)
            d.set(salawatToday(), forKey: FajrWidgetKeys.salawatCount)
        }
        if d.string(forKey: FajrWidgetKeys.prayedDay) == key {
            let widgetSet = Set((d.string(forKey: FajrWidgetKeys.prayed) ?? "")
                .split(separator: ",").map(String.init))
            let appSet = prayedDay == key
                ? Set(prayedRaw.split(separator: ",").map(String.init)) : []
            let merged = widgetSet.union(appSet)
            prayedDay = key
            prayedRaw = merged.sorted().joined(separator: ",")
            d.set(prayedRaw, forKey: FajrWidgetKeys.prayed)
        } else {
            d.set(key, forKey: FajrWidgetKeys.prayedDay)
            d.set(prayedDay == key ? prayedRaw : "", forKey: FajrWidgetKeys.prayed)
        }
        d.set(key, forKey: FajrWidgetKeys.wardDay)
        d.set(wardDay == key ? wardDone : 0, forKey: FajrWidgetKeys.wardDone)
        let widgetTotal = d.integer(forKey: FajrWidgetKeys.tasbeehTotal)
        if widgetTotal > tasbeehTotal { tasbeehTotal = widgetTotal }
        else { d.set(tasbeehTotal, forKey: FajrWidgetKeys.tasbeehTotal) }
        if reload {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func recordAdhkarProgress(done: Int, total: Int) {
        let d = FajrWidgetData.defaults
        let key = FajrWidgetData.dayKey(Date(), city.timeZone)
        d.set(key, forKey: FajrWidgetKeys.adhkarDay)
        d.set(done, forKey: FajrWidgetKeys.adhkarDone)
        d.set(max(total, 1), forKey: FajrWidgetKeys.adhkarTotal)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

enum FajrLiveActivity {
    static func start(store: Store) {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            store.showToast("النشاط المباشر غير مفعّل من إعدادات الجهاز")
            return
        }
        stop()
        let (prayer, time) = store.nextPrayer()
        let state = FajrPrayerActivityAttributes.ContentState(
            prayerName: prayer.name, prayerTime: time, cityName: store.cityName)
        do {
            _ = try Activity.request(
                attributes: FajrPrayerActivityAttributes(),
                content: ActivityContent(state: state, staleDate: time),
                pushType: nil)
            store.showToast("بدأ النشاط المباشر للصلاة القادمة")
        } catch {
            store.showToast("تعذر بدء النشاط المباشر")
        }
        #endif
    }

    static func stop() {
        #if canImport(ActivityKit)
        Task {
            for activity in Activity<FajrPrayerActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #endif
    }
}
