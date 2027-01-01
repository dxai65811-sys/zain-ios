import Foundation

/// حساب مواقيت الصلاة فلكيًا على الجهاز نفسه (بدون إنترنت).
/// مبني على معادلات موقع الشمس المعروفة (كما في PrayTimes)،
/// وتم التحقق منه مقابل مواقيت القاهرة المنشورة بالطريقة المصرية.
struct PrayerCalculator {
    let latitude: Double
    let longitude: Double
    let method: CalculationMethod
    let madhab: AsrMadhab
    /// Zone of the selected city (NOT necessarily the device zone).
    /// All returned Dates are absolute instants; formatters must use
    /// this same zone or the displayed wall time will be wrong.
    var timeZone: TimeZone = .current
    /// تعديل يدوي بالدقائق يختاره المستخدم (0 = بدون تعديل).
    var minuteAdjustment: Int = 0

    func times(on date: Date, calendar: Calendar = .current) -> DayPrayerTimes {
        let result = computeTimes(on: date, calendar: calendar, latitude: latitude)
        // Polar latitudes: some events never occur (nil -> callers used
        // to fall back to midnight). Recompute at the nearest latitude
        // where the sun still rises/sets (Aqrab al-Bilad, 48.5°) so
        // every prayer has a real, ordered time.
        if result.times.count < Prayer.allCases.count, abs(latitude) > 48.5 {
            return computeTimes(on: date, calendar: calendar,
                                latitude: latitude > 0 ? 48.5 : -48.5)
        }
        return result
    }

    private func computeTimes(on date: Date, calendar: Calendar, latitude: Double) -> DayPrayerTimes {
        var cal = calendar
        cal.timeZone = timeZone
        let components = cal.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2026
        let month = components.month ?? 1
        let day = components.day ?? 1
        let startOfDay = cal.startOfDay(for: date)

        let jDate = julianDate(year: year, month: month, day: day) - longitude / (15 * 24)

        // تقديرات أولية كأجزاء من اليوم، ثم تكرار لتحسين الدقة.
        var portion: [Prayer: Double] = [
            .fajr: 5.0 / 24, .sunrise: 6.0 / 24, .dhuhr: 12.0 / 24,
            .asr: 13.0 / 24, .maghrib: 18.0 / 24, .isha: 18.0 / 24
        ]

        var hours: [Prayer: Double] = [:]
        for _ in 0..<2 {
            hours[.fajr] = angleTime(angle: method.fajrAngle, portion: portion[.fajr] ?? 0.2, jDate: jDate, counterClockwise: true, latitude: latitude)
            hours[.sunrise] = angleTime(angle: 0.833, portion: portion[.sunrise] ?? 0.25, jDate: jDate, counterClockwise: true, latitude: latitude)
            hours[.dhuhr] = midDay(portion: portion[.dhuhr] ?? 0.5, jDate: jDate)
            hours[.asr] = asrTime(portion: portion[.asr] ?? 0.54, jDate: jDate, latitude: latitude)
            hours[.maghrib] = angleTime(angle: 0.833, portion: portion[.maghrib] ?? 0.75, jDate: jDate, counterClockwise: false, latitude: latitude)
            if let ishaAngle = method.ishaAngle {
                hours[.isha] = angleTime(angle: ishaAngle, portion: portion[.isha] ?? 0.75, jDate: jDate, counterClockwise: false, latitude: latitude)
            }
            for prayer in Prayer.allCases {
                if let value = hours[prayer] { portion[prayer] = value / 24 }
            }
        }

        if method.ishaAngle == nil, let maghrib = hours[.maghrib] {
            var minutes = method.ishaMinutesAfterMaghrib
            // أم القرى: العشاء بعد المغرب بساعتين في رمضان بدل 90 دقيقة.
            if method == .ummAlQura || method == .qatar {
                var hijri = Calendar(identifier: .islamicUmmAlQura)
                hijri.timeZone = timeZone
                if hijri.component(.month, from: date) == 9 { minutes = 120 }
            }
            hours[.isha] = maghrib + minutes / 60
        }

        // تعديل خطوط العرض العالية (قاعدة الزاوية): لو الشفق لا يكتمل.
        applyHighLatitudeAdjustment(&hours)

        // Offset at local noon of THIS day, so DST transition days
        // (London/Berlin/New York) use the right offset.
        let tzOffset = Double(timeZone.secondsFromGMT(
            for: startOfDay.addingTimeInterval(12 * 3600))) / 3600
        var result: [Prayer: Date] = [:]
        for prayer in Prayer.allCases {
            guard let value = hours[prayer] else { continue }
            // لا لفّ حول منتصف الليل: عشاء 25:00 يعني 1:00 فجر الغد، لا فجر اليوم.
            let localHours = value + tzOffset - longitude / 15
            // Manual adjustment shifts the five prayers only — sunrise is
            // an astronomical marker, not a prayer, and stays put.
            let methodAdj = Double(method.minuteAdjustments[prayer] ?? 0) * 60
            let adj = prayer == .sunrise ? methodAdj
                : Double(minuteAdjustment) * 60 + methodAdj
            // localHours is a WALL time: build it from calendar
            // components, not by adding an absolute interval to
            // midnight (that shifted every prayer an hour on DST
            // transition days in London/Berlin/New York).
            let totalSeconds = localHours * 3600 + adj
            let dayOffset = Int(floor(totalSeconds / 86400))
            let secondOfDay = totalSeconds - Double(dayOffset) * 86400
            let dayStart = cal.date(byAdding: .day, value: dayOffset,
                                    to: startOfDay) ?? startOfDay
            let raw = cal.date(bySettingHour: Int(secondOfDay) / 3600,
                               minute: (Int(secondOfDay) % 3600) / 60,
                               second: Int(secondOfDay) % 60,
                               of: dayStart)
                ?? dayStart.addingTimeInterval(secondOfDay)
            // Adhan must never fire before its astronomical time:
            // prayers ceil to the minute, sunrise (end of Fajr) floors.
            result[prayer] = prayer == .sunrise ? flooredToMinute(raw)
                                                : ceiledToMinute(raw)
        }

        return DayPrayerTimes(date: startOfDay, times: result)
    }

    /// الصلاة القادمة والسابقة بالنسبة للحظة معينة.
    func nextAndPrevious(at now: Date) -> (next: (Prayer, Date), previous: (Prayer, Date)?) {
        let today = times(on: now)
        for (prayer, time) in today.ordered where prayer.isPrayer && time > now {
            if let previous = today.ordered.last(where: { $0.prayer.isPrayer && $0.time <= now }) {
                return ((prayer, time), previous)
            }
            // Before Fajr: previous is yesterday's Isha (city zone),
            // never an invented "an hour ago".
            var cityCal = Calendar(identifier: .gregorian)
            cityCal.timeZone = timeZone
            let yesterday = cityCal.date(byAdding: .day, value: -1, to: now) ?? now
            return ((prayer, time), (.isha, times(on: yesterday).time(for: .isha)))
        }
        // بعد العشاء: القادمة فجر الغد — "الغد" بتوقيت المدينة المختارة.
        var cityCal = Calendar(identifier: .gregorian)
        cityCal.timeZone = timeZone
        let tomorrow = cityCal.date(byAdding: .day, value: 1, to: now) ?? now
        let tomorrowTimes = times(on: tomorrow)
        return ((.fajr, tomorrowTimes.time(for: .fajr)), (.isha, today.time(for: .isha)))
    }

    // MARK: - اتجاه القبلة

    static let kaabaLatitude = 21.4225
    static let kaabaLongitude = 39.8262

    /// اتجاه القبلة بالدرجات من الشمال الحقيقي.
    var qiblaBearing: Double {
        let lat = rad(latitude)
        let kaabaLat = rad(Self.kaabaLatitude)
        let deltaLon = rad(Self.kaabaLongitude - longitude)
        let y = sin(deltaLon)
        let x = cos(lat) * tan(kaabaLat) - sin(lat) * cos(deltaLon)
        return fixAngle(deg(atan2(y, x)))
    }

    /// المسافة إلى الكعبة بالكيلومتر.
    var distanceToKaabaKm: Double {
        let earthRadius = 6371.0
        let dLat = rad(Self.kaabaLatitude - latitude)
        let dLon = rad(Self.kaabaLongitude - longitude)
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(rad(latitude)) * cos(rad(Self.kaabaLatitude)) * sin(dLon / 2) * sin(dLon / 2)
        return earthRadius * 2 * atan2(sqrt(a), sqrt(1 - a))
    }

    // MARK: - معادلات الشمس

    private func julianDate(year: Int, month: Int, day: Int) -> Double {
        var y = year
        var m = month
        if m <= 2 { y -= 1; m += 12 }
        let a = y / 100
        let b = 2 - a + a / 4
        return Double(Int(365.25 * Double(y + 4716)))
            + Double(Int(30.6001 * Double(m + 1)))
            + Double(day + b) - 1524.5
    }

    private func sunPosition(julianDay: Double) -> (declination: Double, equationOfTime: Double) {
        let d = julianDay - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * d)
        let q = fixAngle(280.459 + 0.98564736 * d)
        let l = fixAngle(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g))
        let e = 23.439 - 0.00000036 * d
        let rightAscension = fixHour(datan2(dcos(e) * dsin(l), dcos(l)) / 15)
        let declination = dasin(dsin(e) * dsin(l))
        let equationOfTime = q / 15 - rightAscension
        return (declination, equationOfTime)
    }

    private func midDay(portion: Double, jDate: Double) -> Double {
        fixHour(12 - sunPosition(julianDay: jDate + portion).equationOfTime)
    }

    private func angleTime(angle: Double, portion: Double, jDate: Double, counterClockwise: Bool, latitude: Double) -> Double? {
        let declination = sunPosition(julianDay: jDate + portion).declination
        let noon = midDay(portion: portion, jDate: jDate)
        let cosH = (-dsin(angle) - dsin(declination) * dsin(latitude))
            / (dcos(declination) * dcos(latitude))
        guard cosH >= -1, cosH <= 1 else { return nil }
        let hourAngle = dacos(cosH) / 15
        return counterClockwise ? noon - hourAngle : noon + hourAngle
    }

    private func asrTime(portion: Double, jDate: Double, latitude: Double) -> Double? {
        let declination = sunPosition(julianDay: jDate + portion).declination
        let angle = -darccot(madhab.shadowFactor + dtan(abs(latitude - declination)))
        return angleTime(angle: angle, portion: portion, jDate: jDate, counterClockwise: false, latitude: latitude)
    }

    private func applyHighLatitudeAdjustment(_ hours: inout [Prayer: Double]) {
        guard let sunrise = hours[.sunrise], let maghrib = hours[.maghrib] else { return }
        let nightDuration = fixHour(sunrise - maghrib)

        if hours[.fajr] == nil || fixHour(sunrise - (hours[.fajr] ?? sunrise)) > nightDuration {
            hours[.fajr] = sunrise - (method.fajrAngle / 60) * nightDuration
        }
        if method.ishaAngle != nil {
            let ishaAngle = method.ishaAngle ?? 17
            if hours[.isha] == nil || fixHour((hours[.isha] ?? maghrib) - maghrib) > nightDuration {
                hours[.isha] = maghrib + (ishaAngle / 60) * nightDuration
            }
        }
    }

    private func ceiledToMinute(_ date: Date) -> Date {
        let seconds = date.timeIntervalSince1970
        return Date(timeIntervalSince1970: (seconds / 60).rounded(.up) * 60)
    }
    private func flooredToMinute(_ date: Date) -> Date {
        let seconds = date.timeIntervalSince1970
        return Date(timeIntervalSince1970: (seconds / 60).rounded(.down) * 60)
    }

    // MARK: - دوال رياضية بالدرجات

    private func rad(_ degrees: Double) -> Double { degrees * .pi / 180 }
    private func deg(_ radians: Double) -> Double { radians * 180 / .pi }
    private func dsin(_ d: Double) -> Double { sin(rad(d)) }
    private func dcos(_ d: Double) -> Double { cos(rad(d)) }
    private func dtan(_ d: Double) -> Double { tan(rad(d)) }
    private func dasin(_ x: Double) -> Double { deg(asin(x)) }
    private func dacos(_ x: Double) -> Double { deg(acos(x)) }
    private func datan2(_ y: Double, _ x: Double) -> Double { deg(atan2(y, x)) }
    private func darccot(_ x: Double) -> Double { deg(atan(1 / x)) }
    private func fixAngle(_ a: Double) -> Double { a - 360 * floor(a / 360) }
    private func fixHour(_ a: Double) -> Double { a - 24 * floor(a / 24) }
}
