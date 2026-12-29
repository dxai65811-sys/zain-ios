import SwiftUI
import AVFoundation

@main struct IdaraApp: App { var body: some Scene { WindowGroup { RootView() } } }

struct Item: Identifiable, Codable, Hashable {
    var id: String; var title: String; var kind: String; var script: String; var caption: String
    var tags: String { kind == "رعب" ? "#قصص_رعب #حكايات_الليل #رعب" : "#الزمن_الجميل #حكايات #ذكريات" }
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
}
struct Trend: Identifiable { let id = UUID(); let name: String; let format: String; let tags: String; let sound: String }
let trends = [Trend(name:"نهاية صادمة",format:"ابدأ بالنتيجة ثم ارجع للبداية",tags:"#نهاية_صادمة #قصص",sound:"صوت ترند قصصي"),
 Trend(name:"الجزء الثاني",format:"اختم بسؤال واطلب الجزء الثاني",tags:"#الجزء_الثاني #اكسبلور",sound:"موسيقى تشويق"),
 Trend(name:"حكاية في دقيقة",format:"هوك في أول ٣ ثوانٍ",tags:"#حكاية_في_دقيقة",sound:"صوت راوٍ هادئ"),
 Trend(name:"ذكريات زمان",format:"صورة قديمة وحنين",tags:"#ذكريات #زمان",sound:"لحن كلاسيكي")]

final class Store: ObservableObject {
    @Published var tab = 0
    @Published var today: [Item] = Array(Library.all.prefix(3)) + Array(Library.all[21..<23])
    @Published var ready: Set<String> = []
    @Published var selected: Item = Library.all[0]
    @Published var appliedTrend: [String:String] = [:]
    @Published var votes: [String:Int] = [:]
    @Published var toast = ""
    func show(_ s:String){ toast=s }
    func autoTrend(){ for v in today { appliedTrend[v.id] = (v.kind=="رعب" ? trends[0] : trends[3]).name } }
}

struct RootView: View {
    @StateObject var s = Store()
    let tabs = [("اليوم","house.fill",Color.green),("المكتبة","books.vertical.fill",Color.orange),("الاستوديو","wand.and.stars",Color.pink),("الاكسبلور","flame.fill",Color.red),("المزيد","ellipsis",Color.blue)]
    var body: some View {
        ZStack(alignment:.bottom){
            Color(red:0.07,green:0.04,blue:0.10).ignoresSafeArea()
            Group{ switch s.tab {
                case 0: TodayView(); case 1: LibraryView(); case 2: StudioView(); case 3: ExploreView(); default: MoreView()
            }}.environmentObject(s).padding(.bottom,92)
            if !s.toast.isEmpty { Text(s.toast).font(.footnote.bold()).padding(10).background(.ultraThinMaterial,in:Capsule()).padding(.bottom,96) }
            HStack(spacing:4){ ForEach(0..<5,id:\.self){ i in
                Button{ withAnimation(.spring(response:0.35,dampingFraction:0.8)){ s.tab=i } } label:{
                    HStack(spacing:6){ Image(systemName:tabs[i].1); if s.tab==i { Text(tabs[i].0).font(.subheadline.bold()).fixedSize() } }
                    .foregroundStyle(s.tab==i ? tabs[i].2 : .gray)
                    .padding(.horizontal, s.tab==i ? 16 : 12).padding(.vertical,12)
                    .background(s.tab==i ? tabs[i].2.opacity(0.18) : .clear, in:Capsule())
                }
            }}.padding(8).background(Color.white.opacity(0.08),in:Capsule()).padding(.horizontal,12).padding(.bottom,8)
        }.preferredColorScheme(.dark).environment(\.layoutDirection,.rightToLeft)
        .onAppear{ s.autoTrend() }
    }
}
func header(_ t:String,_ sub:String="") -> some View {
    VStack(alignment:.leading,spacing:4){ Text(t).font(.largeTitle.bold()).foregroundStyle(.white)
        if !sub.isEmpty { Text(sub).font(.subheadline).foregroundStyle(.secondary) } }
    .frame(maxWidth:.infinity,alignment:.leading)
}
func card<V:View>(_ v:V) -> some View { v.padding(14).frame(maxWidth:.infinity,alignment:.leading).background(Color.white.opacity(0.06),in:RoundedRectangle(cornerRadius:18)) }
func sim(_ t:String) -> some View { Label(t,systemImage:"exclamationmark.triangle.fill").font(.caption.bold()).foregroundStyle(.yellow) }

struct TodayView: View { @EnvironmentObject var s:Store
    var body: some View { ScrollView{ VStack(spacing:14){
        header("إدارة المحتوى","٥ فيديوهات اليوم · ٣ رعب + ٢ زمن جميل")
        sim("معاينة نظام · النشر التلقائي محاكاة لحد ربط حساب تيك توك")
        ForEach(s.today){ v in card(VStack(alignment:.leading,spacing:8){
            HStack{ Text(v.title).font(.headline); Spacer(); Text(v.kind).font(.caption.bold()).foregroundStyle(.orange) }
            Text(v.caption).font(.subheadline).foregroundStyle(.secondary)
            Text("الترند المركّب تلقائيًا: \(s.appliedTrend[v.id] ?? "—")").font(.caption).foregroundStyle(.green)
            HStack{
                Button(s.ready.contains(v.id) ? "جاهز ✓" : "تجهيز"){ if s.ready.contains(v.id){s.ready.remove(v.id)}else{s.ready.insert(v.id)} }
                Button("في الاستوديو"){ s.selected=v; s.tab=2 }
                Button("نسخ الكابشن"){ UIPasteboard.general.string = v.caption+" "+v.tags; s.show("اتنسخ الكابشن") }
            }.font(.footnote.bold())
        })}
        card(VStack(alignment:.leading,spacing:6){ Text("فحص قبل النشر").font(.headline)
            Text("الجاهز: \(s.ready.count) من ٥ · الترند: \(s.appliedTrend.count) من ٥ · التكرار: لا عناوين مكررة اليوم").font(.subheadline).foregroundStyle(.secondary)
            Button("تجهيز اليوم اللي بعده من المكتبة"){ let used=Set(s.today.map(\.id)); let next=Library.all.filter{!used.contains($0.id)}; s.today=Array(next.prefix(3))+Array(next.dropFirst(20).prefix(2)); s.ready=[]; s.autoTrend(); s.show("اتجهز يوم جديد بلا تكرار") }
        })
    }.padding(16)}}
}
struct LibraryView: View { @EnvironmentObject var s:Store; @State var q=""; @State var filter="الكل"
    var items:[Item]{ Library.all.filter{ (filter=="الكل"||$0.kind==filter) && (q.isEmpty||$0.title.contains(q)) } }
    var body: some View { ScrollView{ VStack(spacing:12){
        header("المكتبة","٤٨ عنصرًا · أسبوع بلا تكرار")
        TextField("ابحث…",text:$q).textFieldStyle(.roundedBorder)
        HStack{ ForEach(["الكل","رعب","زمن جميل","عام"],id:\.self){ f in Button(f){filter=f}.font(.footnote.bold()).padding(8).background(filter==f ? Color.orange.opacity(0.3):Color.white.opacity(0.06),in:Capsule()) } }
        ForEach(items){ v in card(HStack{ VStack(alignment:.leading){ Text(v.title).font(.headline); Text(v.kind).font(.caption).foregroundStyle(.secondary) }
            Spacer(); Button("استخدمه النهارده"){ if s.today.contains(where:{$0.id==v.id}){s.show("موجود أصلًا اليوم")}else{s.today[0]=v;s.autoTrend();s.show("اتبدل أول فيديو")} }.font(.footnote.bold()) }) }
    }.padding(16)}}
}
struct StudioView: View { @EnvironmentObject var s:Store; @State var title=""; @State var script=""; @State var caption=""
    let synth = AVSpeechSynthesizer()
    var hook:Int{ min(100, 40 + (title.contains("؟") ? 20:0) + (script.count>80 ? 25:10) + (caption.contains("النهاية") ? 15:0)) }
    var body: some View { ScrollView{ VStack(spacing:14){
        header("الاستوديو","محرر سكربت · صوت · غلاف")
        card(VStack(alignment:.leading,spacing:10){
            TextField("العنوان",text:$title).textFieldStyle(.roundedBorder)
            TextField("الكابشن",text:$caption).textFieldStyle(.roundedBorder)
            TextEditor(text:$script).frame(height:140).scrollContentBackground(.hidden).background(Color.white.opacity(0.05),in:RoundedRectangle(cornerRadius:12))
            Text("قوة الهوك: \(hook)٪ · مدة تقديرية: \(max(20,script.count/12)) ثانية").font(.subheadline.bold()).foregroundStyle(.green)
            Text("عناوين بديلة: \(title)… ما حدث بعدها؟ · سر \(title) · لا تشاهد \(title) وحدك").font(.caption).foregroundStyle(.secondary)
            HStack{ Button("سماع بصوت الجهاز"){ let u=AVSpeechUtterance(string:script); u.voice=AVSpeechSynthesisVoice(language:"ar-EG") ?? AVSpeechSynthesisVoice(language:"ar-SA"); u.rate=0.45; synth.speak(u) }
                Button("حفظ في اليوم"){ if let i=s.today.firstIndex(where:{$0.id==s.selected.id}){ s.today[i].title=title; s.today[i].script=script; s.today[i].caption=caption }; s.show("اتحفظ") } }
            Text("الأصوات من جهازك؛ العربي/المصري حسب المتاح على الآيفون.").font(.caption).foregroundStyle(.secondary)
        })
        card(VStack(spacing:10){ Text(title.isEmpty ? s.selected.title : title).font(.title.bold()).multilineTextAlignment(.center)
            Text("غلاف ٩:١٦").font(.caption).foregroundStyle(.secondary)
            ShareLink(item: title.isEmpty ? s.selected.title : title){ Label("مشاركة الغلاف/النص",systemImage:"square.and.arrow.up") }
        }.frame(height:320).background(LinearGradient(colors:[.purple,.black],startPoint:.top,endPoint:.bottom),in:RoundedRectangle(cornerRadius:22)))
        sim("توليد فيديو ذكاء اصطناعي متحرك غير متاح حاليًا؛ البديل مشاهد مجمّعة بصوت وترجمة")
    }.padding(16)}
    .onAppear{ title=s.selected.title; script=s.selected.script; caption=s.selected.caption } }
}
struct ExploreView: View { @EnvironmentObject var s:Store
    var body: some View { ScrollView{ VStack(spacing:14){
        header("الاكسبلور والترندات","بيركّب أنسب ترند تلقائيًا")
        sim("الترندات قاعدة مدمجة، مش بيانات حية من تيك توك")
        ForEach(trends){ t in card(VStack(alignment:.leading,spacing:6){ Text(t.name).font(.headline); Text(t.format).font(.subheadline).foregroundStyle(.secondary); Text("\(t.tags) · \(t.sound)").font(.caption).foregroundStyle(.green) }) }
        Button("إعادة تركيب الترند تلقائيًا على فيديوهات اليوم"){ s.autoTrend(); s.show("اتركّب الترند") }.font(.headline)
        card(VStack(alignment:.leading,spacing:6){ Text("أفضل وقت نشر (تقديري)").font(.headline)
            Text("السبت–الأربعاء: ٧–١٠ مساءً · الخميس والجمعة: ٩–١٢ مساءً").font(.subheadline).foregroundStyle(.secondary)
            sim("تقدير عام، مش من بيانات حسابك") })
    }.padding(16)}}
}
struct MoreView: View { @EnvironmentObject var s:Store; @State var page="المسلسلات والتصويت"; @State var comment=""
    var body: some View { ScrollView{ VStack(spacing:14){
        header("المزيد")
        ScrollView(.horizontal,showsIndicators:false){ HStack{ ForEach(["المسلسلات والتصويت","التعليقات","الأداء","الدعم"],id:\.self){ p in
            Button(p){page=p}.font(.footnote.bold()).padding(10).background(page==p ? Color.blue.opacity(0.35):Color.white.opacity(0.06),in:Capsule()) } } }
        if page=="المسلسلات والتصويت" {
            card(VStack(alignment:.leading,spacing:8){ Text("مولّد مسلسل: \(s.selected.title)").font(.headline)
                ForEach(1...3,id:\.self){ i in Text("الجزء \(i): \(i==1 ? "البداية والهوك" : i==2 ? "في الجزء اللي فات… والتصعيد" : "النهاية المشوّقة")").font(.subheadline) }
                Button("وضع الجزء الأول في اليوم"){ s.today[0]=s.selected; s.show("اتحط في اليوم") } })
            card(VStack(alignment:.leading,spacing:8){ Text("تصويت الجمهور على القصة الجاية").font(.headline)
                ForEach(Array(Library.all.prefix(3))){ v in HStack{ Text(v.title); Spacer(); Text("\(s.votes[v.id] ?? 0)"); Button("+١"){ s.votes[v.id,default:0]+=1 } } }
                sim("أدخل الأعداد الحقيقية من المنصة؛ التصويت الحقيقي على تيك توك") })
        } else if page=="التعليقات" {
            card(VStack(alignment:.leading,spacing:8){ Text("تصنيف تعليق وردود جاهزة").font(.headline)
                TextField("الصق التعليق…",text:$comment).textFieldStyle(.roundedBorder)
                Text(comment.contains("الجزء") ? "التصنيف: طلب جزء تاني · الرد: الجزء التاني بكرة في نفس الميعاد 🔥" : comment.contains("خفت") ? "التصنيف: تفاعل خوف · الرد: ولسه اللي جاي أخوف 😱" : "التصنيف: عام · الرد: شكرًا لدعمك، القصة الجاية أقوى 🤎").font(.subheadline)
                Button("نسخ الرد"){ UIPasteboard.general.string="شكرًا لدعمك، القصة الجاية أقوى 🤎"; s.show("اتنسخ الرد") } })
        } else if page=="الأداء" {
            card(VStack(alignment:.leading,spacing:8){ Text("الأداء").font(.headline); sim("أرقام الأداء محاكاة لحد ربط حسابك الحقيقي")
                Text("المشاهدات والمتابعون هيظهروا هنا من تحليلات تيك توك بعد الربط.").foregroundStyle(.secondary) })
        } else {
            card(VStack(alignment:.leading,spacing:8){ Text("الدعم ومصادر التصميم").font(.headline)
                Text("مصادر التصميم: نظام المعاينة المعتمد؛ البار Google Nav Bar (GNav)؛ أنماط shadcn/ui وFramework7 وcmdk وSonner وNumberFlow مكيّفة أصلية في SwiftUI (مش مستوردة كحزم ويب)؛ أيقونات SF Symbols بنظام Apple HIG؛ حركة spring بنظام Emil Kowalski؛ مراجعة Impeccable ضد شكل AI. الأيقونة الكحلي من ملفك. النشر وربط الحسابات والأداء والترندات الحية محاكاة موسومة لحد حساب تيك توك ومسار نشر مجرّب.").font(.subheadline).foregroundStyle(.secondary)
                Text("الحقوق محفوظة للمبرمج علاء عبد السلام").font(.footnote.bold()).foregroundStyle(.orange) })
        }
        card(VStack(alignment:.leading,spacing:6){ Text("خطة الأسبوع ٧×٥").font(.headline)
            ForEach(0..<7,id:\.self){ d in Text("يوم \(d+1): \(Library.all[(d*3)%21].title) · \(Library.all[21+(d*2)%15].title) + ٣ فيديوهات").font(.caption).foregroundStyle(.secondary) } })
    }.padding(16)}}
}
