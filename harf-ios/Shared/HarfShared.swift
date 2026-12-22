import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Themes

struct HarfTheme: Identifiable {
    let id: String
    let name: String
    let background: String   // hex
    let key: String
    let keyText: String
    let specialKey: String
    let accent: String
    let cornerRadius: CGFloat
    let isDark: Bool
}

enum HarfThemes {
    static let all: [HarfTheme] = [
        HarfTheme(id: "blackGold", name: "أسود وذهبي", background: "0A0A0C", key: "1C1C22", keyText: "F5D67B", specialKey: "2A2110", accent: "D4AF37", cornerRadius: 10, isDark: true),
        HarfTheme(id: "glass", name: "زجاجي", background: "1A2433", key: "FFFFFF", keyText: "10233B", specialKey: "D7E6F5", accent: "4DA3FF", cornerRadius: 14, isDark: true),
        HarfTheme(id: "light", name: "فاتح", background: "D1D5DB", key: "FFFFFF", keyText: "111827", specialKey: "9CA3AF", accent: "2563EB", cornerRadius: 8, isDark: false),
        HarfTheme(id: "dark", name: "داكن", background: "000000", key: "2C2C2E", keyText: "FFFFFF", specialKey: "48484A", accent: "0A84FF", cornerRadius: 8, isDark: true),
        HarfTheme(id: "burgundy", name: "عنابي", background: "2B0A14", key: "4A1224", keyText: "FBE7EE", specialKey: "641A33", accent: "E8B4C4", cornerRadius: 12, isDark: true),
        HarfTheme(id: "emerald", name: "زمردي", background: "06231B", key: "0E3D2E", keyText: "D9F5E7", specialKey: "14532D", accent: "34D399", cornerRadius: 12, isDark: true),
        HarfTheme(id: "ocean", name: "محيطي", background: "062A3A", key: "0B4258", keyText: "E0F2FE", specialKey: "0E5A78", accent: "38BDF8", cornerRadius: 12, isDark: true),
        HarfTheme(id: "sunset", name: "غروب", background: "33141F", key: "57253A", keyText: "FFE8D6", specialKey: "7A3349", accent: "FB923C", cornerRadius: 14, isDark: true),
        HarfTheme(id: "lavender", name: "لافندر", background: "221A38", key: "372C5C", keyText: "EDE9FE", specialKey: "4C3D7A", accent: "A78BFA", cornerRadius: 14, isDark: true),
        HarfTheme(id: "coffee", name: "قهوة", background: "211712", key: "3A2A20", keyText: "F5E6D3", specialKey: "52402F", accent: "D9A05B", cornerRadius: 10, isDark: true),
        HarfTheme(id: "rose", name: "وردي", background: "FCE7F3", key: "FFFFFF", keyText: "831843", specialKey: "F9A8D4", accent: "EC4899", cornerRadius: 16, isDark: false),
        HarfTheme(id: "sand", name: "رملي", background: "EDE0C8", key: "FFF8EA", keyText: "5B4632", specialKey: "DCC49A", accent: "B45309", cornerRadius: 12, isDark: false),
        HarfTheme(id: "midnight", name: "ليلي", background: "0B1026", key: "1B2347", keyText: "E0E7FF", specialKey: "27336B", accent: "818CF8", cornerRadius: 12, isDark: true),
        HarfTheme(id: "crimson", name: "قرمزي", background: "26060B", key: "47101C", keyText: "FFE4E6", specialKey: "63182A", accent: "FB7185", cornerRadius: 10, isDark: true),
    ]
    static func theme(id: String) -> HarfTheme {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}

// MARK: - Settings (App Group with fallback)

enum HarfSettings {
    static var defaults: UserDefaults {
        UserDefaults(suiteName: "group.com.dx.harf") ?? .standard
    }
    static var themeId: String {
        get { defaults.string(forKey: "themeId") ?? "blackGold" }
        set { defaults.set(newValue, forKey: "themeId") }
    }
    static var numberRow: Bool {
        get { defaults.object(forKey: "numberRow") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "numberRow") }
    }
    static var sound: Bool {
        get { defaults.object(forKey: "sound") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "sound") }
    }
    static var haptics: Bool {
        get { defaults.object(forKey: "haptics") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "haptics") }
    }
    static var franco: Bool {
        get { defaults.object(forKey: "franco") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "franco") }
    }
    static var fontChoice: String {
        get { defaults.string(forKey: "fontChoice") ?? "rounded" }
        set { defaults.set(newValue, forKey: "fontChoice") }
    }
    static var shortcuts: [(code: String, text: String)] {
        get {
            if let data = defaults.data(forKey: "shortcuts"),
               let dict = try? JSONDecoder().decode([String: String].self, from: data) {
                return dict.sorted(by: { $0.key < $1.key }).map { (code: $0.key, text: $0.value) }
            }
            return [("/سلام", "السلام عليكم ورحمة الله وبركاته"),
                    ("/شكرا", "شكرًا جزيلًا لك"),
                    ("/تمام", "تمام، اتفقنا 👍")]
        }
        set {
            let dict = Dictionary(uniqueKeysWithValues: newValue.map { ($0.code, $0.text) })
            if let data = try? JSONEncoder().encode(dict) {
                defaults.set(data, forKey: "shortcuts")
            }
        }
    }
    static var learnedWords: [String] {
        get { defaults.stringArray(forKey: "learnedWords") ?? [] }
        set { defaults.set(Array(newValue.suffix(300)), forKey: "learnedWords") }
    }
    static func learn(word: String) {
        let w = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard w.count >= 2 else { return }
        var words = learnedWords
        words.removeAll(where: { $0 == w })
        words.append(w)
        learnedWords = words
    }
}

// MARK: - Suggestions

enum HarfDictionary {
    static let arabic: [String] = [
        "السلام", "عليكم", "مرحبا", "شكرا", "تمام", "إن شاء الله", "الحمد لله", "ما شاء الله",
        "صباح", "الخير", "مساء", "النور", "كيف", "حالك", "أنا", "أنت", "هو", "هي", "نحن",
        "اليوم", "غدا", "أمس", "الآن", "بعد", "قبل", "عند", "مع", "إلى", "من", "في", "على",
        "هذا", "هذه", "ذلك", "كل", "بعض", "أيضا", "جدا", "كثيرا", "قليلا", "دائما", "أبدا",
        "ممكن", "لازم", "عايز", "عاوز", "محتاج", "عندي", "عندك", "فيه", "مفيش", "كده", "كدا",
        "يلا", "طيب", "حاضر", "أكيد", "طبعا", "يمكن", "خلاص", "بس", "لسه", "لسا", "دلوقتي",
        "حبيبي", "صديقي", "أخي", "أختي", "الله", "يحفظك", "يبارك", "فيك", "مبروك", "بالتوفيق",
        "سعيد", "جميل", "رائع", "ممتاز", "جيد", "سيئ", "كبير", "صغير", "جديد", "قديم",
        "العمل", "المدرسة", "الجامعة", "البيت", "السيارة", "الهاتف", "الوقت", "الساعة",
        "أحب", "أريد", "أعرف", "أفهم", "أعتقد", "أتمنى", "أرجو", "آسف", "عفوا", "لو سمحت",
        "من فضلك", "بارك الله فيك", "جزاك الله خيرا", "تصبح على خير", "أهلا وسهلا", "مع السلامة",
        "إزيك", "عامل إيه", "أخبارك إيه", "وحشتني", "ربنا يخليك", "تسلم", "منور", "يا غالي",
    ]
    static let english: [String] = [
        "the", "and", "you", "that", "was", "for", "are", "with", "his", "they", "this",
        "have", "from", "one", "had", "word", "but", "not", "what", "all", "were", "when",
        "your", "can", "said", "there", "use", "each", "which", "she", "how", "their",
        "will", "other", "about", "out", "many", "then", "them", "these", "some", "her",
        "would", "make", "like", "him", "into", "time", "has", "look", "two", "more",
        "write", "see", "number", "way", "could", "people", "than", "first", "water",
        "been", "call", "who", "now", "find", "long", "down", "day", "did", "get",
        "come", "made", "may", "part", "hello", "thanks", "please", "sorry", "yes",
        "okay", "great", "good", "morning", "night", "love", "happy", "welcome", "sure",
        "tomorrow", "today", "yesterday", "because", "really", "very", "much", "just",
        "know", "think", "want", "need", "going", "right", "well", "back", "still",
    ]
    static func suggestions(for prefix: String, arabic: Bool) -> [String] {
        guard !prefix.isEmpty else { return [] }
        let learned = HarfSettings.learnedWords.reversed().filter {
            $0.lowercased().hasPrefix(prefix.lowercased()) && $0.lowercased() != prefix.lowercased()
        }
        let base = (arabic ? Self.arabic : Self.english).filter {
            $0.lowercased().hasPrefix(prefix.lowercased()) && $0.lowercased() != prefix.lowercased()
        }
        var seen = Set<String>()
        var result: [String] = []
        for w in Array(learned) + base {
            if seen.insert(w).inserted { result.append(w) }
            if result.count == 3 { break }
        }
        return result
    }
}

// MARK: - Franco (Arabizi -> Arabic)

enum FrancoConverter {
    static func convert(_ word: String) -> String {
        let digraphs: [(String, String)] = [
            ("sh", "ش"), ("ch", "تش"), ("kh", "خ"), ("th", "ث"), ("dh", "ذ"),
            ("gh", "غ"), ("aa", "ا"), ("ee", "ي"), ("oo", "و"),
        ]
        let singles: [Character: String] = [
            "a": "ا", "b": "ب", "t": "ت", "j": "ج", "h": "ح", "d": "د", "r": "ر",
            "z": "ز", "s": "س", "f": "ف", "q": "ق", "k": "ك", "l": "ل", "m": "م",
            "n": "ن", "w": "و", "y": "ي", "p": "ب", "v": "ف", "g": "ج", "e": "ي",
            "i": "ي", "o": "و", "u": "و", "c": "ك", "x": "كس",
            "2": "ء", "3": "ع", "5": "خ", "7": "ح", "8": "غ", "9": "ص",
        ]
        var result = ""
        let chars = Array(word.lowercased())
        var i = 0
        while i < chars.count {
            if i + 1 < chars.count {
                let pair = String(chars[i]) + String(chars[i + 1])
                if let match = digraphs.first(where: { $0.0 == pair }) {
                    result += match.1
                    i += 2
                    continue
                }
            }
            if let mapped = singles[chars[i]] {
                result += mapped
            } else {
                result.append(chars[i])
            }
            i += 1
        }
        return result
    }
}

// MARK: - Inline calculator

enum HarfCalculator {
    static func evaluate(_ expression: String) -> String? {
        let cleaned = expression
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: " ", with: "")
        guard cleaned.count >= 3,
              cleaned.contains(where: { "+-*/".contains($0) }) else { return nil }
        var parser = Parser(chars: Array(cleaned))
        guard let value = parser.parseExpression(), parser.atEnd, value.isFinite else { return nil }
        if value == value.rounded() && abs(value) < 1e15 {
            return String(Int(value))
        }
        var text = String(format: "%.6f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    private struct Parser {
        let chars: [Character]
        var index = 0
        var atEnd: Bool { index >= chars.count }
        mutating func parseExpression() -> Double? {
            guard var value = parseTerm() else { return nil }
            while index < chars.count && (chars[index] == "+" || chars[index] == "-") {
                let op = chars[index]; index += 1
                guard let rhs = parseTerm() else { return nil }
                value = op == "+" ? value + rhs : value - rhs
            }
            return value
        }
        mutating func parseTerm() -> Double? {
            guard var value = parseFactor() else { return nil }
            while index < chars.count && (chars[index] == "*" || chars[index] == "/") {
                let op = chars[index]; index += 1
                guard let rhs = parseFactor() else { return nil }
                if op == "/" && rhs == 0 { return nil }
                value = op == "*" ? value * rhs : value / rhs
            }
            return value
        }
        mutating func parseFactor() -> Double? {
            if index < chars.count && chars[index] == "-" {
                index += 1
                guard let v = parseFactor() else { return nil }
                return -v
            }
            if index < chars.count && chars[index] == "(" {
                index += 1
                guard let v = parseExpression(),
                      index < chars.count && chars[index] == ")" else { return nil }
                index += 1
                return v
            }
            var number = ""
            var seenDot = false
            while index < chars.count && (chars[index].isNumber || chars[index] == ".") {
                if chars[index] == "." {
                    if seenDot { return nil }
                    seenDot = true
                }
                number.append(chars[index])
                index += 1
            }
            guard !number.isEmpty else { return nil }
            return Double(number)
        }
    }
}

#if canImport(UIKit)
extension UIColor {
    convenience init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255,
                  green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255,
                  alpha: 1)
    }
}
#endif
