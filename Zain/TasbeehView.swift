import SwiftUI
import UIKit

struct TasbeehView: View {
    @EnvironmentObject private var settings: AppSettings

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

    @AppStorage("zain.tasbeeh.phraseIndex") private var phraseIndex = 0
    @AppStorage("zain.tasbeeh.count") private var count = 0
    @AppStorage("zain.tasbeeh.rounds") private var rounds = 0
    @AppStorage("zain.tasbeeh.target") private var target = 33
    @AppStorage("zain.tasbeeh.sequence") private var sequenceMode = true
    @State private var showResetConfirmation = false
    @AppStorage("zain.tasbeeh.totalToday") private var totalToday = 0
    @AppStorage("zain.tasbeeh.totalDay") private var totalDayStamp = 0

    private var phrase: String { phrases[phraseIndex % phrases.count] }
    private var progress: Double {
        target > 0 ? min(1, Double(count) / Double(target)) : 0
    }

    var body: some View {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header
                    phrasePicker
                    counterButton
                    statsRow
                    controls
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 132)
            }
        .onAppear { rolloverDailyTotalIfNeeded() }
        .confirmationDialog(settings.language.tr("تصفير العدّاد؟"), isPresented: $showResetConfirmation, titleVisibility: .visible) {
            Button(settings.language.tr("تصفير"), role: .destructive) { resetCounter() }
            Button(settings.language.tr("إلغاء"), role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(settings.language.tr("السبحة"))
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            Text("«فَاذْكُرُونِي أَذْكُرْكُمْ»")
                .font(.subheadline)
                .foregroundStyle(settings.theme.gold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }

    private var phrasePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(phrases.enumerated()), id: \.offset) { index, text in
                    Button {
                        withAnimation(.snappy) {
                            phraseIndex = index
                            count = 0
                        }
                    } label: {
                        Text(text)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(phraseIndex == index ? .black.opacity(0.8) : .white)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background(
                                phraseIndex == index ? settings.theme.gold : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(PressAnimationStyle())
                    .lightGlassCard(theme: settings.theme, cornerRadius: 999)
                }
            }
            .padding(2)
        }
    }

    private var counterButton: some View {
        GeometryReader { geo in
            let size = min(320, geo.size.width)
            Button {
                increment()
            } label: {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(
                            colors: [settings.theme.accent, settings.theme.gold],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.snappy, value: progress)

                // حبات السبحة حول العدّاد
                ForEach(0..<33, id: \.self) { bead in
                    let beadProgress = target > 0 ? Double(bead) / 33.0 : 0
                    Circle()
                        .fill(beadProgress <= progress && count > 0
                              ? settings.theme.gold : Color.white.opacity(0.28))
                        .frame(width: bead % 11 == 0 ? 11 : 8, height: bead % 11 == 0 ? 11 : 8)
                        .offset(y: -(size / 2 - 28))
                        .rotationEffect(.degrees(Double(bead) / 33.0 * 360))
                }

                VStack(spacing: 10) {
                    Text(phrase)
                        .font(.system(size: 30, weight: .semibold, design: .serif))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 30)

                    Text("\(count)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())

                    Text(target > 0 ? settings.language.tr("من") + " \(target)" : settings.language.tr("عدّ مفتوح"))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.65))

                    Text(settings.language.tr("اضغط للتسبيح"))
                        .font(.caption)
                        .foregroundStyle(settings.theme.gold)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            }
            .buttonStyle(PressAnimationStyle())
            .frame(maxWidth: .infinity)
        }
.frame(height: 320)
        .accessibilityLabel(phrase + "، " + settings.language.tr("العدد") + " \(count)")
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(title: settings.language.tr("الدورات"), value: "\(rounds)", systemImage: "arrow.triangle.2.circlepath")
            statCard(title: settings.language.tr("مجموع اليوم"), value: "\(totalToday)", systemImage: "sum")
        }
    }

    private func statCard(title: String, value: String, systemImage: String) -> some View {
        VStack(spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .lightGlassCard(theme: settings.theme, cornerRadius: 20)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack {
                Text(settings.language.tr("الهدف"))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Picker(settings.language.tr("الهدف"), selection: $target) {
                    Text("33").tag(33)
                    Text("99").tag(99)
                    Text("100").tag(100)
                    Text("500").tag(500)
                    Text(settings.language.tr("مفتوح")).tag(0)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 280)
            }

            Toggle(settings.language.tr("التنقل التلقائي بين الأذكار عند إتمام الهدف"), isOn: $sequenceMode)
                .foregroundStyle(.white.opacity(0.9))
                .tint(settings.theme.gold)

            Button(role: .destructive) {
                showResetConfirmation = true
            } label: {
                Label(settings.language.tr("تصفير العدّاد"), systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.red.opacity(0.9))
        }
        .padding(18)
        .lightGlassCard(theme: settings.theme, cornerRadius: 24)
    }

    private func increment() {
        rolloverDailyTotalIfNeeded()
        count += 1
        totalToday += 1

        if target > 0, count >= target {
            rounds += 1
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.snappy) {
                count = 0
                if sequenceMode {
                    phraseIndex = (phraseIndex + 1) % phrases.count
                }
            }
        } else {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }

    private func resetCounter() {
        withAnimation(.snappy) {
            count = 0
            rounds = 0
        }
    }

    private func rolloverDailyTotalIfNeeded() {
        let today = Int(Calendar.current.startOfDay(for: Date()).timeIntervalSince1970)
        if totalDayStamp != today {
            totalDayStamp = today
            totalToday = 0
        }
    }
}
