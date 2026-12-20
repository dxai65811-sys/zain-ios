import SwiftUI
import UIKit

// MARK: - الأنماط

enum CalcMode: String, CaseIterable, Identifiable {
    case afterDiscount
    case beforeDiscount
    case percent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .afterDiscount: return "بعد الخصم"
        case .beforeDiscount: return "قبل الخصم"
        case .percent: return "نسبة الخصم"
        }
    }

    var icon: String {
        switch self {
        case .afterDiscount: return "tag.fill"
        case .beforeDiscount: return "arrow.uturn.backward"
        case .percent: return "percent"
        }
    }
}

enum HasmTheme: String, CaseIterable, Identifiable {
    case blackGold
    case emerald
    case midnight
    case burgundy

    var id: String { rawValue }

    var name: String {
        switch self {
        case .blackGold: return "أسود وذهبي"
        case .emerald: return "زمردي"
        case .midnight: return "ليلي"
        case .burgundy: return "عنابي"
        }
    }

    var accent: Color {
        switch self {
        case .blackGold: return Color(red: 0.92, green: 0.74, blue: 0.36)
        case .emerald: return Color(red: 0.16, green: 0.72, blue: 0.55)
        case .midnight: return Color(red: 0.45, green: 0.55, blue: 1.0)
        case .burgundy: return Color(red: 0.85, green: 0.40, blue: 0.50)
        }
    }

    func gradient(dark: Bool) -> [Color] {
        if !dark {
            switch self {
            case .blackGold:
                return [Color(red: 0.99, green: 0.96, blue: 0.88),
                        Color(red: 0.96, green: 0.89, blue: 0.72),
                        Color(red: 1.0, green: 0.98, blue: 0.94)]
            case .emerald:
                return [Color(red: 0.90, green: 0.98, blue: 0.94),
                        Color(red: 0.78, green: 0.94, blue: 0.88),
                        Color(red: 0.95, green: 1.0, blue: 0.97)]
            case .midnight:
                return [Color(red: 0.90, green: 0.93, blue: 1.0),
                        Color(red: 0.80, green: 0.86, blue: 1.0),
                        Color(red: 0.96, green: 0.97, blue: 1.0)]
            case .burgundy:
                return [Color(red: 1.0, green: 0.93, blue: 0.94),
                        Color(red: 0.98, green: 0.84, blue: 0.88),
                        Color(red: 1.0, green: 0.97, blue: 0.97)]
            }
        }
        switch self {
        case .blackGold:
            return [Color(red: 0.02, green: 0.02, blue: 0.02),
                    Color(red: 0.11, green: 0.09, blue: 0.04),
                    Color.black]
        case .emerald:
            return [Color(red: 0.02, green: 0.14, blue: 0.12),
                    Color(red: 0.03, green: 0.25, blue: 0.20),
                    Color(red: 0.01, green: 0.08, blue: 0.10)]
        case .midnight:
            return [Color(red: 0.03, green: 0.05, blue: 0.16),
                    Color(red: 0.10, green: 0.10, blue: 0.32),
                    Color(red: 0.02, green: 0.02, blue: 0.08)]
        case .burgundy:
            return [Color(red: 0.16, green: 0.03, blue: 0.08),
                    Color(red: 0.34, green: 0.07, blue: 0.16),
                    Color(red: 0.07, green: 0.01, blue: 0.05)]
        }
    }
}

struct HistoryItem: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var text: String
}

// MARK: - الشاشة الرئيسية

struct ContentView: View {
    @AppStorage("hasm.theme") private var themeRaw = HasmTheme.blackGold.rawValue
    @AppStorage("hasm.appearance") private var appearance = "auto"
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("hasm.currency") private var currency = "ج.م"
    @AppStorage("hasm.history") private var historyJSON = ""

    @State private var mode: CalcMode = .afterDiscount
    @State private var priceText = ""
    @State private var percentText = ""
    @State private var saleText = ""
    @State private var extraEnabled = false
    @State private var extraText = ""
    @State private var vatEnabled = false
    @State private var vatText = "14"
    @State private var copied = false
    @FocusState private var focused: Bool

    private var theme: HasmTheme { HasmTheme(rawValue: themeRaw) ?? .blackGold }
    private var isDark: Bool { colorScheme == .dark }
    private var ink: Color { isDark ? .white : Color(red: 0.13, green: 0.11, blue: 0.07) }
    private let currencies = ["ج.م", "ر.س", "د.إ", "د.ك", "$", "€"]
    private let quickPercents: [Double] = [5, 10, 15, 20, 25, 30, 40, 50, 70]

    var body: some View {
        ZStack {
            LinearGradient(colors: theme.gradient(dark: isDark), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    modePicker
                    inputsCard
                    if mode == .afterDiscount {
                        optionsCard
                    }
                    resultCard
                    historyCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
        .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("تم") { focused = false }
                    .fontWeight(.bold)
            }
        }
    }

    // MARK: - الترويسة

    private var header: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("حسم")
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundStyle(goldGradient)
                Text("HASM")
                    .font(.system(size: 17, weight: .bold, design: .serif))
                    .foregroundStyle(ink.opacity(0.75))
                Spacer()
                Menu {
                    ForEach(currencies, id: \.self) { item in
                        Button(item) { currency = item }
                    }
                } label: {
                    Label(currency, systemImage: "banknote.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            }
            Text("حاسبة الخصم الذكية — اعرف هتدفع كام ووفّرت كام")
                .font(.subheadline)
                .foregroundStyle(ink.opacity(0.7))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 12)
    }

    private var goldGradient: LinearGradient {
        LinearGradient(
            colors: [Color(red: 0.98, green: 0.85, blue: 0.52),
                     Color(red: 0.85, green: 0.64, blue: 0.28),
                     Color(red: 0.98, green: 0.88, blue: 0.60)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    // MARK: - اختيار الحساب

    private var modePicker: some View {
        HStack(spacing: 8) {
            ForEach(CalcMode.allCases) { item in
                Button {
                    withAnimation(.snappy) { mode = item }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: item.icon)
                            .font(.headline)
                        Text(item.title)
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(mode == item ? .black : ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        mode == item ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.ultraThinMaterial),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - الإدخال

    private var inputsCard: some View {
        card {
            switch mode {
            case .afterDiscount:
                field(title: "السعر قبل الخصم", text: $priceText, suffix: currency)
                percentField
            case .beforeDiscount:
                field(title: "السعر بعد الخصم", text: $saleText, suffix: currency)
                percentField
            case .percent:
                field(title: "السعر قبل الخصم", text: $priceText, suffix: currency)
                field(title: "السعر بعد الخصم", text: $saleText, suffix: currency)
            }
        }
    }

    private var percentField: some View {
        VStack(alignment: .leading, spacing: 10) {
            field(title: "نسبة الخصم", text: $percentText, suffix: "٪")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickPercents, id: \.self) { value in
                        Button {
                            percentText = trimmed(value)
                        } label: {
                            Text("\(trimmed(value))٪")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(parse(percentText) == value ? .black : ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    parse(percentText) == value ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.ultraThinMaterial),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Slider(
                value: Binding(
                    get: { min(max(parse(percentText) ?? 0, 0), 95) },
                    set: { percentText = trimmed($0.rounded()) }
                ),
                in: 0...95, step: 1
            )
            .tint(theme.accent)
        }
    }

    private func field(title: String, text: Binding<String>, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink.opacity(0.75))
            HStack {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .focused($focused)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.leading)
                Text(suffix)
                    .font(.headline)
                    .foregroundStyle(theme.accent)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ink.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(ink.opacity(0.14), lineWidth: 1)
            )
        }
    }

    // MARK: - خيارات إضافية

    private var optionsCard: some View {
        card {
            Toggle("خصم إضافي فوق الخصم", isOn: $extraEnabled)
                .tint(theme.accent)
                .foregroundStyle(ink)
            if extraEnabled {
                field(title: "نسبة الخصم الإضافي", text: $extraText, suffix: "٪")
            }

            Divider().overlay(ink.opacity(0.15))

            Toggle("إضافة ضريبة القيمة المضافة", isOn: $vatEnabled)
                .tint(theme.accent)
                .foregroundStyle(ink)
            if vatEnabled {
                field(title: "نسبة الضريبة", text: $vatText, suffix: "٪")
            }
        }
    }

    // MARK: - النتيجة

    private struct Result {
        var headline: String
        var mainValue: String
        var rows: [(String, String)]
        var shareText: String
    }

    private var result: Result? {
        switch mode {
        case .afterDiscount:
            guard let price = parse(priceText), price > 0,
                  let percent = parse(percentText), percent >= 0, percent < 100 else { return nil }
            var final = price * (1 - percent / 100)
            var rows: [(String, String)] = [
                ("السعر قبل الخصم", money(price)),
                ("قيمة الخصم", money(price - final))
            ]
            if extraEnabled, let extra = parse(extraText), extra > 0, extra < 100 {
                let afterExtra = final * (1 - extra / 100)
                rows.append(("خصم إضافي \(trimmed(extra))٪", money(final - afterExtra)))
                final = afterExtra
            }
            rows.append(("السعر بعد الخصم", money(final)))
            var total = final
            if vatEnabled, let vat = parse(vatText), vat > 0 {
                let tax = final * vat / 100
                rows.append(("الضريبة \(trimmed(vat))٪", money(tax)))
                total = final + tax
            }
            let saved = price - final
            let effective = price > 0 ? saved / price * 100 : 0
            rows.append(("إجمالي التوفير", "\(money(saved)) (\(trimmed(effective))٪)"))
            return Result(
                headline: vatEnabled ? "الإجمالي بعد الخصم والضريبة" : "السعر بعد الخصم",
                mainValue: money(total),
                rows: rows,
                shareText: "حسم | Hasm: سعر \(money(price)) بعد خصم \(trimmed(percent))٪ بقى \(money(total)) — وفّرت \(money(saved))"
            )

        case .beforeDiscount:
            guard let sale = parse(saleText), sale > 0,
                  let percent = parse(percentText), percent > 0, percent < 100 else { return nil }
            let original = sale / (1 - percent / 100)
            return Result(
                headline: "السعر قبل الخصم",
                mainValue: money(original),
                rows: [
                    ("السعر بعد الخصم", money(sale)),
                    ("نسبة الخصم", "\(trimmed(percent))٪"),
                    ("قيمة الخصم", money(original - sale))
                ],
                shareText: "حسم | Hasm: سعر \(money(sale)) بعد خصم \(trimmed(percent))٪ كان أصله \(money(original))"
            )

        case .percent:
            guard let price = parse(priceText), price > 0,
                  let sale = parse(saleText), sale >= 0, sale <= price else { return nil }
            let saved = price - sale
            let percent = saved / price * 100
            return Result(
                headline: "نسبة الخصم",
                mainValue: "\(trimmed(percent))٪",
                rows: [
                    ("السعر قبل الخصم", money(price)),
                    ("السعر بعد الخصم", money(sale)),
                    ("قيمة التوفير", money(saved))
                ],
                shareText: "حسم | Hasm: من \(money(price)) إلى \(money(sale)) يعني خصم \(trimmed(percent))٪ وتوفير \(money(saved))"
            )
        }
    }

    private var resultCard: some View {
        card {
            if let result {
                VStack(spacing: 14) {
                    Text(result.headline)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ink.opacity(0.75))

                    Text(result.mainValue)
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .foregroundStyle(goldGradient)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    Divider().overlay(theme.accent.opacity(0.35))

                    ForEach(Array(result.rows.enumerated()), id: \.offset) { _, row in
                        HStack {
                            Text(row.0)
                                .foregroundStyle(ink.opacity(0.75))
                            Spacer()
                            Text(row.1)
                                .fontWeight(.bold)
                                .foregroundStyle(ink)
                        }
                        .font(.subheadline)
                    }

                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = result.shareText
                            copied = true
                        } label: {
                            Label(copied ? "اتنسخ" : "نسخ", systemImage: copied ? "checkmark" : "doc.on.doc.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(theme.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        ShareLink(item: result.shareText) {
                            Label("مشاركة", systemImage: "square.and.arrow.up.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(.ultraThinMaterial, in: Capsule())
                        }

                        Button {
                            saveToHistory(result.shareText)
                        } label: {
                            Label("حفظ", systemImage: "bookmark.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "percent")
                        .font(.largeTitle)
                        .foregroundStyle(theme.accent.opacity(0.8))
                    Text("اكتب الأرقام وهتظهر النتيجة هنا فورًا")
                        .font(.subheadline)
                        .foregroundStyle(ink.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
        }
        .onChange(of: priceText) { _, _ in copied = false }
        .onChange(of: percentText) { _, _ in copied = false }
        .onChange(of: saleText) { _, _ in copied = false }
    }

    // MARK: - السجل والمظهر

    private var history: [HistoryItem] {
        guard let data = historyJSON.data(using: .utf8),
              let items = try? JSONDecoder().decode([HistoryItem].self, from: data) else { return [] }
        return items
    }

    private func saveToHistory(_ text: String) {
        var items = history
        items.insert(HistoryItem(date: Date(), text: text), at: 0)
        items = Array(items.prefix(20))
        if let data = try? JSONEncoder().encode(items) {
            historyJSON = String(decoding: data, as: UTF8.self)
        }
    }

    private var historyCard: some View {
        card {
            HStack {
                Label("آخر الحسابات", systemImage: "clock.arrow.circlepath")
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                Spacer()
                if !history.isEmpty {
                    Button("مسح الكل") { historyJSON = "" }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(ink.opacity(0.7))
                }
            }

            if history.isEmpty {
                Text("لسه مفيش حسابات محفوظة — اضغط «حفظ» بعد أي حساب.")
                    .font(.footnote)
                    .foregroundStyle(ink.opacity(0.6))
            } else {
                ForEach(history) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "tag.fill")
                            .foregroundStyle(theme.accent)
                            .font(.caption)
                            .padding(.top, 3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.text)
                                .font(.footnote)
                                .foregroundStyle(ink.opacity(0.9))
                            Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(ink.opacity(0.5))
                        }
                        Spacer()
                    }
                }
            }

            Divider().overlay(ink.opacity(0.15))

            Text("الوضع الليلي")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink.opacity(0.75))

            Picker("الوضع الليلي", selection: $appearance) {
                Text("حسب النظام").tag("auto")
                Text("فاتح").tag("light")
                Text("داكن").tag("dark")
            }
            .pickerStyle(.segmented)

            Text("مظهر التطبيق")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink.opacity(0.75))

            HStack(spacing: 12) {
                ForEach(HasmTheme.allCases) { item in
                    Button {
                        withAnimation(.snappy) { themeRaw = item.rawValue }
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(colors: item.gradient(dark: true) + [item.accent],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 48, height: 48)
                                if theme == item {
                                    Image(systemName: "checkmark")
                                        .font(.headline.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .overlay(Circle().stroke(theme == item ? theme.accent : ink.opacity(0.25),
                                                     lineWidth: theme == item ? 3 : 1))
                            Text(item.name)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(ink)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - عن التطبيق

    private var aboutCard: some View {
        card {
            VStack(spacing: 6) {
                Image(systemName: "percent")
                    .font(.title3)
                    .foregroundStyle(theme.accent)
                Text("حسم | Hasm — احسب خصمك في ثانية، من غير ما تحتار.")
                    .font(.footnote)
                    .foregroundStyle(ink.opacity(0.8))
                    .multilineTextAlignment(.center)

                Divider().overlay(theme.accent.opacity(0.35))
                    .padding(.vertical, 4)

                Text("الحقوق محفوظة للمبرمج")
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(ink.opacity(0.85))
                Text("علاء عبد السلام")
                    .font(.system(size: 27, weight: .bold, design: .serif))
                    .foregroundStyle(goldGradient)
                    .shadow(color: theme.accent.opacity(0.45), radius: 8, x: 0, y: 2)
                Text("© 2026")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ink.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - أدوات

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(ink.opacity(0.14), lineWidth: 1)
        )
    }

    private func parse(_ text: String) -> Double? {
        let arabicDigits: [Character: Character] = [
            "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
            "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9",
            "٫": ".", "٬": "", ",": "."
        ]
        let cleaned = String(text.map { arabicDigits[$0] ?? $0 })
            .filter { $0.isNumber || $0 == "." }
        return Double(cleaned)
    }

    private func money(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
        formatter.locale = Locale(identifier: "en_US")
        return "\(formatter.string(from: NSNumber(value: value)) ?? trimmed(value)) \(currency)"
    }

    private func trimmed(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.2f", value)
    }
}
