import SwiftUI

/// "Fajr Mountain" widget face, shared by the WidgetKit extension
/// and the in-app Settings preview so both show the same design:
/// a dark-teal mountain scene with the next prayer time set huge
/// and translucent over the peaks, the date across the ridge, and
/// a white summary strip underneath.
struct MountainWidgetFace: View {
    var timeText: String
    var periodText: String
    var dateText: String
    var prayerName: String
    var remainingPrayers: Int
    var dark: Bool = false

    private var bottomColor: Color {
        dark ? Color(red: 0.05, green: 0.08, blue: 0.10) : .white
    }
    private var summaryInk: Color {
        dark ? Color.white.opacity(0.94) : Color(red: 0.13, green: 0.20, blue: 0.22)
    }
    private var summaryMuted: Color {
        dark ? Color.white.opacity(0.58) : Color(red: 0.62, green: 0.68, blue: 0.69)
    }

    var body: some View {
        GeometryReader { geo in
            let inset = min(max(geo.size.width * 0.045, 9), 16)
            VStack(spacing: 0) {
                scene(width: geo.size.width - inset * 2,
                      height: geo.size.height * 0.64 - inset)
                    .padding(.horizontal, inset)
                    .padding(.top, inset)
                summary(width: geo.size.width)
                    .frame(height: geo.size.height * 0.36)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(bottomColor)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func scene(width: CGFloat, height: CGFloat) -> some View {
        let radius = min(max(width * 0.13, 24), 38)
        return ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.16, blue: 0.20),
                         Color(red: 0.08, green: 0.27, blue: 0.32),
                         Color(red: 0.10, green: 0.34, blue: 0.36)],
                startPoint: .top, endPoint: .bottom)
            stars(width: width, height: height)
            mountainLayers(width: width, height: height)
            VStack(spacing: 2) {
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(timeText)
                        .font(.system(size: min(max(width * 0.235, 36), 78),
                                      weight: .bold, design: .rounded))
                        .monospacedDigit()
                    if !periodText.isEmpty {
                        Text(periodText)
                            .font(.system(size: min(max(width * 0.105, 18), 36),
                                          weight: .semibold, design: .rounded))
                    }
                }
                .foregroundColor(Color.white.opacity(0.58))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                Text(dateText)
                    .font(.system(size: min(max(width * 0.052, 12), 18),
                                  weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.bottom, max(height * 0.055, 7))
            }
            .padding(.horizontal, 10)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1))
    }

    private func stars(width: CGFloat, height: CGFloat) -> some View {
        // Fixed positions: the sky must not reshuffle on every render.
        let points: [(CGFloat, CGFloat, CGFloat)] = [
            (0.10, 0.16, 2.0), (0.22, 0.08, 1.5), (0.36, 0.20, 1.8),
            (0.52, 0.10, 1.4), (0.66, 0.18, 2.0), (0.80, 0.08, 1.5),
            (0.90, 0.24, 1.8), (0.16, 0.34, 1.3), (0.74, 0.34, 1.3),
            (0.44, 0.30, 1.2), (0.58, 0.38, 1.1), (0.28, 0.44, 1.1)
        ]
        return ZStack {
            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                Circle()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: point.2, height: point.2)
                    .position(x: width * point.0, y: height * point.1)
            }
        }
    }

    private func mountainLayers(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            // Far ridge
            Path { path in
                path.move(to: CGPoint(x: 0, y: height))
                path.addLine(to: CGPoint(x: width * 0.10, y: height * 0.78))
                path.addLine(to: CGPoint(x: width * 0.30, y: height * 0.58))
                path.addLine(to: CGPoint(x: width * 0.44, y: height * 0.74))
                path.addLine(to: CGPoint(x: width * 0.66, y: height * 0.62))
                path.addLine(to: CGPoint(x: width * 0.84, y: height * 0.72))
                path.addLine(to: CGPoint(x: width, y: height * 0.82))
                path.addLine(to: CGPoint(x: width, y: height))
                path.closeSubpath()
            }
            .fill(LinearGradient(
                colors: [Color(red: 0.16, green: 0.30, blue: 0.34),
                         Color(red: 0.07, green: 0.17, blue: 0.20)],
                startPoint: .top, endPoint: .bottom))

            // Main peak, left of centre like the reference
            Path { path in
                path.move(to: CGPoint(x: width * 0.02, y: height))
                path.addLine(to: CGPoint(x: width * 0.20, y: height * 0.76))
                path.addLine(to: CGPoint(x: width * 0.34, y: height * 0.54))
                path.addLine(to: CGPoint(x: width * 0.43, y: height * 0.66))
                path.addLine(to: CGPoint(x: width * 0.58, y: height * 0.84))
                path.addLine(to: CGPoint(x: width * 0.72, y: height))
                path.closeSubpath()
            }
            .fill(LinearGradient(
                colors: [Color(red: 0.23, green: 0.36, blue: 0.39),
                         Color(red: 0.05, green: 0.12, blue: 0.14)],
                startPoint: .top, endPoint: .bottom))

            // Right shoulder
            Path { path in
                path.move(to: CGPoint(x: width * 0.52, y: height))
                path.addLine(to: CGPoint(x: width * 0.70, y: height * 0.74))
                path.addLine(to: CGPoint(x: width * 0.82, y: height * 0.66))
                path.addLine(to: CGPoint(x: width * 0.94, y: height * 0.78))
                path.addLine(to: CGPoint(x: width, y: height * 0.84))
                path.addLine(to: CGPoint(x: width, y: height))
                path.closeSubpath()
            }
            .fill(LinearGradient(
                colors: [Color(red: 0.18, green: 0.31, blue: 0.34),
                         Color(red: 0.04, green: 0.10, blue: 0.12)],
                startPoint: .top, endPoint: .bottom))

            // Snow on the main peak and the right shoulder
            Path { path in
                path.move(to: CGPoint(x: width * 0.285, y: height * 0.625))
                path.addLine(to: CGPoint(x: width * 0.34, y: height * 0.54))
                path.addLine(to: CGPoint(x: width * 0.395, y: height * 0.615))
                path.addLine(to: CGPoint(x: width * 0.362, y: height * 0.60))
                path.addLine(to: CGPoint(x: width * 0.34, y: height * 0.655))
                path.addLine(to: CGPoint(x: width * 0.318, y: height * 0.605))
                path.closeSubpath()
            }
            .fill(Color.white.opacity(0.82))
            Path { path in
                path.move(to: CGPoint(x: width * 0.775, y: height * 0.715))
                path.addLine(to: CGPoint(x: width * 0.82, y: height * 0.66))
                path.addLine(to: CGPoint(x: width * 0.862, y: height * 0.72))
                path.addLine(to: CGPoint(x: width * 0.82, y: height * 0.735))
                path.closeSubpath()
            }
            .fill(Color.white.opacity(0.68))

            // Rock shading strokes
            Path { path in
                path.move(to: CGPoint(x: width * 0.34, y: height * 0.56))
                path.addLine(to: CGPoint(x: width * 0.27, y: height * 0.86))
                path.move(to: CGPoint(x: width * 0.35, y: height * 0.58))
                path.addLine(to: CGPoint(x: width * 0.46, y: height * 0.88))
                path.move(to: CGPoint(x: width * 0.82, y: height * 0.68))
                path.addLine(to: CGPoint(x: width * 0.74, y: height * 0.94))
            }
            .stroke(Color.white.opacity(0.16),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private func summary(width: CGFloat) -> some View {
        let size = min(max(width * 0.072, 13), 21)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text("عندك").foregroundColor(summaryMuted)
                Text("صلاة \(prayerName)")
                    .fontWeight(.bold)
                    .foregroundColor(summaryInk)
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: size * 0.92, weight: .semibold))
                    .foregroundColor(summaryInk)
            }
            if remainingPrayers > 0 {
                HStack(spacing: 6) {
                    Text("و").foregroundColor(summaryMuted)
                    Text(remainingText)
                        .fontWeight(.bold)
                        .foregroundColor(summaryInk)
                    Text("لإنجازها اليوم").foregroundColor(summaryMuted)
                    Image(systemName: "checklist")
                        .font(.system(size: size * 0.92, weight: .semibold))
                        .foregroundColor(summaryInk)
                }
            } else {
                HStack(spacing: 6) {
                    Text("أتممت صلوات اليوم")
                        .fontWeight(.bold)
                        .foregroundColor(summaryInk)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: size * 0.95, weight: .semibold))
                        .foregroundColor(Color(red: 0.10, green: 0.55, blue: 0.38))
                }
            }
        }
        .font(.system(size: size, weight: .medium))
        .lineLimit(1)
        .minimumScaleFactor(0.72)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(bottomColor)
    }

    private var remainingText: String {
        switch remainingPrayers {
        case 1: return "صلاة واحدة"
        case 2: return "صلاتان"
        default: return "\(remainingPrayers) صلوات"
        }
    }
}
