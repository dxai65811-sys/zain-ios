import Foundation
import SwiftUI

@MainActor
final class NoorStore: ObservableObject {
    @Published var memorized: Set<String> {
        didSet { defaults.set(Array(memorized), forKey: "noor.memorized") }
    }
    @Published var dailyGoal: Int {
        didSet { defaults.set(dailyGoal, forKey: "noor.dailyGoal") }
    }
    @Published var fontSize: Double {
        didSet { defaults.set(fontSize, forKey: "noor.fontSize") }
    }
    /// أيام الحفظ بصيغة yyyy-MM-dd لحساب السلسلة.
    @Published var memorizeDays: Set<String> {
        didSet { defaults.set(Array(memorizeDays), forKey: "noor.days") }
    }
    /// عدد ما حُفظ في كل يوم.
    @Published var dailyCounts: [String: Int] {
        didSet { defaults.set(dailyCounts, forKey: "noor.dailyCounts") }
    }

    private let defaults = UserDefaults.standard

    init() {
        memorized = Set(defaults.stringArray(forKey: "noor.memorized") ?? [])
        let goal = defaults.integer(forKey: "noor.dailyGoal")
        dailyGoal = goal > 0 ? goal : 10
        let font = defaults.double(forKey: "noor.fontSize")
        fontSize = font > 0 ? font : 24
        memorizeDays = Set(defaults.stringArray(forKey: "noor.days") ?? [])
        dailyCounts = defaults.dictionary(forKey: "noor.dailyCounts") as? [String: Int] ?? [:]
    }

    static func key(surah: Int, ayah: Int) -> String { "\(surah):\(ayah)" }

    func isMemorized(surah: Int, ayah: Int) -> Bool {
        memorized.contains(Self.key(surah: surah, ayah: ayah))
    }

    func toggle(surah: Int, ayah: Int) {
        let key = Self.key(surah: surah, ayah: ayah)
        if memorized.contains(key) {
            memorized.remove(key)
        } else {
            markMemorized(key: key)
        }
    }

    func markMemorized(surah: Int, ayah: Int) {
        markMemorized(key: Self.key(surah: surah, ayah: ayah))
    }

    private func markMemorized(key: String) {
        guard !memorized.contains(key) else { return }
        memorized.insert(key)
        let today = Self.dayString(Date())
        memorizeDays.insert(today)
        dailyCounts[today, default: 0] += 1
    }

    func unmark(surah: Int, ayah: Int) {
        memorized.remove(Self.key(surah: surah, ayah: ayah))
    }

    var memorizedCount: Int { memorized.count }
    var progressPercent: Double {
        Double(memorizedCount) / Double(QuranData.totalAyahs) * 100
    }

    func memorizedCount(in surah: Surah) -> Int {
        surah.ayahs.indices.filter { isMemorized(surah: surah.n, ayah: $0 + 1) }.count
    }

    /// خطة اليوم: أول آيات غير محفوظة بالترتيب.
    var todayPlan: [AyahRef] {
        var plan: [AyahRef] = []
        for surah in QuranData.surahs {
            for (index, text) in surah.ayahs.enumerated() {
                if !isMemorized(surah: surah.n, ayah: index + 1) {
                    plan.append(AyahRef(surah: surah.n, ayah: index + 1,
                                        surahName: surah.name, text: text))
                    if plan.count >= dailyGoal { return plan }
                }
            }
        }
        return plan
    }

    var todayDoneCount: Int {
        dailyCounts[Self.dayString(Date())] ?? 0
    }

    var streakDays: Int {
        var streak = 0
        var date = Date()
        // لو لم يحفظ اليوم بعد، ابدأ من أمس حتى لا تنكسر السلسلة ظاهريًا.
        if !memorizeDays.contains(Self.dayString(date)) {
            date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        }
        while memorizeDays.contains(Self.dayString(date)) {
            streak += 1
            guard let previous = Calendar.current.date(byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return streak
    }

    func resetProgress() {
        memorized = []
        memorizeDays = []
        dailyCounts = [:]
    }

    static func dayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
