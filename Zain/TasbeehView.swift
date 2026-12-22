import SwiftUI
import UIKit

struct TasbeehView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.colorScheme) private var scheme

    private let phrases = [
        "سُبْحَانَ اللَّهِ",
        "الْحَمْدُ لِلَّهِ",
        "اللَّهُ أَكْبَرُ",
        "لَا إِلَهَ إِلَّا اللَّهُ",
        "أَسْتَغْفِرُ اللَّهَ",
        "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ",
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
        "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"
    ]

    // نفس مفاتيح الإصدارات السابقة — بيانات المستخدم محفوظة عند التحديث.
    @AppStorage("zain.tasbeeh.phraseIndex") private var phraseIndex = 0
    @AppStorage("zain.tasbeeh.count") private var count = 0
    @AppStorage("zain.tasbeeh.rounds") private var rounds = 0
    @AppStorage("zain.tasbeeh.target") private var target = 33
    @AppStorage("zain.tasbeeh.sequence") private var sequenceMode = true
    @AppStorage("zain.tasbeeh.totalToday") private var totalToday = 0
    @AppStorage("zain.tasbeeh.totalDay") private var totalDayStamp = 0
    @State private var showReset = false
    @State private var pulse = false

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }
    private var phrase: String { phrases[phraseIndex % phrases.count] }
    private var progress: Double {
        target > 0 ? min(1, Double(count) / Double(target)) : 0
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                PageHeader(title: lang.tr("السبحة"),
                           subtitle: "«فَاذْكُرُونِي أَذْكُرْكُمْ»",
                           theme: theme)
                    .padding(.top, 12)
                phrasePicker
                counter
                stats
                controls
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 118)
        }
        .onAppear { rolloverDailyTotalIfNeeded() }
        .confirmationDialog(lang.tr("تصفير العدّاد؟"),
                            isPresented: $showReset, titleVisibility: .visible) {
            Button(lang.tr("تصفير"), role: .destructive) { resetCounter() }
            Button(lang.tr("إلغاء"), role: .cancel) {}
        }
    }

    private var phrasePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(phrases.enumerated()), id: \.offset) { index, text in
                    Button {
                        haptic()
                        withAnimation(.snappy) {
                            phraseIndex = index
                            count = 0
                        }
                    } label: {
                        Text(text)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(phraseIndex == index
                                             ? Color.black.opacity(0.78) : Color.primary)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background {
                                if phraseIndex == index {
                                    Capsule().fill(LinearGradient(
                                        colors: [theme.gold, theme.accent],
                                        startPoint: .top, endPoint: .bottom))
                                }
                            }
                            .lightGlass(radius: 999)
                    }
                    .buttonStyle(PressAnimationStyle())
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    private var counter: some View {
        Button {
            tap()
        } label: {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.09), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(LinearGradient(colors: [theme.accent, theme.gold],
                                           startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.snappy, value: progress)

                VStack(spacing: 8) {
                    Text(phrase)
                        .font(.system(size: 25, weight: .semibold, design: .serif))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 34)
                    Text("\(count)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(LinearGradient(colors: [theme.gold, theme.accent],
                                                        startPoint: .top, endPoint: .bottom))
                    Text(target > 0
                         ? lang.tr("الهدف") + " \(target)"
                         : lang.tr("عدّ مفتوح"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 292, height: 292)
            .glassSurface(radius: 146, tint: theme.accent, interactive: true)
            .scaleEffect(pulse ? 0.97 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(lang.tr("اضغط للتسبيح"))
    }

    private var stats: some View {
        HStack(spacing: 12) {
            statCard(value: "\(rounds)", label: lang.tr("الدورات"), icon: "repeat")
            statCard(value: "\(totalToday)", label: lang.tr("مجموع اليوم"), icon: "sum")
            statCard(value: target > 0 ? "\(target)" : lang.tr("مفتوح"),
                     label: lang.tr("الهدف"), icon: "target")
        }
    }

    private func statCard(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(theme.gold)
            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .lightGlass(radius: 22)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                ForEach([33, 99, 100, 500, 0], id: \.self) { value in
                    Button {
                        haptic()
                        withAnimation(.snappy) { target = value }
                    } label: {
                        Text(value == 0 ? lang.tr("مفتوح") : "\(value)")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(target == value
                                             ? Color.black.opacity(0.78) : Color.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background {
                                if target == value {
                                    Capsule().fill(theme.gold)
                                }
                            }
                            .lightGlass(radius: 999)
                    }
                    .buttonStyle(PressAnimationStyle())
                }
            }

            Toggle(isOn: $sequenceMode) {
                Text(lang.tr("التنقل التلقائي بين الأذكار عند إتمام الهدف"))
                    .font(.subheadline)
                    .foregroundStyle(.primary)
            }
            .tint(theme.accent)
            .padding(16)
            .lightGlass(radius: 22)

            Button(role: .destructive) {
                showReset = true
            } label: {
                Label(lang.tr("تصفير العدّاد"), systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .lightGlass(radius: 20)
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private func tap() {
        rolloverDailyTotalIfNeeded()
        haptic(.medium)
        withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) {
            pulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                pulse = false
            }
        }
        count += 1
        totalToday += 1
        if target > 0 && count >= target {
            rounds += 1
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            count = 0
            if sequenceMode {
                phraseIndex = (phraseIndex + 1) % phrases.count
            }
        }
    }

    private func resetCounter() {
        count = 0
        rounds = 0
    }

    private func rolloverDailyTotalIfNeeded() {
        let today = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970)
        if totalDayStamp != today {
            totalDayStamp = today
            totalToday = 0
        }
    }
}
