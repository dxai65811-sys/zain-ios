import SwiftUI
import AVFoundation
import UIKit

@main struct IdaraApp: App { var body: some Scene { WindowGroup { RootView() } } }

// MARK: - Data

struct Item: Identifiable, Codable, Hashable {
    var id: String; var title: String; var kind: String; var script: String; var caption: String
    var tags: String { kind == "رعب" ? "#قصص_رعب #حكايات_الليل #رعب" : kind == "زمن جميل" ? "#الزمن_الجميل #حكايات #ذكريات" : "#حكايات #اكسبلور" }
}

enum Library {
    static let horror = ["البيت المهجور","باب لا يُفتح","الطابق الثالث عشر","صوت من البئر","المرآة القديمة","قطار منتصف الليل","الغرفة المغلقة","همس الجدران","المقبرة المنسية","الزائر الأخير","درج لا ينتهي","النافذة المضيئة","سر القبو","النداء في الظلام","الصورة المتحركة","القرية الصامتة","مفتاح بلا باب","الظل الطويل","ليلة العاصفة","الرسالة الأخيرة","الكرسي الفارغ"]
    static let zaman = ["حكاية الحارة","قهوة الصباح","راديو الجدة","سوق الجمعة","حوش البيت الكبير","رسائل زمان","ليالي رمضان","السينما القديمة","قطار الذكريات","شجرة التوت","حكايات الجيران","عيد زمان","المدرسة القديمة","بائع الحلوى","نيل زمان"]
    static let extra = ["سر البحار","أسرار التاريخ","حكاية مثل شعبي","لغز الأسبوع","شخصية من زمان","أكلة من التراث","حرفة قديمة","أغنية لا تُنسى","مكان له حكاية","حكمة الجدات","صورة وحكاية","سؤال الجمهور"]
    static var all: [Item] {
        horror.enumerated().map { i,t in Item(id:"h\(i)",title:t,kind:"رعب",script:"في ليلة هادئة، بدأت حكاية \(t). لم يكن أحد يتوقع أن الصمت نفسه كان يخفي سرًا، وأن الخطوة التالية ستغيّر كل شيء. تابع للنهاية لتعرف ما حدث.",caption:"\(t)… النهاية غير متوقعة 😱") }
        + zaman.enumerated().map { i,t in Item(id:"z\(i)",title:t,kind:"زمن جميل",script:"من ذكريات زمان، حكاية \(t). أيام كانت بسيطة، والقلوب أقرب، والتفاصيل الصغيرة تصنع فرحة كبيرة لا تُنسى.",caption:"\(t)… ذكريات ترجعك لزمان 🤎") }
        + extra.enumerated().map { i,t in Item(id:"x\(i)",title:t,kind:"عام",script:"حكاية اليوم: \(t). معلومة وحكاية قصيرة تستحق أن تسمعها للنهاية وتشاركها مع من تحب.",caption:"\(t)… اسمع الحكاية للنهاية") }
    }
    static func normalized(_ s: String) -> String {
        var t = s.lowercased()
        for (a,b) in [("إ","ا"),("أ","ا"),("آ","ا"),("ة","ه"),("ى","ي"),("ؤ","و"),("ئ","ي"),("ـ","")] { t = t.replacingOccurrences(of:a, with:b) }
        return t.unicodeScalars.filter { !(0x064B...0x0652).contains($0.value) }.map(String.init).joined()
    }
}

struct Trend: Identifiable, Hashable { let name: String; let format: String; let tags: String; let sound: String; let cta: String; var id: String { name } }
let trends = [
    Trend(name:"نهاية صادمة",format:"ابدأ بالنتيجة ثم ارجع للبداية",tags:"#نهاية_صادمة #قصص",sound:"صوت ترند قصصي",cta:"اكتب توقعك قبل النهاية 👇"),
    Trend(name:"الجزء الثاني",format:"اختم بسؤال واطلب الجزء الثاني",tags:"#الجزء_الثاني #اكسبلور",sound:"موسيقى تشويق",cta:"لو عايز الجزء التاني اكتب: كمّل 👇"),
    Trend(name:"حكاية في دقيقة",format:"هوك في أول ٣ ثوانٍ",tags:"#حكاية_في_دقيقة",sound:"صوت راوٍ هادئ",cta:"شاركها مع حد بيحب الحكايات 🤎"),
    Trend(name:"ذكريات زمان",format:"صورة قديمة وحنين",tags:"#ذكريات #زمان",sound:"لحن كلاسيكي",cta:"إيه أكتر ذكرى رجعتلك؟ 👇")
]

struct ContentSystem: Identifiable, Hashable { let name: String; let about: String; let sample: String; var id: String { name } }
let contentSystems: [ContentSystem] = [
    ("قصص رعب مصوّرة","رعب ليلي بنهاية صادمة","البيت المهجور"),("حكايات الزمن الجميل","حنين وذكريات دافئة","راديو الجدة"),
    ("رعب تاريخي","أسرار من الماضي المخيف","سر القلعة القديمة"),("أسرار البحار","غموض الأعماق والسفن","سفينة بلا طاقم"),
    ("حقائق مذهلة","معلومة غريبة في دقيقة","حقيقة لا تعرفها"),("قصص الأنبياء والسير","عبرة وحكاية موثقة","حكاية وعبرة"),
    ("أمثال شعبية","أصل المثل وحكايته","أصل المثل"),("ألغاز وذكاء","لغز للجمهور مع الحل","لغز الأسبوع"),
    ("شخصيات تاريخية","سيرة في دقيقة","شخصية غيّرت التاريخ"),("أكلات من التراث","وصفة وحكاية","أكلة الجدات"),
    ("حرف قديمة","مهن بتختفي","آخر صانع"),("أغاني لا تُنسى","حكاية أغنية","حكاية اللحن"),
    ("أماكن لها حكاية","مكان وسره","حي له سر"),("حكمة الجدات","حكمة وتطبيقها","قالت الجدة"),
    ("صورة وحكاية","قصة وراء صورة","الصورة القديمة"),("سؤال الجمهور","تفاعل وتصويت","اختر النهاية"),
    ("تحفيز وتطوير","طاقة لليوم","ابدأ من جديد"),("قصص نجاح","من الصفر للقمة","رحلة نجاح"),
    ("غرائب العالم","أغرب ما حدث","أغرب مكان"),("أسرار الكون","فضاء ودهشة","سر النجوم"),
    ("حيوانات مذهلة","قدرات لا تصدق","أذكى حيوان"),("تاريخ مصر","حضارة وحكايات","سر الفراعنة"),
    ("قصص أطفال","حكاية قبل النوم","الأرنب الشجاع"),("كوميديا خفيفة","موقف يضحك","موقف محرج")
].map { ContentSystem(name:$0.0, about:$0.1, sample:$0.2) }

struct Metrics: Codable { var views = ""; var likes = ""; var followers = ""; var note = "" }

struct Saved: Codable {
    var today: [Item] = Array(Library.all.prefix(3)) + Array(Library.all[21..<23])
    var ready: [String] = []
    var selectedID: String = "h0"
    var appliedTrend: [String:String] = [:]
    var votes: [String:Int] = [:]
    var history: [String] = []
    var drafts: [String:Item] = [:]
    var appearance: String = "داكن"
    var motion: Bool = true
    var motionCards: Bool = true
    var motionPress: Bool = true
    var motionIntro: Bool = true
    var voiceRate: Double = 0.45
    var voiceID: String = ""
    var metrics = Metrics()
    var published: [String:String] = [:]
    var supportID: String = ""
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        today = try c.decodeIfPresent([Item].self, forKey:.today) ?? today
        ready = try c.decodeIfPresent([String].self, forKey:.ready) ?? []
        selectedID = try c.decodeIfPresent(String.self, forKey:.selectedID) ?? "h0"
        appliedTrend = try c.decodeIfPresent([String:String].self, forKey:.appliedTrend) ?? [:]
        votes = try c.decodeIfPresent([String:Int].self, forKey:.votes) ?? [:]
        history = try c.decodeIfPresent([String].self, forKey:.history) ?? []
        drafts = try c.decodeIfPresent([String:Item].self, forKey:.drafts) ?? [:]
        appearance = try c.decodeIfPresent(String.self, forKey:.appearance) ?? "داكن"
        motion = try c.decodeIfPresent(Bool.self, forKey:.motion) ?? true
        motionCards = try c.decodeIfPresent(Bool.self, forKey:.motionCards) ?? true
        motionPress = try c.decodeIfPresent(Bool.self, forKey:.motionPress) ?? true
        motionIntro = try c.decodeIfPresent(Bool.self, forKey:.motionIntro) ?? true
        voiceRate = try c.decodeIfPresent(Double.self, forKey:.voiceRate) ?? 0.45
        voiceID = try c.decodeIfPresent(String.self, forKey:.voiceID) ?? ""
        metrics = try c.decodeIfPresent(Metrics.self, forKey:.metrics) ?? Metrics()
        published = try c.decodeIfPresent([String:String].self, forKey:.published) ?? [:]
        supportID = try c.decodeIfPresent(String.self, forKey:.supportID) ?? ""
    }
}

// MARK: - Store (single owner of state, persisted)

final class Store: ObservableObject {
    @Published var tab = 0
    @Published var today: [Item] { didSet { save() } }
    @Published var ready: Set<String> { didSet { save() } }
    @Published var selected: Item { didSet { save() } }
    @Published var appliedTrend: [String:String] { didSet { save() } }
    @Published var votes: [String:Int] { didSet { save() } }
    @Published var history: Set<String> { didSet { save() } }
    @Published var drafts: [String:Item] { didSet { save() } }
    @Published var appearance: String { didSet { save() } }
    @Published var motion: Bool { didSet { save() } }
    @Published var motionCards: Bool { didSet { save() } }
    @Published var motionPress: Bool { didSet { save() } }
    @Published var motionIntro: Bool { didSet { save() } }
    @Published var showIntro = true
    @Published var voiceRate: Double { didSet { save() } }
    @Published var voiceID: String { didSet { save() } }
    @Published var metrics: Metrics { didSet { save() } }
    @Published var published: [String:String] { didSet { save() } }
    @Published var supportID: String { didSet { save() } }
    @Published var toast = ""
    private var toastTask: Task<Void,Never>?
    private let synth = AVSpeechSynthesizer()
    private var loading = true

    init() {
        let saved: Saved
        if let data = UserDefaults.standard.data(forKey:"idara.v2"),
           let decoded = try? JSONDecoder().decode(Saved.self, from:data), decoded.today.count == 5 {
            saved = decoded
        } else { saved = Saved() }
        today = saved.today
        ready = Set(saved.ready)
        selected = saved.drafts[saved.selectedID] ?? Library.all.first { $0.id == saved.selectedID } ?? saved.today[0]
        appliedTrend = saved.appliedTrend
        votes = saved.votes
        history = Set(saved.history)
        drafts = saved.drafts
        appearance = saved.appearance
        motion = saved.motion
        motionCards = saved.motionCards
        motionPress = saved.motionPress
        motionIntro = saved.motionIntro
        showIntro = saved.motion && saved.motionIntro
        voiceRate = saved.voiceRate
        voiceID = saved.voiceID
        metrics = saved.metrics
        published = saved.published
        supportID = saved.supportID
        loading = false
        if appliedTrend.isEmpty { autoTrend() }
    }

    private func save() {
        guard !loading else { return }
        var s = Saved()
        s.today = today; s.ready = Array(ready); s.selectedID = selected.id
        s.appliedTrend = appliedTrend; s.votes = votes; s.history = Array(history)
        s.drafts = drafts; s.appearance = appearance; s.motion = motion
        s.motionCards = motionCards; s.motionPress = motionPress; s.motionIntro = motionIntro
        s.voiceRate = voiceRate; s.voiceID = voiceID; s.metrics = metrics; s.published = published; s.supportID = supportID
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey:"idara.v2") }
    }

    func show(_ message: String) {
        toast = message
        toastTask?.cancel()
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if !Task.isCancelled { toast = "" }
        }
    }

    var motionConfig: MotionConfig {
        MotionConfig(master: motion, cards: motionCards, press: motionPress, intro: motionIntro)
    }
    var libraryItems: [Item] {
        let base = Library.all.map { drafts[$0.id] ?? $0 }
        let custom = drafts.values.filter { d in !Library.all.contains { $0.id == d.id } }
            .sorted { $0.title < $1.title }
        return base + custom
    }
    func useSystem(_ system: ContentSystem) {
        let item = Item(id:"sys-\(contentSystems.firstIndex(of:system) ?? 0)", title:system.sample, kind:"عام",
            script:"من نظام \(system.name): \(system.about). نبدأ حكاية \(system.sample) بهوك قوي في أول ثلاث ثوانٍ، ثم تصعيد، ونختم بسؤال للجمهور.",
            caption:"\(system.sample)… من نظام \(system.name)")
        drafts[item.id] = item; selected = item; tab = 2
        show("اتفتح نظام «\(system.name)» في الاستوديو")
    }
    func trend(for item: Item) -> Trend? { trends.first { $0.name == appliedTrend[item.id] } }
    func captionPackage(_ item: Item) -> String {
        var parts = [item.caption, item.tags]
        if let t = trend(for:item) { parts += [t.tags, t.cta] }
        return parts.joined(separator:" ")
    }
    func autoTrend() {
        var map: [String:String] = [:]
        for (i,v) in today.enumerated() {
            map[v.id] = v.kind == "رعب" ? trends[i % 2].name : v.kind == "زمن جميل" ? trends[3].name : trends[2].name
        }
        appliedTrend = map
    }
    func applyTrend(_ trend: Trend, to item: Item? = nil) {
        if let item { appliedTrend[item.id] = trend.name; show("اتركّب ترند «\(trend.name)» على \(item.title)") }
        else { for v in today { appliedTrend[v.id] = trend.name }; show("اتركّب ترند «\(trend.name)» على فيديوهات اليوم") }
    }
    @discardableResult
    func replaceInToday(_ item: Item) -> Bool {
        if today.contains(where:{ $0.id == item.id }) { selected = item; show("موجود أصلًا في فيديوهات اليوم"); return false }
        guard let index = today.firstIndex(where:{ $0.kind == item.kind }) else {
            show("«\(item.kind)» لا يدخل مزيج اليوم ٣ رعب + ٢ زمن جميل"); return false
        }
        let old = today[index]
        ready.remove(old.id); appliedTrend.removeValue(forKey:old.id)
        today[index] = item; selected = item; autoTrendKeepingManual()
        show("اتبدل «\(old.title)» بـ«\(item.title)»")
        return true
    }
    private func autoTrendKeepingManual() {
        for (i,v) in today.enumerated() where appliedTrend[v.id] == nil {
            appliedTrend[v.id] = v.kind == "رعب" ? trends[i % 2].name : trends[3].name
        }
    }
    func nextDay() {
        var used = history.union(today.map(\.id))
        func pick(_ kind:String, _ count:Int, from pool:[Item]) -> [Item] {
            Array(pool.filter { $0.kind == kind && !used.contains($0.id) }.prefix(count))
        }
        var horror = pick("رعب",3,from:libraryItems)
        var zaman = pick("زمن جميل",2,from:libraryItems)
        if horror.count < 3 || zaman.count < 2 {
            used = Set(today.map(\.id)); history = []
            horror = pick("رعب",3,from:libraryItems); zaman = pick("زمن جميل",2,from:libraryItems)
            show("خلصت دورة المكتبة، بدأت دورة جديدة بلا تكرار داخلها")
        } else {
            history = used
            show("اتجهز يوم جديد: ٣ رعب + ٢ زمن جميل بلا تكرار")
        }
        today = horror + zaman; ready = []; selected = today[0]; autoTrend()
    }
    func toggleReady(_ item: Item) {
        if ready.contains(item.id) { ready.remove(item.id) } else { ready.insert(item.id) }
    }
    func saveDraft(_ item: Item) {
        drafts[item.id] = item; selected = item
        if let i = today.firstIndex(where:{ $0.id == item.id }) { today[i] = item }
        show("اتحفظت تعديلات «\(item.title)»")
    }
    func speak(_ text: String) {
        if synth.isSpeaking { synth.stopSpeaking(at:.immediate); show("اتوقف الصوت"); return }
        let u = AVSpeechUtterance(string:text)
        u.voice = AVSpeechSynthesisVoice(identifier:voiceID)
            ?? AVSpeechSynthesisVoice(language:"ar-EG") ?? AVSpeechSynthesisVoice(language:"ar-SA")
        u.rate = Float(voiceRate)
        synth.speak(u)
    }
    var weekPlan: [[Item]] {
        let horror = libraryItems.filter { $0.kind == "رعب" }
        let zaman = libraryItems.filter { $0.kind == "زمن جميل" }
        return (0..<7).map { d in
            Array(horror[(d*3)..<min(d*3+3, horror.count)]) + Array(zaman[(d*2)..<min(d*2+2, zaman.count)])
        }
    }
    var voteCandidates: [Item] {
        let pool = libraryItems.filter { !history.contains($0.id) }
        let result = Array(pool.filter { $0.kind == "رعب" }.prefix(2)) + Array(pool.filter { $0.kind == "زمن جميل" }.prefix(1))
        return result.count == 3 ? result : Array(libraryItems.prefix(3))
    }
}

// MARK: - Theme

struct Palette { var bg, card, field, text, sub: Color
    static let dark = Palette(bg:Color(red:0.07,green:0.04,blue:0.10), card:Color.white.opacity(0.06), field:Color.white.opacity(0.10), text:.white, sub:Color.white.opacity(0.65))
    static let light = Palette(bg:Color(red:0.98,green:0.96,blue:0.92), card:.white, field:Color.black.opacity(0.06), text:Color(red:0.12,green:0.08,blue:0.16), sub:Color.black.opacity(0.60))
}
private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.dark }
extension EnvironmentValues { var palette: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } } }

struct Header: View { @Environment(\.palette) var p; let title: String; var sub = ""
    var body: some View { VStack(alignment:.leading,spacing:4){
        Text(title).font(.largeTitle.bold()).foregroundStyle(p.text)
        if !sub.isEmpty { Text(sub).font(.subheadline).foregroundStyle(p.sub) }
    }.frame(maxWidth:.infinity,alignment:.leading).headerMotion() }
}
struct CardView<Content:View>: View { @Environment(\.palette) var p; var index = 0; @ViewBuilder var content: Content
    var body: some View { content.padding(14).frame(maxWidth:.infinity,alignment:.leading)
        .background(p.card,in:RoundedRectangle(cornerRadius:18))
        .cardMotion(index:index) }
}
struct SimLabel: View { let text: String
    var body: some View { Label(text,systemImage:"exclamationmark.triangle.fill").font(.caption.bold()).foregroundStyle(.orange)
        .frame(maxWidth:.infinity,alignment:.leading) }
}
struct FieldStyle: ViewModifier { @Environment(\.palette) var p
    func body(content:Content) -> some View { content.padding(10).foregroundStyle(p.text)
        .background(p.field,in:RoundedRectangle(cornerRadius:10)) }
}
extension View { func field() -> some View { modifier(FieldStyle()) } }

// MARK: - Root + Google Nav Bar (GNav)

struct RootView: View {
    @StateObject var s = Store()
    @Environment(\.colorScheme) var systemScheme
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Namespace var barPill
    let tabs = [("اليوم","house.fill",Color.green),("المكتبة","books.vertical.fill",Color.orange),
                ("الاستوديو","wand.and.stars",Color.pink),("الاكسبلور","flame.fill",Color.red),
                ("المزيد","ellipsis",Color.blue)]
    var isDark: Bool { s.appearance == "داكن" || (s.appearance == "تلقائي" && systemScheme == .dark) }
    var body: some View {
        let p = isDark ? Palette.dark : Palette.light
        ZStack(alignment:.bottom){
            p.bg.ignoresSafeArea()
            Group{ switch s.tab {
                case 0: TodayView(); case 1: LibraryView(); case 2: StudioView(); case 3: ExploreView(); default: MoreView()
            }}.environmentObject(s).padding(.bottom,86)
            .id(s.tab)
            .transition(.asymmetric(
                insertion:.opacity.combined(with:.offset(y:18)),
                removal:.opacity))
            .animation(s.motion && !reduceMotion ? MotionCurve.section : nil, value:s.tab)
            if !s.toast.isEmpty {
                Text(s.toast).font(.footnote.bold()).foregroundStyle(p.text).multilineTextAlignment(.center)
                    .padding(.horizontal,14).padding(.vertical,10)
                    .background(.ultraThinMaterial,in:Capsule()).padding(.horizontal,20).padding(.bottom,92)
                    .transition(.move(edge:.bottom).combined(with:.opacity).combined(with:.scale(scale:0.92)))
            }
            HStack(spacing:4){ ForEach(0..<5,id:\.self){ i in
                Button{
                    if s.motion && !reduceMotion { withAnimation(MotionCurve.bar){ s.tab=i } } else { s.tab=i }
                } label:{
                    HStack(spacing:6){
                        Image(systemName:tabs[i].1)
                            .symbolEffect(.bounce, value:s.tab==i)
                        if s.tab==i { Text(tabs[i].0).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.8)
                            .transition(.opacity.combined(with:.offset(x:-6))) } }
                    .foregroundStyle(s.tab==i ? tabs[i].2 : p.sub)
                    .padding(.horizontal, s.tab==i ? 14 : 10).padding(.vertical,12)
                    .frame(minWidth:44, minHeight:44)
                    .background{
                        if s.tab==i {
                            Capsule().fill(tabs[i].2.opacity(0.18))
                                .matchedGeometryEffect(id:"gnav-pill", in:barPill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .accessibilityLabel(tabs[i].0)
                .accessibilityAddTraits(s.tab==i ? [.isSelected] : [])
            }}.padding(8).background(p.card,in:Capsule())
            .overlay(Capsule().stroke(p.sub.opacity(0.18)))
            .padding(.horizontal,10).padding(.bottom,6)
            if s.showIntro {
                IntroView{
                    if s.motion && !reduceMotion {
                        withAnimation(MotionCurve.section){ s.showIntro = false }
                    } else { s.showIntro = false }
                }
                .environmentObject(s)
                .transition(.opacity.combined(with:.offset(y:-24)))
                .zIndex(10)
            }
        }
        .environment(\.palette,p)
        .environment(\.motionConfig, s.motionConfig)
        .buttonStyle(PressMotionStyle())
        .preferredColorScheme(s.appearance == "تلقائي" ? nil : (isDark ? .dark : .light))
        .environment(\.layoutDirection,.rightToLeft)
        .animation(s.motion && !reduceMotion ? MotionCurve.toast : nil, value:s.toast)
    }
}

// MARK: - Today

struct TodayView: View { @EnvironmentObject var s:Store; @Environment(\.palette) var p
    var duplicates: Bool { Set(s.today.map { Library.normalized($0.title) }).count != s.today.count }
    var readyCount: Int { s.today.filter { s.ready.contains($0.id) }.count }
    var body: some View { ScrollView{ LazyVStack(spacing:14){
        Header(title:"إدارة المحتوى", sub:"٥ فيديوهات اليوم · \(s.today.filter{$0.kind=="رعب"}.count) رعب + \(s.today.filter{$0.kind=="زمن جميل"}.count) زمن جميل")
        SimLabel(text:"النشر التلقائي محاكاة لحد ربط حساب تيك توك ومسار نشر مجرّب")
        ForEach(Array(s.today.enumerated()),id:\.element.id){ i, v in CardView(index:i+1){ VStack(alignment:.leading,spacing:8){
            HStack{ Text(v.title).font(.headline).foregroundStyle(p.text); Spacer()
                Text(v.kind).font(.caption.bold()).foregroundStyle(.orange) }
            Text(v.caption).font(.subheadline).foregroundStyle(p.sub)
            Text("الترند المركّب: \(s.appliedTrend[v.id] ?? "—")").font(.caption).foregroundStyle(.green)
            HStack(spacing:14){
                Button{ if s.motion { withAnimation(MotionCurve.press){ s.toggleReady(v) } } else { s.toggleReady(v) } } label:{
                    Label(s.ready.contains(v.id) ? "جاهز" : "تجهيز",
                          systemImage:s.ready.contains(v.id) ? "checkmark.circle.fill" : "circle")
                        .symbolEffect(.bounce, value:s.ready.contains(v.id))
                }
                Button("في الاستوديو"){ s.selected=v; s.tab=2 }
                Button("نسخ الكابشن والترند"){ UIPasteboard.general.string = s.captionPackage(v); s.show("اتنسخ الكابشن مع هاشتاجات الترند") }
            }.font(.footnote.bold())
        }}}
        CardView(index:6){ VStack(alignment:.leading,spacing:6){
            Text("فحص قبل النشر").font(.headline).foregroundStyle(p.text)
            HStack(spacing:4){ Text("الجاهز:"); AnimatedCount(value:readyCount); Text("من ٥ · الترند:") }
                .font(.subheadline).foregroundStyle(p.sub)
            Text("\(s.today.filter{ s.appliedTrend[$0.id] != nil }.count) من ٥ · \(duplicates ? "⚠️ فيه عناوين مكررة" : "لا عناوين مكررة") · السكربتات: \(s.today.allSatisfy{ $0.script.count > 40 } ? "كاملة" : "فيه سكربت قصير")")
                .font(.subheadline).foregroundStyle(p.sub)
            Button("تجهيز اليوم اللي بعده من المكتبة"){ s.nextDay() }.font(.headline)
        }}
    }.padding(16)}}
}

// MARK: - Library

struct LibraryView: View { @EnvironmentObject var s:Store; @Environment(\.palette) var p
    @State var q = ""; @State var filter = "الكل"
    var items:[Item]{ s.libraryItems.filter{
        (filter=="الكل" || $0.kind==filter) &&
        (q.isEmpty || Library.normalized($0.title + " " + $0.script).contains(Library.normalized(q)))
    }}
    var body: some View { ScrollView{ LazyVStack(spacing:12){
        Header(title:"المكتبة", sub:"\(s.libraryItems.count) عنصرًا · ٢١ رعب + ١٥ زمن جميل + ١٢ عام")
        TextField("ابحث بالعنوان أو السكربت…",text:$q).field()
        HStack{ ForEach(["الكل","رعب","زمن جميل","عام"],id:\.self){ f in
            Button(f){ if s.motion { withAnimation(MotionCurve.bar){ filter=f } } else { filter=f } }
                .font(.footnote.bold()).foregroundStyle(p.text).padding(8)
                .background(filter==f ? Color.orange.opacity(0.35) : p.card, in:Capsule()) } }
        if items.isEmpty { Text("لا نتائج مطابقة").foregroundStyle(p.sub).padding(.top,20) }
        ForEach(Array(items.enumerated()),id:\.element.id){ i, v in CardView(index:i+1){ HStack{
            VStack(alignment:.leading,spacing:2){ Text(v.title).font(.headline).foregroundStyle(p.text)
                Text(v.kind).font(.caption).foregroundStyle(p.sub) }
            Spacer()
            Button("استخدمه النهارده"){ s.replaceInToday(v) }.font(.footnote.bold())
        }}}
    }.padding(16)}}
}

// MARK: - Studio

struct CoverView: View { let title: String; let kind: String
    var body: some View {
        ZStack{
            LinearGradient(colors:[Color(red:0.16,green:0.05,blue:0.28),.black],startPoint:.top,endPoint:.bottom)
            Circle().fill(Color.yellow.opacity(0.9)).frame(width:54,height:54).offset(x:110,y:-230)
            VStack(spacing:14){
                Image(systemName: kind == "رعب" ? "moon.stars.fill" : "book.fill").font(.system(size:44)).foregroundStyle(.yellow).coverPulse()
                Text(title).font(.system(size:40,weight:.bold)).foregroundStyle(.white).multilineTextAlignment(.center).padding(.horizontal,24)
                Text(kind).font(.headline).foregroundStyle(.orange)
                Text("إدارة المحتوى").font(.subheadline.bold()).foregroundStyle(.white.opacity(0.75))
            }
        }.frame(width:360,height:640).clipped()
    }
}

struct StudioView: View { @EnvironmentObject var s:Store; @Environment(\.palette) var p
    @State var title = ""; @State var script = ""; @State var caption = ""; @State var loadedID = ""
    @State var coverURL: URL?; @State var videoURL: URL?; @State var generating = false; @State var genError = ""
    var words: Int { script.split(whereSeparator:{ $0.isWhitespace }).count }
    var hook: Int { min(100, 35 + (title.contains("؟") || title.contains("سر") ? 20 : 5) + (words >= 25 ? 25 : words >= 12 ? 15 : 5) + (caption.contains("النهاية") ? 15 : 5) + (title.count <= 28 ? 5 : 0)) }
    var currentItem: Item { Item(id:s.selected.id,title:title,kind:s.selected.kind,script:script,caption:caption) }
    func load(_ item: Item) { title=item.title; script=item.script; caption=item.caption; loadedID=item.id; coverURL=nil; videoURL=nil; genError="" }
    var body: some View { ScrollView{ LazyVStack(spacing:14){
        Header(title:"الاستوديو", sub:"محرر سكربت · صوت · غلاف · توليد ونشر")
        Menu("اختر فيديو من اليوم"){ ForEach(s.today){ v in Button(v.title){ s.selected=v } } }.font(.headline)
        CardView(index:1){ VStack(alignment:.leading,spacing:10){
            TextField("العنوان",text:$title).field()
            TextField("الكابشن",text:$caption).field()
            TextEditor(text:$script).frame(height:140).scrollContentBackground(.hidden)
                .foregroundStyle(p.text).padding(6).background(p.field,in:RoundedRectangle(cornerRadius:12))
            HStack(spacing:4){ Text("قوة الهوك:"); AnimatedCount(value:hook,suffix:"٪")
                Text("· \(words) كلمة · مدة نطق تقديرية: \(max(8, words*60/130)) ثانية") }
                .font(.subheadline.bold()).foregroundStyle(.green)
            HookBar(percent:hook)
            Text("عناوين بديلة: \(title)… ما حدث بعدها؟ · سر \(title) · لا تشاهد \(title) وحدك")
                .font(.caption).foregroundStyle(p.sub)
            HStack(spacing:14){
                Button("سماع / إيقاف الصوت"){ s.speak(script) }
                Button("حفظ التعديلات"){ s.saveDraft(currentItem) }
            }.font(.footnote.bold())
            HStack{ Text("سرعة الصوت").font(.caption).foregroundStyle(p.sub)
                Slider(value:$s.voiceRate, in:0.35...0.60) }
            Picker("الصوت", selection:$s.voiceID){
                Text("تلقائي (مصري/عربي)").tag("")
                ForEach(AVSpeechSynthesisVoice.speechVoices().filter{ $0.language.hasPrefix("ar") }, id:\.identifier){ v in
                    Text("\(v.name) · \(v.language)").tag(v.identifier) }
            }.foregroundStyle(p.text)
            Text("الأصوات من جهازك؛ العربي/المصري حسب المتاح على الآيفون، وكل صوت تختاره يتحفظ.").font(.caption).foregroundStyle(p.sub)
        }}
        CardView(index:2){ VStack(spacing:12){
            CoverView(title:title.isEmpty ? s.selected.title : title, kind:s.selected.kind)
                .scaleEffect(0.52).frame(width:190,height:340).clipShape(RoundedRectangle(cornerRadius:20))
            HStack(spacing:14){
                Button("تجهيز الغلاف PNG"){ makeCover() }
                if let coverURL { ShareLink(item:coverURL){ Label("مشاركة الغلاف",systemImage:"square.and.arrow.up") } }
            }.font(.footnote.bold())
        }}
        CardView(index:3){ VStack(alignment:.leading,spacing:10){
            Text("التوليد والنشر").font(.headline).foregroundStyle(p.text)
            Text("توليد ملف فيديو عمودي ٧٢٠×١٢٨٠ من السكربت: مشاهد مجمّعة وترجمة على الشاشة، صامت. توليد فيديو ذكاء اصطناعي متحرك غير متاح حاليًا.")
                .font(.subheadline).foregroundStyle(p.sub)
            if generating { ProgressView("بيتولّد الفيديو…") }
            if !genError.isEmpty { Text(genError).font(.caption.bold()).foregroundStyle(.red) }
            HStack(spacing:14){
                Button(generating ? "بيتولّد…" : "توليد فيديو MP4"){ generateVideo() }.disabled(generating)
                if let videoURL { ShareLink(item:videoURL){ Label("مشاركة الفيديو",systemImage:"square.and.arrow.up") } }
            }.font(.footnote.bold())
            SimLabel(text:"النشر المباشر التلقائي محاكاة؛ النشر الحقيقي يدوي من حزمة النشر دي")
            HStack(spacing:14){
                Button("نسخ حزمة النشر"){ UIPasteboard.general.string = s.captionPackage(currentItem); s.show("اتنسخت حزمة النشر") }
                Link("فتح تيك توك للرفع", destination:URL(string:"https://www.tiktok.com/upload")!)
            }.font(.footnote.bold())
            TextField("رابط النشر بعد ما تنشر", text:Binding(
                get:{ s.published[s.selected.id] ?? "" },
                set:{ s.published[s.selected.id] = $0 })).field()
                .keyboardType(.URL).autocorrectionDisabled()
        }}
    }.padding(16)}
    .onAppear{ if loadedID != s.selected.id { load(s.drafts[s.selected.id] ?? s.selected) } }
    .onChange(of:s.selected.id){ _, _ in load(s.drafts[s.selected.id] ?? s.selected) } }
    @MainActor func makeCover() {
        let renderer = ImageRenderer(content:CoverView(title:title.isEmpty ? s.selected.title : title, kind:s.selected.kind))
        renderer.scale = 3
        guard let image = renderer.uiImage, let data = image.pngData() else { s.show("تعذّر تجهيز الغلاف"); return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Idara-cover-\(s.selected.id).png")
        do { try data.write(to:url); coverURL = url; s.show("اتجهز الغلاف ١٠٨٠×١٩٢٠") }
        catch { s.show("تعذّر حفظ الغلاف") }
    }
    func generateVideo() {
        generating = true; genError = ""; videoURL = nil
        let item = currentItem
        Task {
            do { let url = try await VideoExporter.export(item:item)
                await MainActor.run { videoURL = url; generating = false; s.show("اتولّد الفيديو") } }
            catch { await MainActor.run { generating = false; genError = "تعذّر توليد الفيديو، جرّب تاني" } }
        }
    }
}

// MARK: - Video export (assembled scenes + burned subtitles, silent)

enum VideoExporter {
    enum ExportError: Error { case failed }
    static func export(item: Item) async throws -> URL {
        try await Task.detached(priority:.userInitiated){ try render(item:item) }.value
    }
    private static func render(item: Item) throws -> URL {
        let width = 720, height = 1280, fps: Int32 = 24, seconds = 15
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Idara-\(item.id).mp4")
        try? FileManager.default.removeItem(at:url)
        let writer = try AVAssetWriter(outputURL:url, fileType:.mp4)
        let input = AVAssetWriterInput(mediaType:.video, outputSettings:[
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input, sourcePixelBufferAttributes:[
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height])
        guard writer.canAdd(input) else { throw ExportError.failed }
        writer.add(input)
        guard writer.startWriting() else { throw ExportError.failed }
        writer.startSession(atSourceTime:.zero)
        let words = item.script.split(whereSeparator:{ $0.isWhitespace }).map(String.init)
        let chunks = stride(from:0, to:max(words.count,1), by:max(1, words.count/5)).map {
            words[$0..<min($0 + max(1, words.count/5), words.count)].joined(separator:" ")
        }
        for frame in 0..<(fps * Int32(seconds)) {
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval:0.01) }
            guard let pool = adaptor.pixelBufferPool else { throw ExportError.failed }
            var buffer: CVPixelBuffer?
            guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let pixelBuffer = buffer
            else { throw ExportError.failed }
            draw(into:pixelBuffer, item:item, chunk:chunks[min(chunks.count-1, Int(frame) * chunks.count / Int(fps * Int32(seconds)))],
                 progress:Double(frame)/Double(fps * Int32(seconds)), width:width, height:height)
            guard adaptor.append(pixelBuffer, withPresentationTime:CMTime(value:Int64(frame), timescale:fps))
            else { throw ExportError.failed }
        }
        input.markAsFinished()
        let semaphore = DispatchSemaphore(value:0)
        writer.finishWriting { semaphore.signal() }
        semaphore.wait()
        guard writer.status == .completed else { throw ExportError.failed }
        return url
    }
    private static func draw(into buffer: CVPixelBuffer, item: Item, chunk: String, progress: Double, width: Int, height: Int) {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer),
              let ctx = CGContext(data:base, width:width, height:height, bitsPerComponent:8,
                bytesPerRow:CVPixelBufferGetBytesPerRow(buffer), space:CGColorSpaceCreateDeviceRGB(),
                bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return }
        ctx.translateBy(x:0, y:CGFloat(height)); ctx.scaleBy(x:1, y:-1)
        UIGraphicsPushContext(ctx)
        let colors = [UIColor(red:0.16,green:0.05,blue:0.28,alpha:1).cgColor, UIColor.black.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(), colors:colors, locations:[0,1]) {
            ctx.drawLinearGradient(gradient, start:.zero, end:CGPoint(x:0,y:height), options:[])
        }
        ctx.setFillColor(UIColor.systemYellow.withAlphaComponent(0.9).cgColor)
        ctx.fillEllipse(in:CGRect(x:560, y:90, width:80, height:80))
        func text(_ value:String, y:CGFloat, size:CGFloat, weight:UIFont.Weight, color:UIColor, height h:CGFloat) {
            let style = NSMutableParagraphStyle(); style.alignment = .center
            (value as NSString).draw(in:CGRect(x:40,y:y,width:CGFloat(width-80),height:h), withAttributes:[
                .font:UIFont.systemFont(ofSize:size, weight:weight), .foregroundColor:color, .paragraphStyle:style])
        }
        text(item.kind, y:150, size:34, weight:.bold, color:.systemOrange, height:50)
        text(item.title, y:220, size:64, weight:.bold, color:.white, height:220)
        text(chunk, y:560, size:42, weight:.semibold, color:UIColor.white.withAlphaComponent(0.92), height:300)
        text("إدارة المحتوى", y:1120, size:30, weight:.bold, color:UIColor.white.withAlphaComponent(0.75), height:44)
        ctx.setFillColor(UIColor.white.withAlphaComponent(0.25).cgColor)
        ctx.fill(CGRect(x:40, y:1210, width:CGFloat(width-80), height:8))
        ctx.setFillColor(UIColor.systemOrange.cgColor)
        ctx.fill(CGRect(x:40, y:1210, width:CGFloat(width-80)*progress, height:8))
        UIGraphicsPopContext()
    }
}

// MARK: - Explore

struct ExploreView: View { @EnvironmentObject var s:Store; @Environment(\.palette) var p
    var body: some View { ScrollView{ LazyVStack(spacing:14){
        Header(title:"الاكسبلور والترندات", sub:"بيركّب أنسب ترند تلقائيًا، وتقدر تغيّره يدويًا")
        SimLabel(text:"الترندات قاعدة مدمجة، مش بيانات حية من تيك توك")
        ForEach(Array(trends.enumerated()),id:\.element.id){ i, t in CardView(index:i+1){ VStack(alignment:.leading,spacing:6){
            Text(t.name).font(.headline).foregroundStyle(p.text)
            Text(t.format).font(.subheadline).foregroundStyle(p.sub)
            Text("\(t.tags) · \(t.sound)").font(.caption).foregroundStyle(.green)
            HStack(spacing:14){
                Button("ركّبه على المختار"){ s.applyTrend(t, to:s.selected) }
                Button("ركّبه على اليوم كله"){ s.applyTrend(t) }
            }.font(.footnote.bold())
        }}}
        CardView(index:5){ VStack(alignment:.leading,spacing:8){
            Text("بنك الهاشتاجات والأصوات").font(.headline).foregroundStyle(p.text)
            ForEach(trends){ t in HStack{
                VStack(alignment:.leading,spacing:2){
                    Text(t.tags).font(.caption).foregroundStyle(.green)
                    Text(t.sound).font(.caption).foregroundStyle(p.sub) }
                Spacer()
                Button("نسخ"){ UIPasteboard.general.string = "\(t.tags) \(t.cta)"; s.show("اتنسخت الهاشتاجات ودعوة التعليقات") }
                    .font(.footnote.bold()) } }
            Text("اقتراح محتوى: ابدأ بسؤال، اختم بطلب الجزء الثاني، وثبّت تعليق التصويت.").font(.caption).foregroundStyle(p.sub)
        }}
        Button("إعادة التركيب التلقائي على فيديوهات اليوم"){ s.autoTrend(); s.show("اتركّب الترند تلقائيًا") }.font(.headline)
        CardView(index:6){ VStack(alignment:.leading,spacing:6){
            Text("أفضل وقت نشر (تقديري)").font(.headline).foregroundStyle(p.text)
            Text("السبت–الأربعاء: ٧–١٠ مساءً · الخميس والجمعة: ٩–١٢ مساءً").font(.subheadline).foregroundStyle(p.sub)
            SimLabel(text:"تقدير عام، مش من بيانات حسابك") } }
    }.padding(16)}}
}

// MARK: - More

struct MoreView: View { @EnvironmentObject var s:Store; @Environment(\.palette) var p
    @State var page = "أنظمة المحتوى"; @State var comment = ""; @State var parts = 3
    @State var csvURL: URL?
    var reply: String {
        if comment.contains("الجزء") { return "الجزء التاني بكرة في نفس الميعاد 🔥" }
        if comment.contains("خفت") || comment.contains("رعب") { return "ولسه اللي جاي أخوف 😱" }
        if comment.contains("زمان") || comment.contains("ذكريات") { return "ذكريات زمان ما تتنسيش 🤎" }
        return "شكرًا لدعمك، القصة الجاية أقوى 🤎"
    }
    var classification: String {
        if comment.contains("الجزء") { return "طلب جزء تاني" }
        if comment.contains("خفت") || comment.contains("رعب") { return "تفاعل خوف" }
        if comment.contains("زمان") || comment.contains("ذكريات") { return "حنين وذكريات" }
        return "عام"
    }
    var winner: Item? { s.voteCandidates.max { (s.votes[$0.id] ?? 0) < (s.votes[$1.id] ?? 0) } }
    var body: some View { ScrollView{ LazyVStack(spacing:14){
        Header(title:"المزيد")
        ScrollView(.horizontal,showsIndicators:false){ HStack{
            ForEach(["أنظمة المحتوى","المسلسلات والتصويت","التعليقات","الأداء","الدعم والإعدادات"],id:\.self){ name in
                Button(name){ if s.motion { withAnimation(MotionCurve.bar){ page=name } } else { page=name } }
                    .font(.footnote.bold()).foregroundStyle(p.text).padding(10)
                    .background(page==name ? Color.blue.opacity(0.35) : p.card, in:Capsule()) } } }
        if page == "أنظمة المحتوى" {
            Text("\(contentSystems.count) نظام محتوى · اختر نظامًا ويتفتح في الاستوديو بسكربت جاهز للتعديل، ويتحفظ في مكتبتك")
                .font(.subheadline).foregroundStyle(p.sub).frame(maxWidth:.infinity,alignment:.leading)
            ForEach(Array(contentSystems.enumerated()),id:\.element.id){ i, system in
                CardView(index:i+1){ HStack{
                    VStack(alignment:.leading,spacing:2){
                        Text(system.name).font(.headline).foregroundStyle(p.text)
                        Text(system.about).font(.caption).foregroundStyle(p.sub) }
                    Spacer()
                    Button("استخدمه"){ s.useSystem(system) }.font(.footnote.bold())
                }} }
        } else if page == "المسلسلات والتصويت" {
            CardView{ VStack(alignment:.leading,spacing:8){
                Text("مولّد مسلسل: \(s.selected.title)").font(.headline).foregroundStyle(p.text)
                Stepper("عدد الأجزاء: \(parts)", value:$parts, in:2...5).foregroundStyle(p.text)
                ForEach(1...parts,id:\.self){ i in
                    Text("الجزء \(i): \(i==1 ? "البداية والهوك" : i==parts ? "النهاية المشوّقة وكشف السر" : "في الجزء اللي فات… والتصعيد")")
                        .font(.subheadline).foregroundStyle(p.sub) }
                HStack(spacing:14){
                    Button("نسخ خطة المسلسل"){
                        UIPasteboard.general.string = (1...parts).map { "الجزء \($0): \(s.selected.title)" }.joined(separator:"\n")
                        s.show("اتنسخت خطة المسلسل") }
                    Button("وضع القصة في اليوم"){ s.replaceInToday(s.selected) }
                }.font(.footnote.bold())
            }}
            CardView{ VStack(alignment:.leading,spacing:8){
                Text("تصويت الجمهور على القصة الجاية").font(.headline).foregroundStyle(p.text)
                ForEach(s.voteCandidates){ v in HStack{
                    Text(v.title).foregroundStyle(p.text); Spacer()
                    Stepper("\(s.votes[v.id] ?? 0)", value:Binding(
                        get:{ s.votes[v.id] ?? 0 }, set:{ s.votes[v.id] = max(0,$0) }), in:0...100000)
                        .fixedSize().foregroundStyle(p.text)
                }}
                if let winner, (s.votes[winner.id] ?? 0) > 0 {
                    Text("الفائزة حاليًا: \(winner.title)").font(.subheadline.bold()).foregroundStyle(.green)
                    Button("اعتماد الفائزة في اليوم"){ s.replaceInToday(winner) }.font(.footnote.bold())
                }
                Button("تصفير التصويت"){ s.votes = [:]; s.show("اتصفّر التصويت") }.font(.footnote.bold())
                SimLabel(text:"أدخل الأعداد الحقيقية من المنصة؛ التصويت الحقيقي على تيك توك")
            }}
        } else if page == "التعليقات" {
            CardView{ VStack(alignment:.leading,spacing:8){
                Text("تصنيف تعليق وردود جاهزة").font(.headline).foregroundStyle(p.text)
                TextField("الصق التعليق…",text:$comment).field()
                Text("التصنيف: \(classification) · الرد: \(reply)").font(.subheadline).foregroundStyle(p.sub)
                Button("نسخ الرد"){ UIPasteboard.general.string = reply; s.show("اتنسخ الرد المصنّف") }
                    .font(.footnote.bold())
            }}
        } else if page == "الأداء" {
            CardView{ VStack(alignment:.leading,spacing:10){
                Text("الأداء").font(.headline).foregroundStyle(p.text)
                SimLabel(text:"لا أرقام وهمية: أدخل أرقامك الحقيقية من تحليلات تيك توك")
                TextField("المشاهدات",text:$s.metrics.views).field().keyboardType(.numberPad)
                TextField("الإعجاب",text:$s.metrics.likes).field().keyboardType(.numberPad)
                TextField("المتابعون",text:$s.metrics.followers).field().keyboardType(.numberPad)
                TextField("ملاحظة",text:$s.metrics.note).field()
                HStack(spacing:14){
                    Button("تجهيز CSV"){ makeCSV() }
                    if let csvURL { ShareLink(item:csvURL){ Label("مشاركة CSV",systemImage:"square.and.arrow.up") } }
                }.font(.footnote.bold())
            }}
        } else {
            CardView{ VStack(alignment:.leading,spacing:10){
                Text("الإعدادات").font(.headline).foregroundStyle(p.text)
                Picker("المظهر", selection:$s.appearance){
                    ForEach(["داكن","فاتح","تلقائي"],id:\.self){ Text($0) }
                }.pickerStyle(.segmented)
                Toggle("نظام الحركة الكامل", isOn:$s.motion).foregroundStyle(p.text)
                Toggle("حركة البطاقات والقوالب", isOn:$s.motionCards).foregroundStyle(p.text).disabled(!s.motion)
                Toggle("حركة الضغط والهابتك", isOn:$s.motionPress).foregroundStyle(p.text).disabled(!s.motion)
                Toggle("الانترو عند الفتح", isOn:$s.motionIntro).foregroundStyle(p.text).disabled(!s.motion)
                Button("إعادة تشغيل الانترو"){ s.showIntro = true }.font(.footnote.bold()).disabled(!s.motion || !s.motionIntro)
                Text("الحركة بتقف تلقائيًا مع تقليل الحركة في إعدادات الآيفون.").font(.caption).foregroundStyle(p.sub)
            }}
            CardView{ VStack(alignment:.leading,spacing:8){
                Text("الدعم ومصادر التصميم").font(.headline).foregroundStyle(p.text)
                Text("الأسئلة الشائعة: النشر اليدوي من الاستوديو ← حزمة النشر. الفيديو المولّد صامت بمشاهد مجمّعة وترجمة. الترندات قاعدة مدمجة لا بيانات حية. بياناتك محفوظة على جهازك.")
                    .font(.subheadline).foregroundStyle(p.sub)
                if s.supportID.isEmpty {
                    Button("إنشاء طلب دعم"){ s.supportID = "IDARA-\(Int.random(in:1000...9999))"; s.show("اتعمل طلب الدعم") }
                        .font(.footnote.bold())
                } else { Text("طلب الدعم: \(s.supportID)").font(.subheadline.bold()).foregroundStyle(.green) }
                Text("مصادر التصميم: نظام المعاينة المعتمد؛ البار Google Nav Bar (GNav)؛ أنماط shadcn/ui وFramework7 وcmdk وSonner وNumberFlow مكيّفة أصلية في SwiftUI (مش مستوردة كحزم ويب)؛ أيقونات SF Symbols بنظام Apple HIG؛ نظام حركة كامل: بطاقات وقوالب متدرجة عند الظهور وتتسلّح من جديد مع التمرير وتبديل الأقسام، انتقالات أقسام، حبة بار متنقلة، ضغط وهابتك على كل ما يُضغط، عدّادات متحركة، شريط قوة هوك متحرك، وانترو سينمائي قابل للتخطي — قيم spring بنظام Emil Kowalski وتدرّج GSAP منقول من معاينة الموقع ومكيّف أصلية في SwiftUI (مش مستورد)، وبيقف مع تقليل الحركة في الجهاز؛ مراجعة Impeccable ضد شكل AI. الأيقونة الكحلي من ملفك. النشر وربط الحسابات والأداء والترندات الحية محاكاة موسومة لحد حساب تيك توك ومسار نشر مجرّب.")
                    .font(.subheadline).foregroundStyle(p.sub)
                Text("إدارة المحتوى 1.2").font(.caption).foregroundStyle(p.sub)
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.footnote.bold()).foregroundStyle(.orange)
            }}
        }
        CardView(index:4){ VStack(alignment:.leading,spacing:6){
            Text("خطة الأسبوع ٧×٥ (بلا تكرار)").font(.headline).foregroundStyle(p.text)
            ForEach(Array(s.weekPlan.enumerated()),id:\.offset){ day, items in
                Text("يوم \(day+1): \(items.map(\.title).joined(separator:" · "))")
                    .font(.caption).foregroundStyle(p.sub) }
        }}
    }.padding(16)}}
    func makeCSV() {
        let csv = "المشاهدات,الإعجاب,المتابعون,ملاحظة\n\(s.metrics.views),\(s.metrics.likes),\(s.metrics.followers),\(s.metrics.note)\n"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Idara-performance.csv")
        do { try csv.write(to:url, atomically:true, encoding:.utf8); csvURL = url; s.show("اتجهز ملف الأداء") }
        catch { s.show("تعذّر تجهيز الملف") }
    }
}
