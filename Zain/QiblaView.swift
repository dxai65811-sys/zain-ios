import SwiftUI
import UIKit

struct QiblaView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @State private var wasAligned = false

    private var bearing: Double { settings.calculator.qiblaBearing }
    private var heading: Double { locationManager.heading ?? 0 }

    /// الفرق بين اتجاه الجهاز واتجاه القبلة (-180...180).
    private var difference: Double {
        var diff = (bearing - heading).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff -= 360 }
        if diff < -180 { diff += 360 }
        return diff
    }

    private var isAligned: Bool {
        locationManager.heading != nil && abs(difference) <= 5
    }

    var body: some View {
        ZStack {
            AppBackground(theme: settings.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    compass
                    infoCard
                    guidance
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
        }
        .onAppear {
            if settings.useDeviceLocation {
                locationManager.requestLocation()
            }
            locationManager.startHeadingUpdates()
        }
        .onDisappear { locationManager.stopHeadingUpdates() }
        .onChange(of: isAligned) { _, aligned in
            if aligned && !wasAligned {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            wasAligned = aligned
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(settings.language.tr("اتجاه القبلة"))
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            Text(settings.language.t("من", "From", "Konum:", "De") + " " + settings.language.tr(settings.effectiveCityName) + " " + settings.language.tr("إلى الكعبة المشرفة"))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }

    private var compass: some View {
        ZStack {
            Circle()
                .stroke(isAligned ? Color.green.opacity(0.85) : settings.theme.gold.opacity(0.35),
                        lineWidth: isAligned ? 5 : 2)
                .frame(width: 332, height: 332)
                .shadow(color: isAligned ? .green.opacity(0.8) : settings.theme.gold.opacity(0.4),
                        radius: isAligned ? 26 : 12)
                .animation(.easeInOut(duration: 0.4), value: isAligned)
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: 1)

            // علامات الدرجات
            ForEach(0..<72, id: \.self) { index in
                let angle = Double(index) * 5
                Rectangle()
                    .fill(Color.white.opacity(index % 18 == 0 ? 0.7 : 0.25))
                    .frame(width: 2, height: index % 18 == 0 ? 16 : 8)
                    .offset(y: -138)
                    .rotationEffect(.degrees(angle))
            }

            // الجهات
            ForEach(
                Array([(settings.language.tr("ش"), 0.0), (settings.language.tr("ق"), 90.0), (settings.language.tr("ج"), 180.0), (settings.language.tr("غ"), 270.0)].enumerated()),
                id: \.offset
            ) { _, item in
                let label = item.0
                let angle = item.1
                Text(label)
                    .font(.headline.bold())
                    .foregroundStyle(angle == 0 ? .red.opacity(0.9) : .white.opacity(0.8))
                    .offset(y: -112)
                    .rotationEffect(.degrees(angle))
            }

            // مؤشر القبلة
            VStack(spacing: 2) {
                Image(systemName: "location.north.fill")
                    .font(.title)
                    .foregroundStyle(isAligned ? .green : settings.theme.gold)
                Text("🕋")
                    .font(.title2)
                Spacer()
            }
            .frame(height: 250)
            .rotationEffect(.degrees(bearing - heading))
            .animation(.easeOut(duration: 0.25), value: heading)

            // مركز البوصلة
            VStack(spacing: 4) {
                Text("\(Int(bearing.rounded()))°")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(settings.language.tr("من الشمال"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                if isAligned {
                    Label(settings.language.tr("أنت باتجاه القبلة"), systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }
            }
        }
        .frame(width: 300, height: 300)
        .padding(18)
        .glassCard(theme: settings.theme, cornerRadius: 999)
    }

    private var infoCard: some View {
        HStack(spacing: 12) {
            VStack(spacing: 6) {
                Label(settings.language.tr("المسافة إلى الكعبة"), systemImage: "ruler")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Text("\(Int(settings.calculator.distanceToKaabaKm.rounded())) " + settings.language.tr("كم"))
                    .font(.title3.bold())
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 44).overlay(Color.white.opacity(0.2))

            VStack(spacing: 6) {
                Label(settings.language.tr("اتجاه جهازك"), systemImage: "iphone")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Text(locationManager.heading.map { "\(Int($0.rounded()))°" } ?? "—")
                    .font(.title3.bold())
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 16)
        .glassCard(theme: settings.theme, cornerRadius: 22)
    }

    private var guidance: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(settings.language.tr("لدقة أفضل"), systemImage: "info.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(settings.theme.gold)
            Text(settings.language.tr("حرّك الهاتف على شكل رقم 8 لمعايرة البوصلة، وابتعد عن المعادن والأجهزة الكهربائية. الاتجاه محسوب من الشمال الحقيقي."))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
                .lineSpacing(5)

            if !locationManager.isAuthorized {
                Button {
                    locationManager.requestLocation()
                } label: {
                    Label(settings.language.tr("تفعيل الموقع لدقة أعلى"), systemImage: "location.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(settings.theme.gold)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard(theme: settings.theme, cornerRadius: 22)
    }
}
