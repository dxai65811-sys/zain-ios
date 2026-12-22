import SwiftUI
import Photos
import PhotosUI
import WidgetKit
import UIKit

// MARK: - معرض الويدجت
struct WidgetsGalleryView: View {
    @EnvironmentObject var state: AppState
    @State private var category = "الأكثر اختيارًا"
    @State private var sizeFilter: WidgetSizeKind = .all
    @State private var search = ""
    @State private var selected: WidgetItem?
    @State private var now = Date()
    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundColor(.gray)
                TextField(state.tr("بحث"), text: $search)
                    .foregroundColor(.white).autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
            }
            .padding(.horizontal, 14).padding(.vertical, 11).glassCard(radius: 16)
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Catalog.categories, id: \.self) { c in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { category = c }
                        } label: {
                            Text(state.tr(c)).font(.subheadline.weight(.semibold))
                                .foregroundColor(category == c ? .black : .white)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(Capsule().fill(category == c ? Color.white : Color.white.opacity(0.09)))
                        }.buttonStyle(PressStyle())
                    }
                }.padding(.horizontal, 16)
            }

            // محدد أحجام الويدجت: صغير / متوسط / كبير / شاشة القفل
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WidgetSizeKind.allCases, id: \.rawValue) { size in
                        Button {
                            withAnimation(state.anim) { sizeFilter = size }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: size.icon).font(.caption.bold())
                                Text(size.title).font(.subheadline.weight(.semibold))
                            }
                            .foregroundColor(sizeFilter == size ? Color(hex: "4DA3FF") : .white)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Capsule().fill(sizeFilter == size
                                ? Color.black.opacity(0.72) : Color.white.opacity(0.09)))
                            .overlay(Capsule().stroke(.white.opacity(sizeFilter == size ? 0.25 : 0.08), lineWidth: 1))
                        }.buttonStyle(PressStyle())
                    }
                }.padding(.horizontal, 16)
            }

            ScrollView(showsIndicators: false) {
                let items = Catalog.filtered(category, search: search).filter { $0.supports(sizeFilter) }
                if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").font(.system(size: 40)).foregroundColor(.gray)
                        Text("ما فيش ويدجت مطابقة").font(.headline).foregroundColor(.white)
                    }.padding(.top, 80)
                }
                LazyVStack(spacing: 18) {
                    ForEach(rows(items), id: \.self) { row in
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(row) { item in
                                widgetCard(item)
                            }
                            if row.count == 1, effectiveSize(row[0]) == .small {
                                Color.clear.frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 132)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onReceive(clock) { now = $0 }
        .sheet(item: $selected) { item in WidgetDetailView(item: item) }
    }

    private func effectiveSize(_ item: WidgetItem) -> WidgetSizeKind {
        sizeFilter == .all ? item.displaySize : sizeFilter
    }
    /// صفوف بأبعاد حقيقية: الصغير مثنى، والمتوسط/الكبير/القفل بعرض كامل.
    private func rows(_ items: [WidgetItem]) -> [[WidgetItem]] {
        var result: [[WidgetItem]] = []
        var pending: [WidgetItem] = []
        for item in items {
            if effectiveSize(item) == .small {
                pending.append(item)
                if pending.count == 2 { result.append(pending); pending = [] }
            } else {
                if !pending.isEmpty { result.append(pending); pending = [] }
                result.append([item])
            }
        }
        if !pending.isEmpty { result.append(pending) }
        return result
    }
    private func widgetCard(_ item: WidgetItem) -> some View {
        let size = effectiveSize(item)
        return VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                if size == .lock {
                    LockWidgetPreview(item: item, now: now)
                } else {
                    WidgetPreview(item: item, now: now, sizeKind: size)
                }
                if item.isNew {
                    Text(state.tr("جديد")).font(.caption2.bold()).foregroundColor(.white)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: "2E7CF6")))
                        .padding(8)
                }
            }
            VStack(spacing: 1) {
                Text(item.name).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(sizeFilter == .all ? item.families : size.title)
                    .font(.caption2).foregroundColor(.gray)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { selected = item }
    }
}

struct WidgetDetailView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    let item: WidgetItem
    @State private var activated = false
    private func activateDesign() {
        let d = SharedStore.defaults
        d.set(item.style, forKey: "lamsa.style.\(item.category)")
        d.set(item.colors.first ?? "23272F", forKey: LamsaKeys.themeBG1)
        d.set(item.colors.last ?? "050607", forKey: LamsaKeys.themeBG2)
        state.themeBG1 = item.colors.first ?? state.themeBG1
        state.themeBG2 = item.colors.last ?? state.themeBG2
        WidgetCenter.shared.reloadAllTimelines()
        activated = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    WidgetPreview(item: item).frame(maxWidth: 320)
                    // معاينات الأحجام الحقيقية
                    VStack(alignment: .leading, spacing: 10) {
                        Text("الأحجام المتاحة").font(.headline).foregroundColor(.white)
                        if item.supports(.medium) {
                            sizePreviewLabel("متوسط")
                            WidgetPreview(item: item, sizeKind: .medium)
                        }
                        if item.supports(.large) {
                            sizePreviewLabel("كبير")
                            WidgetPreview(item: item, sizeKind: .large).frame(maxWidth: 320)
                        }
                        if item.supports(.lock) {
                            sizePreviewLabel("شاشة القفل")
                            LockWidgetPreview(item: item)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.name).font(.title2.bold()).foregroundColor(.white)
                            Text("قسم \(item.category) • \(item.families)").font(.caption).foregroundColor(.gray)
                            Text("ابحث عن «\(item.widgetName)» عند الإضافة").font(.caption).foregroundColor(Color(hex: "7EE2B8"))
                        }
                        Spacer()
                        Button { state.toggleFavorite(item.id) } label: {
                            Image(systemName: state.favorites.contains(item.id) ? "heart.fill" : "heart")
                                .font(.title3)
                                .foregroundColor(state.favorites.contains(item.id) ? Color(hex: "F5484D") : .gray)
                                .frame(width: 46, height: 46).glassCard(radius: 15)
                        }.buttonStyle(PressStyle())
                    }
                    Button { activateDesign() } label: {
                        HStack {
                            Image(systemName: activated ? "checkmark.circle.fill" : "wand.and.stars")
                            Text(activated ? "التصميم مفعّل في الويدجت ✅" : "تفعيل هذا التصميم في الويدجت")
                        }
                        .font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(RoundedRectangle(cornerRadius: 17).fill(Color(hex: "0F766E")))
                    }.buttonStyle(PressStyle())
                    Text("التفعيل يطبّق ألوان وستايل هذا التصميم على ويدجت «\(item.widgetName)» الحقيقي.")
                        .font(.caption).foregroundColor(.gray)
                    AddStepsView()
                    Button { dismiss() } label: {
                        Text(state.tr("تمام")).font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(RoundedRectangle(cornerRadius: 17).fill(state.accent))
                    }.buttonStyle(PressStyle())
                }.padding(20)
            }
        }
        .environmentObject(state)
        .presentationDetents([.large])
    }
}

extension WidgetDetailView {
    func sizePreviewLabel(_ title: String) -> some View {
        Text(title).font(.caption.bold()).foregroundColor(.gray)
    }
}

struct AddStepsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("خطوات إضافة الويدجت").font(.headline).foregroundColor(.white)
            Text("كل ويدجت في المعرض موجود فعليًا بنفس الاسم المكتوب في صفحته.")
                .font(.caption).foregroundColor(.gray)
            step(1, "اضغط مطولًا على الشاشة الرئيسية أو شاشة القفل")
            step(2, "اختر «تخصيص» أو علامة + ثم ابحث عن «لمسة»")
            step(3, "اختر الويدجت والحجم: صغير، متوسط، كبير، أو دوائر القفل")
            step(4, "اسحبه لمكانه واضغط «تم»")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).glassCard()
    }
    private func step(_ n: Int, _ text: String) -> some View {
        HStack(spacing: 11) {
            Text("\(n)").font(.caption.bold()).foregroundColor(.white)
                .frame(width: 24, height: 24).background(Circle().fill(Color(hex: "2E7CF6")))
            Text(text).font(.subheadline).foregroundColor(.white.opacity(0.9))
            Spacer()
        }
    }
}

// MARK: - الثيمات الكاملة
struct ThemePack: Identifiable {
    let id = UUID()
    let name: String
    let accent: String
    let colors: [String]
}
enum ThemePacks {
    static let all: [ThemePack] = [
        .init(name: "أسود وفضي", accent: "2E7CF6", colors: ["2A2E36", "050607"]),
        .init(name: "ليلة ذهبية", accent: "D8B25C", colors: ["3A2C12", "0D0903"]),
        .init(name: "زمردي هادئ", accent: "2EC4B6", colors: ["0F3D2E", "04120C"]),
        .init(name: "أزرق سماوي", accent: "38BDF8", colors: ["1D4ED8", "071228"]),
        .init(name: "بنفسجي ملكي", accent: "B565F5", colors: ["581C87", "12051F"]),
        .init(name: "غروب دافئ", accent: "F59E0B", colors: ["9A3412", "1C0A02"]),
        .init(name: "وردي ناعم", accent: "F56B9A", colors: ["831843", "1A0410"]),
        .init(name: "أحمر ليلي", accent: "F5484D", colors: ["7F1D1D", "160303"])
    ]
}

struct ThemesView: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                Text("ثيم كامل بضغطة واحدة: خلفية وويدجت متناسقة")
                    .font(.subheadline).foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(ThemePacks.all) { pack in
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(LinearGradient(colors: pack.colors.map { Color(hex: $0) },
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                            HStack(spacing: 12) {
                                miniWidget(icon: "moon.stars.fill", title: LamsaContent.nextPrayer(at: Date()).name,
                                           value: LamsaContent.timeString(LamsaContent.nextPrayer(at: Date()).date))
                                miniWidget(icon: "bolt.fill", title: "الشحن",
                                           value: UIDevice.current.batteryLevel >= 0
                                               ? "\(Int(UIDevice.current.batteryLevel * 100))٪" : "—")
                                miniWidget(icon: "heart.fill", title: "ذكر اليوم", value: "سبحان الله")
                            }.padding(14)
                        }.frame(height: 128)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pack.name).font(.headline).foregroundColor(.white)
                                Text(state.themeName == pack.name ? "مفعّل الآن" : "خلفية + ويدجت")
                                    .font(.caption).foregroundColor(.gray)
                            }
                            Spacer()
                            Button { state.applyTheme(name: pack.name, accent: pack.accent, colors: pack.colors) } label: {
                                Text(state.themeName == pack.name ? "مفعّل" : "تطبيق")
                                    .font(.subheadline.bold()).foregroundColor(.white)
                                    .padding(.horizontal, 20).padding(.vertical, 10)
                                    .background(Capsule().fill(Color(hex: pack.accent)))
                            }.buttonStyle(PressStyle())
                        }
                    }
                    .padding(14).glassCard()
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 132)
        }
    }
    private func miniWidget(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).foregroundColor(.white)
            Text(value).font(.caption.bold()).foregroundColor(.white).lineLimit(1)
            Text(title).font(.caption2).foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.2), lineWidth: 1))
    }
}

// MARK: - الخلفيات
struct Wallpaper: Identifiable {
    let id: String
    let name: String
    let category: String
    let colors: [String]
    let symbol: String
}
enum Wallpapers {
    static let all: [Wallpaper] = [
        .init(id: "nebula", name: "سديم ليلي", category: "ليلي", colors: ["1E1B4B", "7C3AED", "05030F"], symbol: "sparkles"),
        .init(id: "emerald-mosque", name: "زمردي إسلامي", category: "إسلامي", colors: ["064E3B", "022C22", "010A07"], symbol: "moon.stars.fill"),
        .init(id: "golden-night", name: "ليلة ذهبية", category: "إسلامي", colors: ["3A2C12", "120D04", "050301"], symbol: "moon.fill"),
        .init(id: "ocean-wave", name: "موج المحيط", category: "طبيعة", colors: ["0EA5E9", "1E3A8A", "020617"], symbol: "water.waves"),
        .init(id: "mountain-sunset", name: "غروب الجبال", category: "طبيعة", colors: ["F59E0B", "9A3412", "1C0A02"], symbol: "mountain.2.fill"),
        .init(id: "silver-glass", name: "زجاج فضي", category: "مجرد", colors: ["475569", "111827", "030712"], symbol: "circle.hexagongrid.fill"),
        .init(id: "rose", name: "وردي هادئ", category: "ألوان", colors: ["F9A8D4", "831843", "1A0410"], symbol: "heart.fill"),
        .init(id: "aurora", name: "شفق قطبي", category: "ليلي", colors: ["2EC4B6", "1D4ED8", "020617"], symbol: "wind"),
        .init(id: "crimson", name: "قرمزي", category: "ألوان", colors: ["DC2626", "450A0A", "0F0202"], symbol: "flame.fill"),
        .init(id: "lavender", name: "لافندر", category: "ألوان", colors: ["C4B5FD", "581C87", "12051F"], symbol: "leaf.fill"),
        .init(id: "coffee", name: "قهوة", category: "مجرد", colors: ["92400E", "451A03", "120602"], symbol: "cup.and.saucer.fill"),
        .init(id: "midnight-blue", name: "أزرق منتصف الليل", category: "ليلي", colors: ["2563EB", "0B1026", "02040D"], symbol: "star.fill"),
        .init(id: "desert-dunes", name: "كثبان رملية", category: "طبيعة", colors: ["F59E0B", "92400E", "1C0A02"], symbol: "sun.max.fill"),
        .init(id: "forest-mist", name: "ضباب الغابة", category: "طبيعة", colors: ["22C55E", "14532D", "02120A"], symbol: "tree.fill"),
        .init(id: "crescent-dome", name: "هلال وقبة", category: "إسلامي", colors: ["0F766E", "04211E", "010806"], symbol: "moon.stars.fill"),
        .init(id: "calligraphy-gold", name: "خط ذهبي", category: "إسلامي", colors: ["78350F", "1C0A02", "050301"], symbol: "textformat"),
        .init(id: "galaxy-core", name: "قلب المجرة", category: "ليلي", colors: ["7C3AED", "1E1B4B", "030014"], symbol: "sparkles"),
        .init(id: "neon-grid", name: "شبكة نيون", category: "مجرد", colors: ["06B6D4", "164E63", "020617"], symbol: "grid"),
        .init(id: "glass-prism", name: "منشور زجاجي", category: "مجرد", colors: ["E2E8F0", "475569", "030712"], symbol: "triangle.fill"),
        .init(id: "sunset-pink", name: "غروب وردي", category: "ألوان", colors: ["FB7185", "9F1239", "1A0410"], symbol: "sun.horizon.fill"),
        .init(id: "mint-fresh", name: "نعناعي", category: "ألوان", colors: ["6EE7B7", "065F46", "02120A"], symbol: "leaf.fill"),
        .init(id: "volcano", name: "بركان", category: "طبيعة", colors: ["EF4444", "7F1D1D", "0F0202"], symbol: "flame.fill"),
        .init(id: "deep-sea", name: "أعماق البحر", category: "طبيعة", colors: ["0284C7", "0C4A6E", "010409"], symbol: "drop.fill"),
        .init(id: "royal-purple", name: "بنفسجي ملكي", category: "ألوان", colors: ["A855F7", "581C87", "12051F"], symbol: "crown.fill")
    ]
    static let categories = ["الكل", "طبيعة", "إسلامي", "ليلي", "مجرد", "ألوان"]
}

struct WallpaperArt: View {
    let wallpaper: Wallpaper
    var body: some View {
        ZStack {
            LinearGradient(colors: wallpaper.colors.map { Color(hex: $0) },
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            ForEach(0..<26, id: \.self) { i in
                Circle().fill(.white.opacity(Double(i % 5) * 0.12 + 0.15))
                    .frame(width: i % 4 == 0 ? 3 : 1.6)
                    .offset(x: CGFloat((i * 67) % 220) - 110, y: CGFloat((i * 89) % 340) - 170)
            }
            Circle().fill(.white.opacity(0.10)).frame(width: 240, height: 240)
                .offset(x: 70, y: -120).blur(radius: 30)
            // طبقات جبال/موج مرسومة تعطي عمقًا بدل تدرج مسطح
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                Path { path in
                    path.move(to: CGPoint(x: 0, y: h * 0.78))
                    path.addLine(to: CGPoint(x: w * 0.28, y: h * 0.58))
                    path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.74))
                    path.addLine(to: CGPoint(x: w * 0.78, y: h * 0.55))
                    path.addLine(to: CGPoint(x: w, y: h * 0.72))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                }.fill(Color.black.opacity(0.28))
                Path { path in
                    path.move(to: CGPoint(x: 0, y: h * 0.88))
                    path.addCurve(to: CGPoint(x: w, y: h * 0.84),
                                  control1: CGPoint(x: w * 0.3, y: h * 0.78),
                                  control2: CGPoint(x: w * 0.7, y: h * 0.96))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    path.closeSubpath()
                }.fill(Color.black.opacity(0.42))
                Circle().fill(.white.opacity(0.85))
                    .frame(width: w * 0.16, height: w * 0.16)
                    .position(x: w * 0.72, y: h * 0.20)
                    .blur(radius: 1)
            }
            Image(systemName: wallpaper.symbol)
                .font(.system(size: 64)).foregroundColor(.white.opacity(0.85))
                .shadow(color: .black.opacity(0.4), radius: 12)
        }
    }
}

enum WallpaperDisplayMode: String, CaseIterable {
    case grid, list, carousel
    var title: String {
        switch self {
        case .grid: return "شبكة"
        case .list: return "قائمة"
        case .carousel: return "كامل"
        }
    }
    var icon: String {
        switch self {
        case .grid: return "square.grid.2x2.fill"
        case .list: return "rectangle.stack.fill"
        case .carousel: return "rectangle.portrait.fill"
        }
    }
}

struct WallpapersView: View {
    @EnvironmentObject var state: AppState
    @State private var category = "الكل"
    @State private var search = ""
    @State private var selected: Wallpaper?
    @AppStorage("lamsa.wallpaperMode") private var modeRaw = "grid"
    @State private var carouselIndex = 0
    private var mode: WallpaperDisplayMode { WallpaperDisplayMode(rawValue: modeRaw) ?? .grid }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundColor(.gray)
                    TextField(state.tr("ابحث عن خلفية"), text: $search).foregroundColor(.white).autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
                }.padding(.horizontal, 14).padding(.vertical, 11).glassCard(radius: 16)
                modeSelector
            }.padding(.horizontal, 16)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Wallpapers.categories, id: \.self) { c in
                        Button { category = c; carouselIndex = 0 } label: {
                            Text(c).font(.subheadline.weight(.semibold))
                                .foregroundColor(category == c ? .black : .white)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(Capsule().fill(category == c ? Color.white : Color.white.opacity(0.09)))
                        }.buttonStyle(PressStyle())
                    }
                }.padding(.horizontal, 16)
            }
            switch mode {
            case .grid: gridView
            case .list: listView
            case .carousel: carouselView
            }
        }
        .fullScreenCover(item: $selected) { w in WallpaperDetailView(wallpaper: w) }
    }

    /// محدد طريقة العرض: شبكة / قائمة عريضة / كاروسيل كامل.
    private var modeSelector: some View {
        HStack(spacing: 3) {
            ForEach(WallpaperDisplayMode.allCases, id: \.rawValue) { m in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { modeRaw = m.rawValue }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: m.icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(mode == m ? Color(hex: "4DA3FF") : Color(hex: "C9D1DB"))
                        .frame(width: 38, height: 38)
                        .background(Capsule().fill(mode == m ? Color.black.opacity(0.72) : .clear))
                }.buttonStyle(PressStyle())
                    .accessibilityLabel(m.title)
            }
        }
        .padding(4)
        .background(Capsule().fill(.ultraThinMaterial)
            .overlay(Capsule().stroke(.white.opacity(0.22), lineWidth: 1)))
    }

    private func favButton(_ w: Wallpaper) -> some View {
        Button { state.toggleFavorite("wall-\(w.id)") } label: {
            Image(systemName: state.favorites.contains("wall-\(w.id)") ? "heart.fill" : "heart")
                .foregroundColor(state.favorites.contains("wall-\(w.id)") ? Color(hex: "F5484D") : .gray)
        }.buttonStyle(PressStyle())
    }

    // ١) شبكة عمودين
    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "photo.on.rectangle.angled").font(.system(size: 40)).foregroundColor(.gray)
            Text("ما فيش خلفيات مطابقة").font(.headline).foregroundColor(.white)
        }.frame(maxWidth: .infinity).padding(.top, 80)
    }
    private var gridView: some View {
        ScrollView(showsIndicators: false) {
            if filtered.isEmpty { emptyState }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                ForEach(filtered) { w in
                    VStack(spacing: 8) {
                        ZStack(alignment: .bottomTrailing) {
                            WallpaperArt(wallpaper: w)
                                .frame(height: 300)
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            Text("4K").font(.caption2.bold()).foregroundColor(.white)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Capsule().fill(.black.opacity(0.5))).padding(9)
                        }
                        HStack {
                            Text(w.name).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                            Spacer()
                            favButton(w)
                        }.padding(.horizontal, 4)
                    }.onTapGesture { selected = w }
                }
            }.padding(.horizontal, 16).padding(.bottom, 132)
        }
    }

    // ٢) قائمة كروت عريضة
    private var listView: some View {
        ScrollView(showsIndicators: false) {
            if filtered.isEmpty { emptyState }
            LazyVStack(spacing: 16) {
                ForEach(filtered) { w in
                    ZStack(alignment: .bottom) {
                        WallpaperArt(wallpaper: w)
                            .frame(height: 210)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.name).font(.headline).foregroundColor(.white)
                                Text("\(w.category) • 1290×2796").font(.caption).foregroundColor(.white.opacity(0.8))
                            }
                            Spacer()
                            Text("4K").font(.caption2.bold()).foregroundColor(.white)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Capsule().fill(.black.opacity(0.5)))
                            favButton(w)
                                .padding(8).background(Circle().fill(.black.opacity(0.4)))
                        }
                        .padding(14)
                        .background(LinearGradient(colors: [.clear, .black.opacity(0.65)],
                                                   startPoint: .top, endPoint: .bottom))
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    }
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(.white.opacity(0.16), lineWidth: 1))
                    .onTapGesture { selected = w }
                }
            }.padding(.horizontal, 16).padding(.bottom, 132)
        }
    }

    // ٣) كاروسيل شاشة كاملة بالسحب
    private var carouselView: some View {
        VStack(spacing: 12) {
            if filtered.isEmpty {
                Spacer()
                Text("ما فيش خلفيات مطابقة").foregroundColor(.gray)
                Spacer()
            } else {
                TabView(selection: $carouselIndex) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { idx, w in
                        ZStack(alignment: .bottom) {
                            WallpaperArt(wallpaper: w)
                                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                            VStack(spacing: 3) {
                                Text(Date(), style: .time)
                                    .font(.system(size: 46, weight: .bold, design: .rounded))
                                    .foregroundColor(.white).shadow(radius: 8)
                                Text(LamsaContent.hijriString(Date()))
                                    .font(.caption).foregroundColor(.white.opacity(0.9)).shadow(radius: 6)
                            }.padding(.top, 54)
                            .frame(maxHeight: .infinity, alignment: .top)
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(w.name).font(.headline).foregroundColor(.white)
                                    Text("\(w.category) • جودة عالية 1290×2796")
                                        .font(.caption).foregroundColor(.white.opacity(0.85))
                                }
                                Spacer()
                                favButton(w).padding(9).background(Circle().fill(.black.opacity(0.4)))
                                Button { selected = w } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "arrow.down.circle.fill")
                                        Text("حفظ")
                                    }.font(.subheadline.bold()).foregroundColor(.white)
                                        .padding(.horizontal, 16).padding(.vertical, 10)
                                        .background(Capsule().fill(.ultraThinMaterial))
                                        .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))
                                }.buttonStyle(PressStyle())
                            }
                            .padding(16)
                            .background(LinearGradient(colors: [.clear, .black.opacity(0.7)],
                                                       startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                        }
                        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .stroke(.white.opacity(0.2), lineWidth: 1))
                        .padding(.horizontal, 16)
                        .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                HStack(spacing: 6) {
                    ForEach(filtered.indices, id: \.self) { i in
                        Capsule().fill(i == carouselIndex ? Color.white : Color.white.opacity(0.3))
                            .frame(width: i == carouselIndex ? 20 : 6, height: 6)
                    }
                }
                Text("اسحب يمين ويسار للتنقل • \(min(carouselIndex + 1, filtered.count)) من \(filtered.count)")
                    .font(.caption).foregroundColor(.gray)
            }
        }
        .padding(.bottom, 118)
        .onChange(of: search) { _, _ in carouselIndex = 0 }
        .onChange(of: category) { _, _ in carouselIndex = 0 }
        .onChange(of: modeRaw) { _, _ in
            carouselIndex = min(carouselIndex, max(0, filtered.count - 1))
        }
        .onChange(of: filtered.count) { _, count in
            carouselIndex = min(carouselIndex, max(0, count - 1))
        }
    }

    private var filtered: [Wallpaper] {
        Wallpapers.all.filter {
            (category == "الكل" || $0.category == category)
                && (search.isEmpty || $0.name.contains(search))
        }
    }
}

struct WallpaperDetailView: View {
    @Environment(\.dismiss) var dismiss
    let wallpaper: Wallpaper
    @State private var saved = false
    @State private var message = ""
    var body: some View {
        ZStack {
            WallpaperArt(wallpaper: wallpaper).ignoresSafeArea()
            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundColor(.white)
                            .frame(width: 42, height: 42).background(Circle().fill(.black.opacity(0.4)))
                    }.buttonStyle(PressStyle())
                    Spacer()
                    Text("1290×2796").font(.caption.bold()).foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(.black.opacity(0.4)))
                }.padding(16)
                Spacer()
                VStack(spacing: 3) {
                    Text(Date(), style: .time).font(.system(size: 54, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(LamsaContent.hijriString(Date())).font(.subheadline).foregroundColor(.white.opacity(0.85))
                }
                Spacer()
                if !message.isEmpty {
                    Text(message).font(.subheadline.bold()).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Capsule().fill(.black.opacity(0.55)))
                }
                Button { save() } label: {
                    HStack { Image(systemName: saved ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                        Text(saved ? "تم الحفظ في الصور" : "حفظ في الصور") }
                        .font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 18).fill(.ultraThinMaterial))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.35), lineWidth: 1))
                }.buttonStyle(PressStyle()).padding(20)
            }
        }
    }
    @MainActor private func save() {
        let renderer = ImageRenderer(content: WallpaperArt(wallpaper: wallpaper)
            .frame(width: 430, height: 932))
        renderer.scale = 3
        guard let image = renderer.uiImage else { message = "تعذر إنشاء الخلفية"; return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { message = "اسمح بالوصول للصور من الإعدادات" }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { ok, _ in
                DispatchQueue.main.async {
                    saved = ok
                    message = ok ? "اتحفظت بجودة عالية ✅" : "تعذر الحفظ"
                }
            }
        }
    }
}

// MARK: - صانع الويدجت
struct MakerView: View {
    @EnvironmentObject var state: AppState
    @AppStorage("lamsa.makerText") private var text = "﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾"
    @AppStorage("lamsa.makerFont") private var font = "serif"
    @AppStorage("lamsa.makerColor") private var colorHex = "FFFFFF"
    @AppStorage("lamsa.makerBG") private var bgHex = "1D4ED8"
    @AppStorage("lamsa.makerSize") private var size = 22.0
    @State private var saved = false
    private let colors = ["FFFFFF", "F3D27A", "7EE2B8", "4DA3FF", "F56B9A", "F5484D"]
    private let bgs = ["1D4ED8", "064E3B", "3A2C12", "581C87", "7F1D1D", "111827"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: bgHex), .black],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    ForEach(0..<18, id: \.self) { i in
                        Circle().fill(.white.opacity(0.5)).frame(width: 1.6)
                            .offset(x: CGFloat((i * 61) % 280) - 140, y: CGFloat((i * 43) % 160) - 80)
                    }
                    Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                        .offset(y: -62)
                    Text(text.isEmpty ? "اكتب نصك هنا" : text)
                        .font(makerFont).foregroundColor(Color(hex: colorHex))
                        .multilineTextAlignment(.center).padding(24)
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                }.frame(height: 210)

                VStack(alignment: .leading, spacing: 14) {
                    label("النص")
                    TextField("اكتب آية أو حكمة أو اسمك", text: $text, axis: .vertical)
                        .foregroundColor(.white).padding(13).glassCard(radius: 15)
                    label("الخط")
                    HStack(spacing: 8) {
                        fontChip("نسخي", "serif"); fontChip("عصري", "rounded")
                        fontChip("كلاسيك", "default"); fontChip("أحادي", "mono")
                    }
                    label("لون النص")
                    colorRow(colors, selection: $colorHex)
                    label("الخلفية")
                    colorRow(bgs, selection: $bgHex)
                    label("حجم الخط")
                    Slider(value: $size, in: 15...34).tint(state.accent)
                    Button { save() } label: {
                        Text(saved ? "اتحفظ ✅ أضف ويدجت «ويدجتي المخصص»" : "حفظ في الويدجت")
                            .font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(RoundedRectangle(cornerRadius: 17).fill(state.accent))
                    }.buttonStyle(PressStyle())
                }.padding(16).glassCard()
            }.padding(.horizontal, 16).padding(.bottom, 132)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: text) { _, _ in saved = false }
        .onChange(of: font) { _, _ in saved = false }
        .onChange(of: colorHex) { _, _ in saved = false }
        .onChange(of: bgHex) { _, _ in saved = false }
        .onChange(of: size) { _, _ in saved = false }
        .onAppear { if font == "serif" { font = state.fontStyle == "naskh" ? "serif" : state.fontStyle } }
    }
    private var makerFont: Font {
        switch font {
        case "rounded": return .system(size: size, weight: .semibold, design: .rounded)
        case "mono": return .system(size: size, weight: .medium, design: .monospaced)
        case "default": return .system(size: size, weight: .semibold)
        default: return .system(size: size, weight: .semibold, design: .serif)
        }
    }
    private func label(_ t: String) -> some View {
        Text(t).font(.subheadline.bold()).foregroundColor(.white)
    }
    private func fontChip(_ title: String, _ value: String) -> some View {
        Button { font = value } label: {
            Text(title).font(.subheadline.weight(.semibold))
                .foregroundColor(font == value ? .black : .white)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(Capsule().fill(font == value ? Color.white : Color.white.opacity(0.09)))
        }.buttonStyle(PressStyle())
    }
    private func colorRow(_ list: [String], selection: Binding<String>) -> some View {
        HStack(spacing: 12) {
            ForEach(list, id: \.self) { hex in
                Button { selection.wrappedValue = hex } label: {
                    Circle().fill(Color(hex: hex)).frame(width: 34, height: 34)
                        .overlay(Circle().stroke(.white, lineWidth: selection.wrappedValue == hex ? 2.5 : 0.5))
                }.buttonStyle(PressStyle())
            }
            Spacer()
        }
    }
    private func save() {
        SharedStore.defaults.set(text, forKey: LamsaKeys.customText)
        SharedStore.defaults.set(colorHex, forKey: LamsaKeys.customColor)
        SharedStore.defaults.set(bgHex, forKey: LamsaKeys.customBG)
        SharedStore.defaults.set(font, forKey: LamsaKeys.customFont)
        SharedStore.defaults.set(size, forKey: LamsaKeys.customSize)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaCustom")
        saved = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - صورة وعدّاد
struct PhotoCountdownView: View {
    @EnvironmentObject var state: AppState
    @State private var pickerItem: PhotosPickerItem?
    @State private var image: UIImage?
    @AppStorage("lamsa.countTitle") private var title = "رمضان"
    @State private var date = Calendar.current.date(byAdding: .day, value: 60, to: Date())!
    @State private var saved = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                VStack(spacing: 14) {
                    Text("ويدجت الصورة").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ZStack {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(LinearGradient(colors: [Color(hex: "F59E0B"), Color(hex: "7C2D12")],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                        if let image {
                            Color.clear.overlay(Image(uiImage: image).resizable().scaledToFill()).clipped()
                        } else {
                            VStack(spacing: 7) {
                                Image(systemName: "photo.fill").font(.system(size: 40)).foregroundColor(.white)
                                Text("اختر صورة من مكتبتك").font(.subheadline).foregroundColor(.white.opacity(0.85))
                            }
                        }
                    }.frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Text("اختيار صورة").font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 16).fill(state.accent))
                    }
                }.padding(16).glassCard()

                VStack(spacing: 14) {
                    Text("العدّاد التنازلي").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    let days = max(0, Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0)
                    VStack(spacing: 2) {
                        Text("\(days)").font(.system(size: 52, weight: .bold, design: .rounded)).foregroundColor(.white)
                        Text("يوم على \(title)").font(.subheadline.bold()).foregroundColor(Color(hex: "7EE2B8"))
                    }.frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 22)
                            .fill(LinearGradient(colors: [Color(hex: "0F766E"), Color(hex: "04211E")],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
                    TextField("اسم المناسبة", text: $title)
                        .foregroundColor(.white).padding(13).glassCard(radius: 15)
                    DatePicker("التاريخ", selection: $date, in: Date()..., displayedComponents: .date)
                        .foregroundColor(.white).tint(state.accent)
                    Button { saveCountdown() } label: {
                        Text(saved ? "اتحفظ ✅" : "حفظ في الويدجت")
                            .font(.headline).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 15)
                            .background(RoundedRectangle(cornerRadius: 17).fill(state.accent))
                    }.buttonStyle(PressStyle())
                }.padding(16).glassCard()
            }.padding(.horizontal, 16).padding(.bottom, 132)
        }
        .onChange(of: pickerItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self),
                   let ui = UIImage(data: data) {
                    let scaled = ui.downscaled(maxDimension: 800)
                    image = scaled
                    if let small = scaled.jpegData(compressionQuality: 0.72) {
                        SharedStore.defaults.set(small, forKey: LamsaKeys.photoData)
                        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaPhoto")
                        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaPhotoCountdown")
                    }
                }
            }
        }
        .onAppear {
            if let data = SharedStore.defaults.data(forKey: LamsaKeys.photoData) {
                image = UIImage(data: data)
            }
            if let d = SharedStore.defaults.object(forKey: LamsaKeys.countdownDate) as? Date {
                date = max(d, Date())
            }
        }
    }
    private func saveCountdown() {
        SharedStore.defaults.set(title, forKey: LamsaKeys.countdownTitle)
        SharedStore.defaults.set(date, forKey: LamsaKeys.countdownDate)
        WidgetCenter.shared.reloadTimelines(ofKind: "LamsaPhotoCountdown")
        saved = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

extension UIImage {
    func downscaled(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }
        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}

// MARK: - المفضلة
struct FavoritesView: View {
    @EnvironmentObject var state: AppState
    @State private var selectedWidget: WidgetItem?
    @State private var selectedWall: Wallpaper?
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                let favWidgets = Catalog.items.filter { state.favorites.contains($0.id) }
                let favWalls = Wallpapers.all.filter { state.favorites.contains("wall-\($0.id)") }
                if favWidgets.isEmpty && favWalls.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "heart").font(.system(size: 52)).foregroundColor(.gray)
                        Text("لسه ما فيش مفضلة").font(.headline).foregroundColor(.white)
                        Text("اضغط القلب على أي ويدجت أو خلفية وهتظهر هنا")
                            .font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center)
                    }.padding(.top, 90)
                }
                if !favWidgets.isEmpty {
                    Text("ويدجت مفضلة").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                        ForEach(favWidgets) { item in
                            VStack(spacing: 8) {
                                WidgetPreview(item: item)
                                Text(item.name).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                                    .multilineTextAlignment(.center).lineLimit(2)
                                    .frame(maxWidth: .infinity)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { selectedWidget = item }
                        }
                    }
                }
                if !favWalls.isEmpty {
                    Text("خلفيات مفضلة").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                        ForEach(favWalls) { w in
                            VStack(spacing: 8) {
                                WallpaperArt(wallpaper: w).frame(height: 260)
                                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                Text(w.name).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                                    .multilineTextAlignment(.center).lineLimit(2)
                                    .frame(maxWidth: .infinity)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { selectedWall = w }
                        }
                    }
                }
            }.padding(.horizontal, 16).padding(.bottom, 132)
        }
        .sheet(item: $selectedWidget) { item in WidgetDetailView(item: item) }
        .fullScreenCover(item: $selectedWall) { w in WallpaperDetailView(wallpaper: w) }
    }
}
