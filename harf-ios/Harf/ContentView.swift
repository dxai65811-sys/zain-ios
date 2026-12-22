import SwiftUI

@main
struct HarfApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        self.init(red: Double((value >> 16) & 0xFF) / 255,
                  green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }
}

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(GlassModifier())
    }
}

struct GlassModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22))
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.18), lineWidth: 1))
        }
    }
}

struct KeyboardPreview: View {
    let theme: HarfTheme
    private let rows = [["ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه"],
                        ["ش", "س", "ي", "ب", "ل", "ا", "ت", "ن"],
                        ["ذ", "ئ", "ء", "ؤ", "ر", "ى", "ة", "و"]]
    var body: some View {
        VStack(spacing: 4) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key in
                        Text(key)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color(hex: theme.keyText))
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(Color(hex: theme.key),
                                        in: RoundedRectangle(cornerRadius: theme.cornerRadius * 0.7))
                    }
                }
            }
            HStack(spacing: 4) {
                Text("🌐").frame(width: 36, height: 30)
                    .background(Color(hex: theme.specialKey), in: RoundedRectangle(cornerRadius: 8))
                Text("حرف")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: theme.accent))
                    .frame(maxWidth: .infinity)
                    .frame(height: 30)
                    .background(Color(hex: theme.key), in: RoundedRectangle(cornerRadius: 8))
                Text("⏎").frame(width: 44, height: 30)
                    .foregroundStyle(Color(hex: theme.accent))
                    .background(Color(hex: theme.specialKey), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(8)
        .background(Color(hex: theme.background), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ContentView: View {
    @State private var themeId = HarfSettings.themeId
    @State private var numberRow = HarfSettings.numberRow
    @State private var sound = HarfSettings.sound
    @State private var haptics = HarfSettings.haptics
    @State private var franco = HarfSettings.franco
    @State private var fontChoice = HarfSettings.fontChoice
    @State private var shortcuts = HarfSettings.shortcuts.map { ShortcutItem(code: $0.code, text: $0.text) }
    @State private var newCode = ""
    @State private var newText = ""
    @State private var testText = ""

    struct ShortcutItem: Identifiable {
        let id = UUID()
        var code: String
        var text: String
    }

    private var theme: HarfTheme { HarfThemes.theme(id: themeId) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    setupCard
                    themesCard
                    optionsCard
                    shortcutsCard
                    testCard
                    creditCard
                }
                .padding(16)
                .padding(.bottom, 30)
            }
            .background(
                LinearGradient(colors: [Color(hex: "0A0A0C"), Color(hex: "1C1608"), Color(hex: "0A0A0C")],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("حرف")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("حرف")
                .font(.system(size: 52, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(hex: "F5D67B"), Color(hex: "B8860B")],
                                                startPoint: .top, endPoint: .bottom))
            Text("كيبورد عربي ذكي بثيمات فخمة وكتابة بالصوت")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
            KeyboardPreview(theme: theme)
                .padding(.top, 6)
        }
    }

    private var setupCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("تفعيل الكيبورد", systemImage: "keyboard")
                    .font(.headline).foregroundStyle(Color(hex: "F5D67B"))
                stepRow(1, "افتح الإعدادات ← عام ← لوحة المفاتيح ← لوحات المفاتيح")
                stepRow(2, "اضغط «إضافة لوحة مفاتيح جديدة» واختر «حرف»")
                stepRow(3, "اضغط على «حرف» وفعّل «السماح بالوصول الكامل» عشان الصوت والحافظة يشتغلوا")
                stepRow(4, "في أي تطبيق، اضغط مطولًا على 🌐 واختر «حرف»")
            }
        }
    }

    private func stepRow(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.black)
                .frame(width: 22, height: 22)
                .background(Color(hex: "D4AF37"), in: Circle())
            Text(text).font(.subheadline).foregroundStyle(.white.opacity(0.9))
            Spacer()
        }
    }

    private var themesCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("الثيمات", systemImage: "paintpalette")
                    .font(.headline).foregroundStyle(Color(hex: "F5D67B"))
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(HarfThemes.all) { item in
                        Button {
                            themeId = item.id
                            HarfSettings.themeId = item.id
                        } label: {
                            VStack(spacing: 6) {
                                KeyboardPreview(theme: item)
                                HStack(spacing: 4) {
                                    if item.id == themeId {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Color(hex: "D4AF37"))
                                    }
                                    Text(item.name).font(.caption.bold()).foregroundStyle(.white)
                                }
                            }
                            .padding(6)
                            .overlay(RoundedRectangle(cornerRadius: 18)
                                .stroke(item.id == themeId ? Color(hex: "D4AF37") : .white.opacity(0.12),
                                        lineWidth: item.id == themeId ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Picker("خط المفاتيح", selection: $fontChoice) {
                    Text("مستدير").tag("rounded")
                    Text("كلاسيكي").tag("serif")
                    Text("عريض").tag("bold")
                }
                .pickerStyle(.segmented)
                .onChange(of: fontChoice) { _, newValue in HarfSettings.fontChoice = newValue }
            }
        }
    }

    private var optionsCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("الخيارات", systemImage: "slider.horizontal.3")
                    .font(.headline).foregroundStyle(Color(hex: "F5D67B"))
                toggleRow("صف الأرقام", "numbers", $numberRow) { HarfSettings.numberRow = $0 }
                toggleRow("صوت المفاتيح", "speaker.wave.2", $sound) { HarfSettings.sound = $0 }
                toggleRow("اهتزاز عند اللمس", "hand.tap", $haptics) { HarfSettings.haptics = $0 }
                toggleRow("فرانكو (عربي بحروف إنجليزي)", "textformat.abc", $franco) { HarfSettings.franco = $0 }
                Text("اكتب عملية حسابية زي 90×5= وهيظهر الناتج فورًا. واكتب اختصار زي /سلام واضغط مسافة عشان يتمدد.")
                    .font(.caption).foregroundStyle(.white.opacity(0.65))
            }
        }
    }

    private func toggleRow(_ title: String, _ icon: String, _ binding: Binding<Bool>,
                           onChange: @escaping (Bool) -> Void) -> some View {
        HStack {
            Label(title, systemImage: icon).foregroundStyle(.white)
            Spacer()
            Toggle("", isOn: binding)
                .labelsHidden()
                .tint(Color(hex: "D4AF37"))
                .onChange(of: binding.wrappedValue) { _, newValue in onChange(newValue) }
        }
    }

    private var shortcutsCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("الاختصارات النصية", systemImage: "bolt")
                    .font(.headline).foregroundStyle(Color(hex: "F5D67B"))
                ForEach(shortcuts) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.code).font(.subheadline.bold()).foregroundStyle(Color(hex: "F5D67B"))
                            Text(item.text).font(.caption).foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            shortcuts.removeAll(where: { $0.id == item.id })
                            saveShortcuts()
                        } label: {
                            Image(systemName: "trash").foregroundStyle(.red.opacity(0.85))
                        }
                    }
                }
                HStack(spacing: 8) {
                    TextField("الرمز /مثال", text: $newCode)
                        .textFieldStyle(.roundedBorder)
                    TextField("النص الكامل", text: $newText)
                        .textFieldStyle(.roundedBorder)
                    Button("إضافة") {
                        let code = newCode.trimmingCharacters(in: .whitespaces)
                        let text = newText.trimmingCharacters(in: .whitespaces)
                        guard !code.isEmpty, !text.isEmpty else { return }
                        shortcuts.append(ShortcutItem(code: code, text: text))
                        newCode = ""; newText = ""
                        saveShortcuts()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(hex: "D4AF37"))
                }
            }
        }
    }

    private func saveShortcuts() {
        HarfSettings.shortcuts = shortcuts.map { (code: $0.code, text: $0.text) }
    }

    private var testCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("جرّب الكيبورد", systemImage: "pencil.and.scribble")
                    .font(.headline).foregroundStyle(Color(hex: "F5D67B"))
                TextField("اكتب هنا بعد تفعيل حرف…", text: $testText, axis: .vertical)
                    .lineLimit(3...5)
                    .padding(12)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
            }
        }
    }

    private var creditCard: some View {
        VStack(spacing: 4) {
            Text("الحقوق محفوظة للمبرمج")
                .font(.caption).foregroundStyle(.white.opacity(0.6))
            Text("علاء عبد السلام")
                .font(.system(.headline, design: .serif).bold())
                .foregroundStyle(Color(hex: "F5D67B"))
            Text("© 2026").font(.caption2).foregroundStyle(.white.opacity(0.45))
        }
        .padding(.top, 6)
    }
}
