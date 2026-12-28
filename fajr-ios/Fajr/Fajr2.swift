import SwiftUI
import UIKit
import AVFoundation
import CoreText

// Fajr 2.0 additions from the approved preview (fjr-wjh-jdyd-bl-dft):
// quick search, undo toasts, rolling numbers, duas carousel, focus mode,
// today achievement, Fajr assistant, share/video studio, Google bar option.

struct GoogleNavBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    private let items: [(String, String, Color)] = [
        ("home", "sunrise.fill", hexColor(0xE8842C)),
        ("times", "clock.fill", hexColor(0x0B5CAD)),
        ("mushaf", "book.fill", hexColor(0x0E8A6D)),
        ("adhkar", "hands.sparkles.fill", hexColor(0x9B5DE5)),
        ("settings", "gearshape.fill", hexColor(0x6D4AC8))
    ]
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                let selected = store.tab == index
                Button {
                    if !selected {
                        withAnimation(store.motionActive && store.mBar
                                      ? .spring(response: 0.42 * store.speedFactor, dampingFraction: 0.82)
                                      : nil) { store.tab = index }
                        if store.motionActive && store.mBar { store.haptic() }
                    }
                } label: {
                    HStack(spacing: 6) {
                        AnimatedTabIcon(icon: item.1, index: index, selected: selected,
                                        active: store.motionActive && store.mBar)
                            .font(.system(size: 20, weight: .semibold))
                        if selected {
                            Text(store.t(item.0)).font(store.font(13, .bold)).lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .foregroundColor(selected ? item.2
                                     : (scheme == .dark ? Color.white.opacity(0.62)
                                                        : Color.black.opacity(0.5)))
                    .padding(.horizontal, selected ? 16 : 12).padding(.vertical, 12)
                    .background(Capsule().fill(selected ? item.2.opacity(0.16) : Color.clear))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.t(item.0))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(6)
        .background(Capsule().fill(.ultraThinMaterial)
            .overlay(Capsule().stroke(Color.white.opacity(scheme == .dark ? 0.2 : 0.5), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.16), radius: 16, y: 7))
        .padding(.horizontal, 14)
    }
}

struct AchievementCard: View {
    @EnvironmentObject var store: Store
    private var prayedCount: Int { Prayer.allCases.filter { $0.isPrayer && store.prayed($0) }.count }
    private var percent: Int {
        let parts = [Double(prayedCount) / 5.0,
                     Double(min(store.salawatToday(), store.salawatGoal)) / Double(max(store.salawatGoal, 1)),
                     Double(min(store.wardDone, 12)) / 12.0,
                     Double(min(store.tasbeehTotal % 100, 33)) / 33.0]
        return Int((parts.reduce(0, +) / Double(parts.count) * 100).rounded())
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("إنجاز اليوم", systemImage: "chart.bar.fill")
                    .font(store.font(17, .bold))
                Spacer()
                Text("\(percent)٪").font(store.font(24, .bold))
                    .foregroundColor(store.palette.accent)
                    .contentTransition(store.mNumbers && store.motionActive ? .numericText() : .identity)
            }
            ProgressView(value: Double(percent), total: 100).tint(store.palette.accent)
            HStack(spacing: 8) {
                chip("الصلوات", "\(prayedCount)/٥")
                chip("الصلاة على النبي", "\(store.salawatToday())/\(store.salawatGoal)")
                chip("الوِرد", "\(min(store.wardDone, 12))/١٢")
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).fajrCard(store)
    }
    private func chip(_ title: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(store.font(15, .bold))
            Text(title).font(store.font(11)).foregroundColor(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(Color(uiColor: .tertiarySystemGroupedBackground)))
    }
}

struct QuickSearchSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var query = ""
    private let entries: [(String, String, Int)] = [
        ("الرئيسية", "sunrise.fill", 0), ("المواقيت والقبلة", "clock.fill", 1),
        ("المصحف", "book.fill", 2), ("الأذكار والسبحة", "hands.sparkles.fill", 3),
        ("الإعدادات", "gearshape.fill", 4), ("الويدجتات", "rectangle.3.group.fill", 4),
        ("الصلاة على النبي ﷺ", "heart.fill", 0), ("أذكار الصباح", "sun.max.fill", 3),
        ("أذكار المساء", "moon.stars.fill", 3), ("سورة الكهف", "book.closed.fill", 2)
    ]
    var body: some View {
        NavigationStack {
            List(entries.filter { query.isEmpty || $0.0.contains(query) }, id: \.0) { entry in
                Button {
                    store.tab = entry.2
                    dismiss()
                } label: {
                    Label(entry.0, systemImage: entry.1).font(store.font(16))
                        .foregroundColor(.primary)
                }
            }
            .searchable(text: $query, prompt: "ابحث عن قسم أو سورة أو ذكر")
            .navigationTitle("بحث سريع")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } } }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct AssistantSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var messages: [(Bool, String)] = [(false, "أهلًا بك في فجر 🌅 اسألني عن الصلاة القادمة أو وِردك أو أي قسم.")]
    @State private var input = ""
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { _, message in
                            Text(message.1)
                                .font(store.font(15))
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 16)
                                    .fill(message.0 ? store.palette.primary.opacity(0.14)
                                                    : Color(uiColor: .secondarySystemGroupedBackground)))
                                .frame(maxWidth: .infinity,
                                       alignment: message.0 ? .leading : .trailing)
                        }
                    }.padding(16)
                }
                HStack(spacing: 10) {
                    TextField("اكتب سؤالك…", text: $input)
                        .textFieldStyle(.roundedBorder)
                    Button("إرسال") { send() }
                        .font(store.font(15, .bold)).disabled(input.isEmpty)
                }.padding(.horizontal, 16).padding(.bottom, 12)
                Text("مساعد محلي داخل التطبيق، يجيب من بيانات فجر دون اتصال أو ذكاء خارجي.")
                    .font(store.font(11)).foregroundColor(.secondary).padding(.bottom, 8)
            }
            .navigationTitle("مساعد فجر")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } } }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
    private func send() {
        let question = input
        messages.append((true, question))
        input = ""
        let next = store.nextPrayer()
        let answer: String
        if question.contains("صلاة") || question.contains("موعد") || question.contains("قادمة") {
            answer = "الصلاة القادمة \(store.t(next.0.rawValue)) الساعة \(store.timeString(next.1)) في \(store.cityName)."
        } else if question.contains("وِرد") || question.contains("ورد") || question.contains("أذكار") {
            answer = "وِردك في قسم الأذكار، وأنجزت \(min(store.wardDone, 12)) من ١٢ اليوم. افتح الأذكار وأكمل من حيث وقفت."
        } else if question.contains("قبلة") {
            answer = "اتجاه القبلة من \(store.cityName) حوالي \(Int(store.calculator.qiblaBearing.rounded()))°، والبوصلة الحية في قسم المواقيت."
        } else if question.contains("ويدجت") {
            answer = "ويدجتات فجر في الإعدادات ← الويدجت، وفيها خطوات الإضافة والتخصيص."
        } else {
            answer = "أقدر أساعدك في الصلاة القادمة والوِرد والقبلة والويدجتات. جرّب: «متى الصلاة القادمة؟»"
        }
        messages.append((false, answer))
    }
}

// MARK: - Share / video studio

struct StudioSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var kind = 0            // 0 ayah, 1 dua, 2 dhikr, 3 achievement
    @State private var template = 0
    @State private var exportedURL: URL? = nil
    @State private var exporting = false
    @State private var appeared = false

    private var content: (String, String) {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        switch kind {
        case 1:
            let dua = FajrData.duas[day % FajrData.duas.count]
            return (dua.1, dua.0)
        case 2:
            return (FajrData.tasbeehPhrases[store.tasbeehPhrase], "ذِكر اليوم")
        case 3:
            return ("أنجزت اليوم \(store.salawatToday()) صلاة على النبي ﷺ", "إنجاز اليوم في فجر")
        default:
            let ayah = FajrData.ayahs[day % FajrData.ayahs.count]
            return (ayah.0, ayah.1)
        }
    }
    private var colors: [Color] {
        switch template {
        case 1: return [hexColor(0x101840), hexColor(0x58346E), hexColor(0xF28C3C)]
        case 2: return [hexColor(0x006C4C), hexColor(0x0E8A6D), hexColor(0xE9A23B)]
        default: return [store.palette.primary, store.palette.accent]
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("المحتوى", selection: $kind) {
                        Text("آية").tag(0); Text("دعاء").tag(1)
                        Text("ذِكر").tag(2); Text("إنجاز").tag(3)
                    }.pickerStyle(.segmented)
                    Picker("القالب", selection: $template) {
                        Text("فجر").tag(0); Text("شروق").tag(1); Text("زمردي").tag(2)
                    }.pickerStyle(.segmented)
                    card
                        .scaleEffect(appeared && store.motionActive ? 1 : 0.96)
                        .opacity(appeared ? 1 : 0)
                        .animation(store.motionActive ? .spring(response: 0.55, dampingFraction: 0.85) : nil,
                                   value: appeared)
                    HStack(spacing: 12) {
                        if let image = renderedImage() {
                            ShareLink(item: Image(uiImage: image),
                                      preview: SharePreview("بطاقة فجر", image: Image(uiImage: image))) {
                                Label("مشاركة صورة", systemImage: "photo.fill")
                                    .font(store.font(15, .bold)).foregroundColor(.white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(Capsule().fill(store.palette.primary))
                            }
                        }
                        Button {
                            exporting = true
                            let text = content.0, title = content.1
                            let palette = colors.map { UIColor($0) }
                            DispatchQueue.global(qos: .userInitiated).async {
                                let url = StudioVideo.render(text: text, title: title, colors: palette)
                                DispatchQueue.main.async {
                                    exporting = false
                                    exportedURL = url
                                    store.showToast(url == nil ? "تعذر إنشاء الفيديو" : "الفيديو جاهز للمشاركة ✓")
                                }
                            }
                        } label: {
                            Label(exporting ? "جارٍ الإنشاء…" : "إنشاء فيديو",
                                  systemImage: "video.fill")
                                .font(store.font(15, .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(Capsule().fill(store.palette.accent))
                        }
                        .disabled(exporting)
                    }
                    if let exportedURL {
                        ShareLink(item: exportedURL) {
                            Label("مشاركة الفيديو العمودي ٩:١٦", systemImage: "square.and.arrow.up.fill")
                                .font(store.font(15, .bold))
                        }
                    }
                    Text("الفيديو يُنشأ داخل جهازك بصيغة MP4 عمودية، دون رفع أي محتوى.")
                        .font(store.font(12)).foregroundColor(.secondary)
                }
                .padding(18)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("استوديو فجر")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تم") { dismiss() } } }
            .onAppear { appeared = true }
            .onChange(of: kind) { _ in exportedURL = nil }
            .onChange(of: template) { _ in exportedURL = nil }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var card: some View {
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            VStack(spacing: 16) {
                Label("فجر", systemImage: "sunrise.fill")
                    .font(store.font(20, .bold)).foregroundColor(.white)
                Spacer()
                Text(content.0)
                    .font(store.ayahFont(27)).foregroundColor(.white)
                    .multilineTextAlignment(.center).lineSpacing(10)
                Text(content.1).font(store.font(15, .semibold))
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                    .font(store.font(11)).foregroundColor(.white.opacity(0.8))
            }
            .padding(26)
        }
        .frame(width: 270, height: 480)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color.black.opacity(0.25), radius: 18, y: 9)
    }

    @MainActor private func renderedImage() -> UIImage? {
        let renderer = ImageRenderer(content: card.environmentObject(store))
        renderer.scale = 3
        return renderer.uiImage
    }
}

enum StudioVideo {
    static func render(text: String, title: String, colors: [UIColor]) -> URL? {
        let width = 540, height = 960, frames = 90, fps: Int32 = 30
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("fajr-studio-\(Int(Date().timeIntervalSince1970)).mp4")
        guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return nil }
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width, AVVideoHeightKey: height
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
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.01) }
            guard let buffer = makeBuffer(width: width, height: height,
                                          progress: Double(frame) / Double(frames - 1),
                                          text: text, title: title, colors: colors) else { continue }
            adaptor.append(buffer, withPresentationTime:
                            CMTime(value: CMTimeValue(frame), timescale: fps))
        }
        input.markAsFinished()
        let semaphore = DispatchSemaphore(value: 0)
        writer.finishWriting { semaphore.signal() }
        semaphore.wait()
        return writer.status == .completed ? url : nil
    }

    private static func makeBuffer(width: Int, height: Int, progress: Double,
                                   text: String, title: String,
                                   colors: [UIColor]) -> CVPixelBuffer? {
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
        let rise = CGFloat(progress) * 60
        let alpha = CGFloat(min(1, progress * 3))
        draw(text: "فجر", size: 44, bold: true, alpha: 1,
             rect: CGRect(x: 40, y: CGFloat(height) - 130, width: CGFloat(width - 80), height: 60),
             context: context)
        draw(text: text, size: 40, bold: false, alpha: alpha,
             rect: CGRect(x: 45, y: CGFloat(height) / 2 - 170 + rise,
                          width: CGFloat(width - 90), height: 340),
             context: context)
        draw(text: title, size: 28, bold: true, alpha: alpha,
             rect: CGRect(x: 40, y: 150, width: CGFloat(width - 80), height: 50),
             context: context)
        return pixelBuffer
    }

    private static func draw(text: String, size: CGFloat, bold: Bool, alpha: CGFloat,
                             rect: CGRect, context: CGContext) {
        let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 10
        let attributed = NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: UIColor.white.withAlphaComponent(alpha),
            .paragraphStyle: paragraph
        ])
        UIGraphicsPushContext(context)
        attributed.draw(in: rect)
        UIGraphicsPopContext()
    }
}
