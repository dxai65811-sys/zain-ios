import SwiftUI
import UIKit
import AVFoundation

struct StudioSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var template = 0
    @State private var motion = 0
    @State private var exportedURL: URL? = nil
    @State private var exporting = false
    @State private var exportProgress = 0.0
    @State private var shareImage: UIImage? = nil

    private var content: (label: String, lines: [String], source: String) {
        switch store.studioKind {
        case 1:
            if let text = store.selectedAyahText, !text.isEmpty {
                return (store.selectedAyahSource ?? store.tr("دعاء"), [text],
                        store.selectedAyahSource ?? store.tr("دعاء مختار"))
            }
            return (store.tr("دعاء الصباح"),
                    [store.tr("اللَّهُمَّ بِكَ أَصْبَحْنَا"), store.tr("وَبِكَ أَمْسَيْنَا"),
                     store.tr("وَبِكَ نَحْيَا وَبِكَ نَمُوتُ"), store.tr("وَإِلَيْكَ النُّشُورُ")],
                    store.tr("من أذكار الصباح"))
        case 2:
            return (store.tr("ذكر"), [store.tr("سُبْحَانَ اللَّهِ"), store.tr("وَبِحَمْدِهِ")], store.tr("مائة مرة في اليوم"))
        case 3:
            return (store.tr("إنجاز اليوم"),
                    [store.tr("أنجزت \(achievementPercent)٪ من يومي"),
                     store.tr("سلسلة أذكار: \(store.streakCount) يوم"),
                     store.tr("دون انقطاع بحمد الله")],
                    store.tr("إنجاز محسوب من صلواتي وأذكاري ووِردي"))
        case 4:
            let text = store.selectedAyahText
                ?? store.tr("فَإِنَّ مَعَ الْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ الْعُسْرِ يُسْرًا")
            return (store.tr("الآية المحددة"), [text],
                    store.selectedAyahSource ?? store.tr("سورة الشرح · ٥–٦"))
        default:
            return (store.tr("آية اليوم"),
                    [store.tr("فَإِنَّ مَعَ الْعُسْرِ يُسْرًا"), store.tr("إِنَّ مَعَ الْعُسْرِ يُسْرًا")],
                    store.tr("سورة الشرح · ٥–٦"))
        }
    }
    private var achievementPercent: Int {
        Int((store.achievement.value * 100).rounded())
    }
    private var templateColors: [Color] {
        switch template {
        case 1: return [hexColor(0x0E4A36), hexColor(0x06231A)]
        case 2: return [hexColor(0x03130D), hexColor(0x0A3527)]
        case 3: return [hexColor(0xFAF7F0), hexColor(0xF0DFBA)]
        default: return [hexColor(0x06231A), hexColor(0x0A3527),
                         hexColor(0x14614A), hexColor(0xB97A24)]
        }
    }
    private var textColor: Color { template == 3 ? hexColor(0x0A3527) : .white }
    private var accentColor: Color {
        template == 0 ? hexColor(0xFBE3AE) : (template == 3 ? hexColor(0xB97A24) : DS.amberLight)
    }

    var body: some View {
        let theme = Theme(scheme: scheme)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(store.tr("اختر المحتوى والقالب وحركة النص، عاين الحركة حية، ثم صدّر فيديو قصيرًا فعليًا من جهازك أو صورة ثابتة للمشاركة."))
                        .font(store.font(13.5)).foregroundColor(theme.ink2).lineSpacing(6)
                    HStack { Spacer(); previewCard; Spacer() }
                    Text(store.tr("المحتوى")).font(store.font(12.5, .bold)).foregroundColor(theme.ink3)
                    ChipRow(options: [( "0", store.tr("آية الشرح")), ("1", store.tr("دعاء الصباح")),
                                      ("2", store.tr("ذكر وتسبيح")), ("3", store.tr("بطاقة إنجاز وسلسلة")),
                                      ("4", store.tr("الآية المحددة"))],
                            selection: Binding(get: { String(store.studioKind) },
                                               set: { store.studioKind = Int($0) ?? 0
                                                      exportedURL = nil; shareImage = nil }))
                    Text(store.tr("القالب")).font(store.font(12.5, .bold)).foregroundColor(theme.ink3)
                    HStack(spacing: 12) {
                        ForEach(Array([store.tr("شروق"), store.tr("زمردي"), store.tr("ليلي"), store.tr("رملي")].enumerated()),
                                id: \.offset) { index, name in
                            Button {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    template = index
                                }
                                exportedURL = nil; shareImage = nil
                                store.haptic()
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(LinearGradient(
                                                colors: colors(for: index),
                                                startPoint: .top, endPoint: .bottom))
                                            .frame(width: 74, height: 118)
                                            .overlay(RoundedRectangle(cornerRadius: 16)
                                                .stroke(template == index ? DS.amber : Color.clear,
                                                        lineWidth: 3))
                                        Text(store.tr("فجر")).font(store.ayahFont(19))
                                            .foregroundColor(index == 3
                                                             ? hexColor(0x0A3527) : .white)
                                    }
                                    .scaleEffect(template == index ? 1.03 : 1)
                                    Text(name).font(store.font(12, .semibold))
                                        .foregroundColor(template == index ? theme.ink : theme.ink2)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    Text(store.tr("حركة النص")).font(store.font(12.5, .bold)).foregroundColor(theme.ink3)
                    ChipRow(options: [("0", store.tr("صعود هادئ")), ("1", store.tr("ظهور ناعم")),
                                      ("2", store.tr("كلمة كلمة")), ("3", store.tr("ثابت"))],
                            selection: Binding(get: { String(motion) },
                                               set: { motion = Int($0) ?? 0; exportedURL = nil; shareImage = nil }))
                    if exporting {
                        DSProgress(value: exportProgress, color: DS.amber,
                                   track: theme.surface2, height: 7)
                    }
                    HStack(spacing: 10) {
                        FajrButton(title: exporting ? store.tr("جارٍ التسجيل…") : store.tr("تصدير فيديو"),
                                   icon: "video.fill") { exportVideo() }
                            .disabled(exporting)
                            .opacity(exporting ? 0.55 : 1)
                        if let shareImage {
                            ShareLink(item: Image(uiImage: shareImage),
                                      preview: SharePreview(store.tr("بطاقة فجر"),
                                                            image: Image(uiImage: shareImage))) {
                                Label(store.tr("مشاركة الصورة"), systemImage: "photo.fill")
                                    .font(store.font(15, .bold)).foregroundColor(theme.ink)
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(Capsule().fill(theme.surface2))
                            }
                        } else {
                            Button { shareImage = renderedImage() } label: {
                                Label(store.tr("صورة"), systemImage: "photo.fill")
                                    .font(store.font(15, .bold)).foregroundColor(theme.ink)
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(Capsule().fill(theme.surface2))
                            }
                            .buttonStyle(PressStyle())
                        }
                        if let exportedURL {
                            ShareLink(item: exportedURL) {
                                Label(store.tr("مشاركة"), systemImage: "square.and.arrow.up.fill")
                                    .font(store.font(15, .bold))
                                    .foregroundColor(hexColor(0x2A1C05))
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(Capsule().fill(DS.amber))
                            }
                        }
                    }
                    Text(store.tr("التصدير يتم داخل جهازك بصيغة MP4 عمودية ٩:١٦ لمدة ٥ ثوانٍ، دون رفع أي محتوى. صورة البطاقة جاهزة للمشاركة أيضًا."))
                        .font(store.font(12.5)).foregroundColor(theme.ink3).lineSpacing(6)
                    Text(store.tr("الحقوق محفوظة للمبرمج علاء عبد السلام"))
                        .font(store.font(12)).foregroundColor(theme.ink3)
                }
                .padding(20)
            }
            .background(store.isLiquidGlass ? Color.clear : theme.bg)
            .liquidSheetBackground()
            .navigationTitle(store.tr("استوديو فجر"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "arrow.right")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Text(store.tr("٩:١٦")).font(store.font(11.5, .semibold))
                        .foregroundColor(hexColor(0x8A5C10))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(DS.amberPale))
                }
            }
        }
        .environment(\.layoutDirection, store.lang == "ar" ? .rightToLeft : .leftToRight)
    }

    private func colors(for index: Int) -> [Color] {
        switch index {
        case 1: return [hexColor(0x0E4A36), hexColor(0x06231A)]
        case 2: return [hexColor(0x03130D), hexColor(0x0A3527)]
        case 3: return [hexColor(0xFAF7F0), hexColor(0xF0DFBA)]
        default: return [hexColor(0x0A3527), hexColor(0x14614A), DS.amber]
        }
    }

    private var previewCard: some View {
        Group {
            if store.motionActive && motion != 3 {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 5)
                    card(at: t)
                }
            } else {
                card(at: 5)
            }
        }
        .frame(width: 216, height: 384)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: DS.green950.opacity(0.35), radius: 22, y: 12)
    }

    private func card(at t: Double) -> some View {
        ZStack {
            LinearGradient(colors: templateColors, startPoint: .top, endPoint: .bottom)
            if template == 0 || template == 3 {
                Circle()
                    .fill(RadialGradient(colors: [hexColor(0xFBE3AE),
                                                  DS.amberLight.opacity(0.55),
                                                  DS.amber.opacity(0)],
                                         center: .center, startRadius: 4, endRadius: 130))
                    .frame(width: 260, height: 260)
                    .offset(y: 210)
            }
            if template == 2 {
                ForEach(0..<40, id: \.self) { i in
                    Circle().fill(Color.white)
                        .frame(width: i % 3 == 0 ? 2.2 : 1.3,
                               height: i % 3 == 0 ? 2.2 : 1.3)
                        .opacity(0.35 + 0.65 * abs(sin(t * 1.4 + Double(i))))
                        .position(x: CGFloat((i * 53) % 216),
                                  y: CGFloat((i * 37) % 240))
                }
            }
            VStack(spacing: 8) {
                Text(store.tr("فجر")).font(store.ayahFont(24)).foregroundColor(accentColor)
                Text(content.label).font(store.font(13, .semibold))
                    .foregroundColor(textColor.opacity(0.9))
                Spacer()
                VStack(spacing: 12) {
                    ForEach(Array(content.lines.enumerated()), id: \.offset) { index, line in
                        let p = lineProgress(t: t, index: index)
                        Text(line)
                            .font(store.ayahFont(25)).lineSpacing(8)
                            .foregroundColor(textColor)
                            .multilineTextAlignment(.center)
                            .opacity(p)
                            .offset(y: (1 - p) * (motion == 1 || motion == 3 ? 0 : 24))
                    }
                    Text(content.source)
                        .font(store.font(13, .medium)).foregroundColor(accentColor)
                        .opacity(min(max((t - 1.6) / 0.8, 0), 1))
                }
                .padding(.horizontal, 18)
                Spacer()
                Text(store.tr("تطبيق فجر · رفيقك من الفجر إلى العشاء"))
                    .font(store.font(11, .semibold)).foregroundColor(textColor.opacity(0.85))
            }
            .padding(.vertical, 26)
        }
    }
    private func lineProgress(t: Double, index: Int) -> Double {
        let raw: Double
        switch motion {
        case 1: raw = (t - 0.3 - Double(index) * 0.4) / 1.1
        case 2: raw = (t - 0.3 - Double(index) * 0.9) / 0.7
        case 3: raw = 1
        default: raw = (t - 0.35 - Double(index) * 0.45) / 0.8
        }
        let p = min(max(raw, 0), 1)
        return 1 - pow(1 - p, 3)
    }

    @MainActor private func renderedImage() -> UIImage? {
        let renderer = ImageRenderer(content: card(at: 5)
            .frame(width: 540, height: 960)
            .environmentObject(store))
        renderer.scale = 1
        return renderer.uiImage
    }

    private func exportVideo() {
        guard !exporting else { return }
        exporting = true
        exportProgress = 0
        let lines = content.lines
        let label = content.label
        let source = content.source
        let palette = templateColors.map { UIColor($0) }
        let textUIColor = UIColor(textColor)
        let accentUIColor = UIColor(accentColor)
        let motionValue = motion
        let templateValue = template
        DispatchQueue.global(qos: .userInitiated).async {
            let url = StudioVideo.render(lines: lines, label: label, source: source,
                                         colors: palette, textColor: textUIColor,
                                         accentColor: accentUIColor,
                                         motion: motionValue, template: templateValue) { progress in
                DispatchQueue.main.async { exportProgress = progress }
            }
            DispatchQueue.main.async {
                exporting = false
                exportedURL = url
                store.showToast(url == nil ? store.tr("تعذر إنشاء الفيديو")
                                : store.tr("صُدّر الفيديو العمودي — جاهز للمشاركة ✓"))
            }
        }
    }
}

enum StudioVideo {
    static func render(lines: [String], label: String, source: String,
                       colors: [UIColor], textColor: UIColor, accentColor: UIColor,
                       motion: Int, template: Int,
                       progress: @escaping (Double) -> Void) -> URL? {
        let width = 540, height = 960, frames = 150, fps: Int32 = 30
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("fajr-video-\(UUID().uuidString).mp4")
        guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return nil }
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 6_000_000]
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height
            ])
        guard writer.canAdd(input) else { return nil }
        writer.add(input)
        guard writer.startWriting() else { return nil }
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<frames {
            var waited = 0.0
            while !input.isReadyForMoreMediaData {
                if writer.status == .failed || writer.status == .cancelled { return nil }
                if waited > 10 { writer.cancelWriting(); return nil }
                Thread.sleep(forTimeInterval: 0.01)
                waited += 0.01
            }
            let t = Double(frame) / Double(fps)
            guard let buffer = makeBuffer(width: width, height: height, t: t,
                                          lines: lines, label: label, source: source,
                                          colors: colors, textColor: textColor,
                                          accentColor: accentColor,
                                          motion: motion, template: template) else { continue }
            guard adaptor.append(buffer, withPresentationTime:
                            CMTime(value: CMTimeValue(frame), timescale: fps)) else {
                writer.cancelWriting()
                return nil
            }
            if frame % 10 == 0 { progress(Double(frame) / Double(frames)) }
        }
        input.markAsFinished()
        let semaphore = DispatchSemaphore(value: 0)
        writer.finishWriting { semaphore.signal() }
        if semaphore.wait(timeout: .now() + 20) == .timedOut {
            writer.cancelWriting()
            return nil
        }
        progress(1)
        return writer.status == .completed ? url : nil
    }

    private static func makeBuffer(width: Int, height: Int, t: Double,
                                   lines: [String], label: String, source: String,
                                   colors: [UIColor], textColor: UIColor,
                                   accentColor: UIColor,
                                   motion: Int, template: Int) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        CVPixelBufferCreate(kCFAllocatorDefault, width, height,
                            kCVPixelFormatType_32ARGB, nil, &buffer)
        guard let pixelBuffer = buffer else { return nil }
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(pixelBuffer),
            width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) else { return nil }
        let cgColors = colors.map { $0.cgColor } as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: cgColors, locations: nil) {
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: height),
                                       end: CGPoint(x: 0, y: 0), options: [])
        }
        if template == 0 || template == 3 {
            context.setFillColor(UIColor(red: 0.98, green: 0.89, blue: 0.68, alpha: 0.55).cgColor)
            context.fillEllipse(in: CGRect(x: CGFloat(width) / 2 - 180, y: -140,
                                           width: 360, height: 360))
        }
        if template == 2 {
            for i in 0..<40 {
                let alpha = 0.35 + 0.65 * abs(sin(t * 1.4 + Double(i)))
                context.setFillColor(UIColor.white.withAlphaComponent(alpha).cgColor)
                let r: CGFloat = i % 3 == 0 ? 2.2 : 1.3
                context.fillEllipse(in: CGRect(x: CGFloat((i * 137) % width),
                                               y: CGFloat(height) - CGFloat((i * 89) % Int(Double(height) * 0.62)),
                                               width: r * 2, height: r * 2))
            }
        }
        draw(text: "فجر", size: 44, bold: true, color: accentColor, alpha: 1,
             rect: CGRect(x: 40, y: CGFloat(height) - 150, width: CGFloat(width - 80), height: 70),
             context: context)
        draw(text: label, size: 25, bold: true, color: textColor, alpha: 0.9,
             rect: CGRect(x: 40, y: CGFloat(height) - 190, width: CGFloat(width - 80), height: 40),
             context: context)
        let lineHeight: CGFloat = 104
        let startY = CGFloat(height) / 2 + CGFloat(lines.count - 1) * lineHeight / 2
        for (index, line) in lines.enumerated() {
            let raw: Double
            switch motion {
            case 1: raw = (t - 0.3 - Double(index) * 0.4) / 1.1
            case 2: raw = (t - 0.3 - Double(index) * 0.9) / 0.7
            case 3: raw = 1
            default: raw = (t - 0.35 - Double(index) * 0.45) / 0.8
            }
            let p = min(max(raw, 0), 1)
            let eased = 1 - pow(1 - p, 3)
            let dy = (motion == 1 || motion == 3) ? 0 : CGFloat(1 - eased) * 46
            draw(text: line, size: 52, bold: true, color: textColor, alpha: CGFloat(eased),
                 rect: CGRect(x: 45, y: startY - CGFloat(index) * lineHeight - 60 - dy,
                              width: CGFloat(width - 90), height: 120),
                 context: context)
        }
        let sourceAlpha = min(max((t - 1.6) / 0.8, 0), 1)
        draw(text: source, size: 27, bold: false, color: accentColor,
             alpha: CGFloat(sourceAlpha),
             rect: CGRect(x: 40, y: startY - CGFloat(lines.count) * lineHeight - 30,
                          width: CGFloat(width - 80), height: 45),
             context: context)
        draw(text: "تطبيق فجر · رفيقك من الفجر إلى العشاء", size: 24, bold: true,
             color: textColor, alpha: 0.85,
             rect: CGRect(x: 40, y: 40, width: CGFloat(width - 80), height: 40),
             context: context)
        return pixelBuffer
    }

    private static func draw(text: String, size: CGFloat, bold: Bool, color: UIColor,
                             alpha: CGFloat, rect: CGRect, context: CGContext) {
        let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 10
        let attributed = NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: color.withAlphaComponent(alpha),
            .paragraphStyle: paragraph
        ])
        UIGraphicsPushContext(context)
        attributed.draw(in: rect)
        UIGraphicsPopContext()
    }
}
