import SwiftUI
import UIKit

struct AdhkarView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme
    @State private var category: AdhkarCategory = .morning
    @State private var remaining: [String: Int] = [:]
    @State private var loadedKey: String?
    @State private var showReset = false

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }
    private var items: [Dhikr] { AdhkarData.items(for: category) }

    private var doneCount: Int {
        items.filter { (remaining[$0.id] ?? $0.count) == 0 }.count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 14, pinnedViews: []) {
                PageHeader(title: lang.tr("الأذكار"),
                           subtitle: lang.tr("مختارات من «حصن المسلم». اضغط على عدّاد الذكر مع كل مرة تقوله."),
                           theme: theme)
                    .padding(.top, 12)

                categoryPicker
                progressCard

                ForEach(items) { dhikr in
                    dhikrCard(dhikr)
                }

                Button(role: .destructive) {
                    showReset = true
                } label: {
                    Label(lang.tr("إعادة الأذكار من البداية"), systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .lightGlass(radius: 20)
                }
                .buttonStyle(PressAnimationStyle())
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 118)
        }
        .onAppear { loadProgress() }
        .onChange(of: category) { _, _ in loadProgress() }
        .confirmationDialog(lang.tr("إعادة الأذكار من البداية"),
                            isPresented: $showReset, titleVisibility: .visible) {
            Button(lang.tr("تصفير"), role: .destructive) { resetProgress() }
            Button(lang.tr("إلغاء"), role: .cancel) {}
        }
    }

    private var categoryPicker: some View {
        HStack(spacing: 4) {
            ForEach(AdhkarCategory.allCases) { cat in
                Button {
                    haptic()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        category = cat
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: cat.systemImage)
                            .font(.body.weight(.semibold))
                        Text(lang.tr(cat.title))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(category == cat ? Color.black.opacity(0.78) : Color.primary.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background {
                        if category == cat {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(LinearGradient(colors: [theme.gold, theme.accent],
                                                     startPoint: .top, endPoint: .bottom))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressAnimationStyle())
            }
        }
        .padding(5)
        .glassSurface(radius: 24, interactive: true)
    }

    private var progressCard: some View {
        let total = max(items.count, 1)
        let fraction = Double(doneCount) / Double(total)
        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.10), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(LinearGradient(colors: [theme.accent, theme.gold],
                                           startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(fraction * 100))%")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 3) {
                Text(lang.tr(category.title))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(doneCount == items.count
                     ? lang.tr("أتممت") + " — " + lang.tr("بارك الله فيك، وجعلها في ميزان حسناتك.")
                     : lang.tr("أنجزت") + " \(doneCount) " + lang.tr("من") + " \(items.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .glassSurface(radius: 26, tint: theme.accent)
    }

    private func dhikrCard(_ dhikr: Dhikr) -> some View {
        let left = remaining[dhikr.id] ?? dhikr.count
        let finished = left == 0
        return VStack(alignment: .leading, spacing: 12) {
            Text(dhikr.text)
                .font(.system(size: settings.adhkarFontSize, design: settings.fontChoice.design))
                .lineSpacing(9)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let virtue = dhikr.virtue {
                Text(virtue)
                    .font(.caption)
                    .foregroundStyle(theme.gold)
            }

            HStack(spacing: 10) {
                ShareLink(item: dhikr.text) {
                    Label(lang.tr("مشاركة"), systemImage: "square.and.arrow.up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .lightGlass(radius: 999)
                }
                .buttonStyle(PressAnimationStyle())

                Spacer()

                Text(lang.tr("يُقال") + " \(dhikr.count) " + lang.tr("مرات"))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    tap(dhikr)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: finished ? "checkmark.circle.fill" : "hand.tap.fill")
                        Text(finished ? lang.tr("اكتمل الذكر") : "\(left)")
                            .monospacedDigit()
                    }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(finished ? Color.black.opacity(0.75) : Color.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background {
                        Capsule().fill(finished
                                       ? AnyShapeStyle(LinearGradient(colors: [theme.gold, theme.accent],
                                                                      startPoint: .top, endPoint: .bottom))
                                       : AnyShapeStyle(theme.accent.opacity(0.18)))
                    }
                    .overlay {
                        Capsule().stroke(theme.accent.opacity(0.35), lineWidth: 1)
                    }
                }
                .buttonStyle(PressAnimationStyle())
                .disabled(finished)
            }
        }
        .padding(18)
        .lightGlass(radius: 26)
        .opacity(finished ? 0.72 : 1)
    }

    // MARK: - التقدم اليومي (نفس مفاتيح الإصدارات السابقة)

    private var storageKey: String {
        let day = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        return "zain.adhkar.\(category.rawValue).\(Int(day))"
    }

    private func loadProgress() {
        guard loadedKey != storageKey else { return }
        loadedKey = storageKey
        cleanupOldKeys()
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([String: Int].self, from: data) {
            remaining = saved
        } else {
            remaining = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0.count) })
        }
    }

    private func cleanupOldKeys() {
        let defaults = UserDefaults.standard
        let todaySuffix = ".\(Int(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970))"
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix("zain.adhkar.") && !key.hasSuffix(todaySuffix) {
            defaults.removeObject(forKey: key)
        }
    }

    private func saveProgress() {
        if let data = try? JSONEncoder().encode(remaining) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func resetProgress() {
        withAnimation(.snappy) {
            remaining = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0.count) })
        }
        saveProgress()
    }

    private func tap(_ dhikr: Dhikr) {
        let left = remaining[dhikr.id] ?? dhikr.count
        guard left > 0 else { return }
        withAnimation(.snappy) {
            remaining[dhikr.id] = left - 1
        }
        saveProgress()
        if left - 1 == 0 {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            haptic(.light)
        }
    }
}
