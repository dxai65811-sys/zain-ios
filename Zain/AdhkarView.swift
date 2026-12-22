import SwiftUI
import UIKit

struct AdhkarView: View {
    @EnvironmentObject private var settings: AppSettings
    @Binding var category: AdhkarCategory

    /// المتبقي من كل ذكر (بمعرّفه)، محفوظ ليوم واحد لكل فئة.
    @State private var remaining: [String: Int] = [:]

    private var items: [Dhikr] { AdhkarData.items(for: category) }

    private var totalCount: Int { items.reduce(0) { $0 + $1.count } }
    private var doneCount: Int {
        items.reduce(0) { $0 + ($1.count - (remaining[$1.id] ?? $1.count)) }
    }
    private var progress: Double {
        totalCount > 0 ? Double(doneCount) / Double(totalCount) : 0
    }
    private var isComplete: Bool { doneCount >= totalCount && totalCount > 0 }

    var body: some View {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 16) {
                    header
                    categoryPicker
                    progressCard

                    if isComplete {
                        completionCard
                    }

                    ForEach(items) { dhikr in
                        dhikrCard(dhikr)
                    }

                    Text(settings.language.tr("مختارات من «حصن المسلم». اضغط على عدّاد الذكر مع كل مرة تقوله."))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 132)
            }
        .onAppear { loadProgress() }
        .onChange(of: category) { _, _ in loadProgress() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(settings.language.tr(category.title))
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text(settings.language.tr("تقبّل الله منّا ومنكم صالح الأعمال"))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            ZStack {
                Circle().stroke(Color.white.opacity(0.2), lineWidth: 5)
                Circle().trim(from: 0, to: progress)
                    .stroke(settings.theme.gold, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.snappy, value: progress)
                Text("\(Int(progress * 100))٪")
                    .font(.caption.bold()).monospacedDigit().foregroundStyle(.white)
            }
            .frame(width: 58, height: 58)
            Button {
                resetProgress()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(12)
            }
            .buttonStyle(PressAnimationStyle())
            .lightGlassCard(theme: settings.theme, cornerRadius: 999)
            .accessibilityLabel(settings.language.tr("إعادة الأذكار من البداية"))
        }
        .padding(.top, 10)
    }

    private var categoryPicker: some View {
        HStack(spacing: 10) {
            ForEach(AdhkarCategory.allCases) { item in
                Button {
                    withAnimation(.snappy) { category = item }
                } label: {
                    Label(settings.language.tr(item.title), systemImage: item.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(category == item ? .black.opacity(0.8) : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            category == item ? settings.theme.gold : Color.clear,
                            in: Capsule()
                        )
                }
                .buttonStyle(PressAnimationStyle())
                .lightGlassCard(theme: settings.theme, cornerRadius: 999)
            }
        }
    }

    private var progressCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text(settings.language.tr("أنجزت") + " \(doneCount) " + settings.language.tr("من") + " \(totalCount)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int(progress * 100))٪")
                    .font(.subheadline.bold())
                    .foregroundStyle(settings.theme.gold)
                    .monospacedDigit()
            }
            ProgressView(value: progress)
                .tint(settings.theme.gold)
                .scaleEffect(x: 1, y: 1.6, anchor: .center)
        }
        .padding(16)
        .lightGlassCard(theme: settings.theme, cornerRadius: 22)
    }

    private var completionCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(settings.theme.gold)
            Text(settings.language.tr("أتممت") + " " + settings.language.tr(category.title) + " 🌿")
                .font(.headline)
                .foregroundStyle(.white)
            Text(settings.language.tr("بارك الله فيك، وجعلها في ميزان حسناتك."))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .lightGlassCard(theme: settings.theme, cornerRadius: 24)
    }

    private func dhikrCard(_ dhikr: Dhikr) -> some View {
        let left = remaining[dhikr.id] ?? dhikr.count
        let finished = left <= 0

        return VStack(alignment: .leading, spacing: 14) {
            Text(dhikr.text)
                .font(.system(size: settings.adhkarFontSize, weight: .regular, design: .serif))
                .lineSpacing(10)
                .foregroundStyle(.white.opacity(finished ? 0.55 : 1))
                .frame(maxWidth: .infinity, alignment: .leading)

            if let virtue = dhikr.virtue {
                Label(virtue, systemImage: "sparkles")
                    .font(.caption)
                    .foregroundStyle(settings.theme.gold.opacity(0.95))
            }

            HStack {
                ShareLink(item: dhikr.text) {
                    Label(settings.language.tr("مشاركة"), systemImage: "square.and.arrow.up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer()

                if dhikr.count > 1 {
                    Text(settings.language.tr("يُقال") + " \(dhikr.count) " + settings.language.tr("مرات"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }

                Button {
                    tap(dhikr)
                } label: {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.25), lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: dhikr.count > 0 ? Double(dhikr.count - left) / Double(dhikr.count) : 1)
                            .stroke(settings.theme.gold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        if finished {
                            Image(systemName: "checkmark")
                                .font(.headline.bold())
                                .foregroundStyle(settings.theme.gold)
                        } else {
                            Text("\(left)")
                                .font(.headline.bold())
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 56, height: 56)
                }
                .buttonStyle(PressAnimationStyle())
                .lightGlassCard(theme: settings.theme, cornerRadius: 999)
                .accessibilityLabel(finished ? settings.language.tr("اكتمل الذكر") : settings.language.tr("المتبقي") + " \(left)")
            }
        }
        .padding(18)
        .lightGlassCard(theme: settings.theme, cornerRadius: 30)
        .overlay(alignment: .top) {
            Capsule().fill(settings.theme.gold.opacity(finished ? 0.25 : 0.85))
                .frame(width: 54, height: 4).offset(y: 8)
        }
        .opacity(finished ? 0.75 : 1)
    }

    // MARK: - التقدم اليومي

    private var storageKey: String {
        let day = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        return "zain.adhkar.\(category.rawValue).\(Int(day))"
    }

    @State private var loadedKey: String?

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

    /// حذف مفاتيح الأيام السابقة حتى لا تتراكم بلا حد.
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
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
