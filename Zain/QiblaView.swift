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
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    compass
                    infoCard
                    guidance
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 132)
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
        GeometryReader { geo in
            let size = min(332, geo.size.width)
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.white.opacity(0.09),
                                                  settings.theme.accent.opacity(0.10),
                                                  .white.opacity(0.03)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle()
                    .stroke(isAligned ? Color.green.opacity(0.85) : settings.theme.gold.opacity(0.35),
                            lineWidth: isAligned ? 5 : 2)
                    .shadow(color: isAligned ? .green.opacity(0.7) : settings.theme.gold.opacity(0.35),
                            radius: isAligned ? 20 : 10)
                    .animation(.easeInOut(duration: 0.4), value: isAligned)
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    .padding(14)

                // قرص ثابت لا يُعاد بناؤه مع حركة البوصلة
                CompassDial(size: size,
                            labels: [settings.language.tr("ش"), settings.language.tr("ق"),
                                     settings.language.tr("ج"), settings.language.tr("غ")])
                    .equatable()

                // مؤشر القبلة وحده يدور
                VStack(spacing: 2) {
                    Image(systemName: "location.north.fill")
                        .font(.title)
                        .foregroundStyle(isAligned ? .green : settings.theme.gold)
                    Text("🕋")
                        .font(.title2)
                    Spacer()
                }
                .frame(height: size * 0.75)
                .rotationEffect(.degrees(bearing - heading))

                VStack(spacing: 4) {
                    Text("\(Int(bearing.rounded()))°")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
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
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 332)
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
        .lightGlassCard(theme: settings.theme, cornerRadius: 22)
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

            if locationManager.isDenied {
                Text(settings.language.t(
                    "إذن الموقع مرفوض، فالبوصلة لا تستطيع قراءة اتجاهك الحقيقي. فعّل الموقع من إعدادات الجهاز، أو اختر مدينتك يدويًا من الإعدادات.",
                    "Location permission is denied, so the compass cannot read your true heading. Enable location in device Settings, or pick your city manually in Settings.",
                    "Konum izni reddedildi; pusula gerçek yönünüzü okuyamaz. Cihaz ayarlarından konumu açın veya şehrinizi elle seçin.",
                    "La localisation est refusée, la boussole ne peut pas lire votre cap réel. Activez-la dans les réglages ou choisissez votre ville manuellement."))
                    .font(.footnote)
                    .foregroundStyle(.orange.opacity(0.95))
                    .lineSpacing(5)
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label(settings.language.t("فتح إعدادات الجهاز", "Open Device Settings",
                                              "Cihaz Ayarlarını Aç", "Ouvrir les réglages"),
                          systemImage: "gearshape.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(settings.theme.gold)
                .padding(.top, 4)
            } else if !locationManager.isAuthorized {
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
        .lightGlassCard(theme: settings.theme, cornerRadius: 22)
    }
}

/// قرص البوصلة الثابت: علامات الدرجات والجهات، يُرسم مرة واحدة.
struct CompassDial: View, Equatable {
    let size: CGFloat
    let labels: [String]

    var body: some View {
        ZStack {
            ForEach(0..<72, id: \.self) { index in
                Rectangle()
                    .fill(Color.white.opacity(index % 18 == 0 ? 0.7 : 0.25))
                    .frame(width: 2, height: index % 18 == 0 ? 16 : 8)
                    .offset(y: -(size / 2 - 28))
                    .rotationEffect(.degrees(Double(index) * 5))
            }
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                Text(label)
                    .font(.headline.bold())
                    .foregroundStyle(index == 0 ? .red.opacity(0.9) : .white.opacity(0.8))
                    .offset(y: -(size / 2 - 54))
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
        .frame(width: size, height: size)
    }
}
