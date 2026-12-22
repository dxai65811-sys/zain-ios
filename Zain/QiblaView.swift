import SwiftUI
import UIKit

struct QiblaView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @Environment(\.colorScheme) private var scheme
    @State private var aligned = false

    private var theme: AppTheme { settings.effectiveTheme(dark: scheme == .dark) }
    private var lang: AppLanguage { settings.language }
    private var bearing: Double { settings.calculator.qiblaBearing }
    private var heading: Double { locationManager.heading ?? 0 }
    private var needleAngle: Double { bearing - heading }

    private var isAligned: Bool {
        var diff = abs(needleAngle).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff = 360 - diff }
        return diff <= 4 && locationManager.heading != nil
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                PageHeader(title: lang.tr("القبلة"),
                           subtitle: lang.tr("اتجاه القبلة") + " — " + lang.tr(settings.effectiveCityName),
                           theme: theme)
                    .padding(.top, 12)

                compass

                statusCard

                if locationManager.isDenied {
                    deniedCard
                }

                infoCard
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 118)
        }
        .onAppear { locationManager.startHeadingUpdates() }
        .onDisappear { locationManager.stopHeadingUpdates() }
        .onChange(of: isAligned) { _, nowAligned in
            if nowAligned && !aligned {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            aligned = nowAligned
        }
    }

    private var compass: some View {
        ZStack {
            CompassDial(theme: theme, lang: lang)
                .rotationEffect(.degrees(-heading))
            // إبرة القبلة: طبقة واحدة تدور، القرص ثابت البناء
            VStack(spacing: 2) {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: [theme.gold, theme.accent],
                                                    startPoint: .top, endPoint: .bottom))
                Capsule()
                    .fill(LinearGradient(colors: [theme.gold.opacity(0.9), theme.gold.opacity(0.1)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 5, height: 88)
                Spacer().frame(height: 118)
            }
            .rotationEffect(.degrees(needleAngle))

            VStack(spacing: 2) {
                Image(systemName: "building.columns.fill")
                    .font(.title3)
                    .foregroundStyle(theme.gold)
                Text("\(Int(bearing.rounded()))°")
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            .frame(width: 86, height: 86)
            .glassSurface(radius: 43, tint: isAligned ? theme.accent : nil)
        }
        .frame(width: 308, height: 308)
        .glassSurface(radius: 154, tint: isAligned ? theme.accent : nil)
        .overlay {
            Circle()
                .stroke(isAligned ? theme.accent.opacity(0.8) : Color.clear, lineWidth: 3)
                .frame(width: 308, height: 308)
        }
        .animation(.easeOut(duration: 0.18), value: heading)
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            Image(systemName: isAligned ? "checkmark.circle.fill" : "safari.fill")
                .font(.title2)
                .foregroundStyle(isAligned ? theme.accent : theme.gold)
            VStack(alignment: .leading, spacing: 3) {
                Text(isAligned
                     ? lang.tr("أنت باتجاه القبلة")
                     : lang.t("أدر الهاتف حتى تستقيم الإبرة للأعلى",
                              "Turn your phone until the needle points up",
                              "İbre yukarı bakana kadar telefonu çevirin",
                              "Tournez le téléphone jusqu'à ce que l'aiguille pointe vers le haut"))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                Text(lang.tr("اتجاه القبلة") + " \(Int(bearing.rounded()))° " + lang.tr("من الشمال")
                     + "  •  " + lang.tr("اتجاه جهازك") + " \(Int(heading.rounded()))°")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(18)
        .glassSurface(radius: 26, tint: isAligned ? theme.accent : nil)
    }

    private var deniedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(lang.tr("تفعيل الموقع لدقة أعلى"), systemImage: "location.slash.fill")
                .font(.headline.weight(.bold))
                .foregroundStyle(.primary)
            Text(lang.t("إذن الموقع مرفوض، فالاتجاه محسوب من مدينتك اليدوية والبوصلة قد لا تعمل. فعّل الموقع من إعدادات الجهاز لدقة كاملة.",
                        "Location permission is denied, so direction uses your manual city and the compass may not work. Enable location in device Settings for full accuracy.",
                        "Konum izni reddedildi; yön manuel şehrinize göre hesaplanıyor ve pusula çalışmayabilir. Tam doğruluk için cihaz Ayarlarından konumu açın.",
                        "L'autorisation de localisation est refusée : la direction utilise votre ville manuelle et la boussole peut ne pas fonctionner. Activez la localisation dans les Réglages."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text(lang.tr("السماح بالوصول للموقع"))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.black.opacity(0.78))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(theme.gold))
            }
            .buttonStyle(PressAnimationStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .lightGlass(radius: 26)
    }

    private var infoCard: some View {
        VStack(spacing: 12) {
            HStack {
                Label(lang.tr("المسافة إلى الكعبة"), systemImage: "ruler.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(Int(settings.calculator.distanceToKaabaKm.rounded())) " + lang.tr("كم"))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(theme.gold)
            }
            Divider().opacity(0.35)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(theme.accent)
                Text(lang.tr("حرّك الهاتف على شكل رقم 8 لمعايرة البوصلة، وابتعد عن المعادن والأجهزة الكهربائية. الاتجاه محسوب من الشمال الحقيقي."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(18)
        .lightGlass(radius: 26)
    }
}

/// قرص البوصلة: علامات الدرجات والجهات، يُبنى مرة واحدة.
private struct CompassDial: View, Equatable {
    let theme: AppTheme
    let lang: AppLanguage

    static func == (lhs: CompassDial, rhs: CompassDial) -> Bool {
        lhs.theme == rhs.theme && lhs.lang == rhs.lang
    }

    var body: some View {
        ZStack {
            ForEach(0..<72, id: \.self) { i in
                let major = i % 18 == 0
                let medium = i % 6 == 0
                Capsule()
                    .fill(Color.primary.opacity(major ? 0.55 : medium ? 0.35 : 0.18))
                    .frame(width: major ? 3 : 2, height: major ? 16 : medium ? 11 : 7)
                    .offset(y: -136)
                    .rotationEffect(.degrees(Double(i) * 5))
            }
            directionLabel(lang.tr("ش"), angle: 0, color: theme.gold, bold: true)
            directionLabel(lang.tr("ق"), angle: 90, color: .secondary, bold: false)
            directionLabel(lang.tr("ج"), angle: 180, color: .secondary, bold: false)
            directionLabel(lang.tr("غ"), angle: 270, color: .secondary, bold: false)
        }
        .frame(width: 308, height: 308)
    }

    private func directionLabel(_ text: String, angle: Double,
                                color: Color, bold: Bool) -> some View {
        Text(text)
            .font(.system(size: bold ? 19 : 15, weight: .bold, design: .rounded))
            .foregroundStyle(color)
            .offset(y: -112)
            .rotationEffect(.degrees(angle))
    }
}
