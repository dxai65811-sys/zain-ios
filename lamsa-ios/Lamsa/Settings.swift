import SwiftUI
import WidgetKit

enum SettingsTab: String, CaseIterable, Identifiable {
    case appearance, fonts, language, prayer, addSteps, favorites, about
    var id: String { rawValue }
    var title: String {
        switch self {
        case .appearance: return "المظهر"
        case .fonts: return "الخطوط"
        case .language: return "اللغة"
        case .prayer: return "المواقيت"
        case .addSteps: return "الإضافة"
        case .favorites: return "المفضلة"
        case .about: return "حول"
        }
    }
    var icon: String {
        switch self {
        case .appearance: return "paintpalette.fill"
        case .fonts: return "textformat"
        case .language: return "globe"
        case .prayer: return "moon.stars.fill"
        case .addSteps: return "plus.square.fill"
        case .favorites: return "heart.fill"
        case .about: return "info.circle.fill"
        }
    }
}

/// إعدادات: شريط جانبي + لوحة تفاصيل (اختيار Dx).
struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var tab: SettingsTab = .appearance

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // لوحة التفاصيل
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(state.tr(detailTitle)).font(.title3.bold()).foregroundColor(.white)
                    detail
                }
                .padding(16)
                .padding(.bottom, 132)
            }
            .frame(maxWidth: .infinity)

            // الشريط الجانبي
            VStack(spacing: 4) {
                ForEach(SettingsTab.allCases) { t in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tab = t }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: t.icon).font(.system(size: 17, weight: .semibold))
                            Text(state.tr(t.title)).font(.caption2.weight(.semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .foregroundColor(tab == t ? .white : .gray)
                        .frame(width: 64, height: 58)
                        .background(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(tab == t ? Color.white.opacity(0.12) : .clear)
                                .overlay(alignment: .leading) {
                                    if tab == t {
                                        Capsule().fill(Color(hex: "F5484D"))
                                            .frame(width: 3, height: 30).padding(.leading, 2)
                                    }
                                }
                        )
                    }.buttonStyle(PressStyle())
                }
                Spacer()
                Text("LAMSA\n2.0").font(.caption2.bold()).foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            .padding(.vertical, 12).padding(.horizontal, 6)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 1)))
            .padding(.trailing, 12)
            .padding(.bottom, 96)
        }
    }

    private var detailTitle: String {
        switch tab {
        case .appearance: return "المظهر والثيم"
        case .fonts: return "الخطوط العربية"
        case .language: return "اللغة"
        case .prayer: return "الموقع ومواقيت الصلاة"
        case .addSteps: return "خطوات إضافة الويدجت"
        case .favorites: return "المفضلة والصور والعدّادات"
        case .about: return "حول التطبيق"
        }
    }

    @ViewBuilder private var detail: some View {
        switch tab {
        case .appearance: appearanceDetail
        case .fonts: fontsDetail
        case .language: languageDetail
        case .prayer: prayerDetail
        case .addSteps: AddStepsView()
        case .favorites: favoritesDetail
        case .about: aboutDetail
        }
    }

    private var appearanceDetail: some View {
        VStack(alignment: .leading, spacing: 14) {
            // معاينة حية
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: state.themeBG1), Color(hex: state.themeBG2)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                VStack(spacing: 4) {
                    Text(Date(), style: .time)
                        .font(.system(size: 36, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text(LamsaContent.hijriString(Date())).font(.caption).foregroundColor(Color(hex: "D8B25C"))
                    let next = LamsaContent.nextPrayer(at: Date())
                    Text("\(next.name) \(LamsaContent.timeString(next.date))")
                        .font(.caption.bold()).foregroundColor(.white)
                        .padding(.horizontal, 11).padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: "14532D")))
                }
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(.white.opacity(0.16), lineWidth: 1)
            }.frame(height: 150)

            Text(state.tr("الثيمات")).font(.subheadline.bold()).foregroundColor(.white)
            Text("الثيم يغيّر خلفية التطبيق وألوان الويدجت معًا.")
                .font(.caption).foregroundColor(.gray)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(ThemePacks.all) { pack in
                    Button { state.applyTheme(name: pack.name, accent: pack.accent, colors: pack.colors) } label: {
                        HStack(spacing: 8) {
                            Circle().fill(Color(hex: pack.accent)).frame(width: 20, height: 20)
                            Text(pack.name).font(.caption.bold()).foregroundColor(.white)
                                .lineLimit(2).minimumScaleFactor(0.75)
                            Spacer()
                            if state.themeName == pack.name {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(Color(hex: "F5484D"))
                            }
                        }
                        .padding(11)
                        .background(RoundedRectangle(cornerRadius: 15).fill(Color.white.opacity(0.07)))
                    }.buttonStyle(PressStyle())
                }
            }
            Toggle(isOn: $state.glassOn) {
                Text(state.tr("الزجاج الشفاف")).foregroundColor(.white)
            }.tint(state.accent).padding(13).glassCard(radius: 15)
            Toggle(isOn: $state.reduceMotion) {
                Text(state.tr("تقليل الحركة")).foregroundColor(.white)
            }.tint(state.accent).padding(13).glassCard(radius: 15)
        }
    }

    private var fontsDetail: some View {
        VStack(spacing: 11) {
            fontRow("نسخي", "naskh", .serif)
            fontRow("عصري", "rounded", .rounded)
            fontRow("كلاسيك", "default", .default)
            Text("الخط المختار يظهر في معاينات الاقتباسات وويدجت آية اليوم والويدجت المخصص.")
                .font(.caption).foregroundColor(.gray)
        }
    }
    private func fontRow(_ title: String, _ value: String, _ design: Font.Design) -> some View {
        Button { state.fontStyle = value } label: {
            HStack {
                Text("أبجد هوز").font(.system(size: 24, weight: .semibold, design: design))
                    .foregroundColor(Color(hex: "D8B25C"))
                Spacer()
                Text(title).font(.subheadline.bold()).foregroundColor(.white)
                if state.fontStyle == value {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(state.accent)
                }
            }.padding(15).glassCard(radius: 16)
        }.buttonStyle(PressStyle())
    }

    private var languageDetail: some View {
        VStack(spacing: 11) {
            langRow("العربية", "ar"); langRow("English", "en")
            langRow("Türkçe", "tr"); langRow("Français", "fr")
            Text("أقسام الواجهة الرئيسية تترجم، ونصوص الويدجت والآيات والأذكار تبقى عربية كما هي.")
                .font(.caption).foregroundColor(.gray)
        }
    }
    private func langRow(_ title: String, _ value: String) -> some View {
        Button { state.language = value } label: {
            HStack {
                Image(systemName: "globe").foregroundColor(state.accent)
                Text(title).font(.body.weight(.semibold)).foregroundColor(.white)
                Spacer()
                if state.language == value {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(state.accent)
                }
            }.padding(15).glassCard(radius: 16)
        }.buttonStyle(PressStyle())
    }

    private var prayerDetail: some View {
        PrayerSettingsDetail()
    }

    private var favoritesDetail: some View {
        VStack(spacing: 12) {
            row(icon: "heart.fill", tint: Color(hex: "F5484D"),
                title: "المفضلة", value: "\(state.favorites.count) عنصر") {
                state.section = .favorites
            }
            row(icon: "photo.fill", tint: Color(hex: "F56B9A"),
                title: "صورة الويدجت والعدّاد", value: "تعديل") {
                state.section = .photo
            }
            row(icon: "wand.and.stars", tint: Color(hex: "F5B544"),
                title: "ويدجتي المخصص", value: "تعديل") {
                state.section = .maker
            }
            Button(role: .destructive) { state.favoritesRaw = "" } label: {
                Text("مسح المفضلة").font(.subheadline.bold()).foregroundColor(Color(hex: "F5484D"))
                    .frame(maxWidth: .infinity).padding(.vertical, 14).glassCard(radius: 15)
            }.buttonStyle(PressStyle())
        }
    }
    private func row(icon: String, tint: Color, title: String, value: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: icon).foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10).fill(tint))
                Text(title).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                Spacer()
                Text(value).font(.caption).foregroundColor(.gray)
                Image(systemName: "chevron.left").font(.caption).foregroundColor(.gray)
            }.padding(13).glassCard(radius: 16)
        }.buttonStyle(PressStyle())
    }

    private var aboutDetail: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: "262B34"), .black],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(.white.opacity(0.25), lineWidth: 1))
                Text("ل").font(.system(size: 52, weight: .bold)).foregroundColor(.white)
                Circle().fill(Color(hex: "F5484D")).frame(width: 9, height: 9).offset(x: -30, y: -30)
            }.frame(width: 104, height: 104)
            Text("لمسة | Lamsa").font(.title3.bold()).foregroundColor(.white)
            Text("ويدجت وخلفيات وثيمات بليكود جلاس\nالإصدار 2.0")
                .font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center)
            Text("الحقوق محفوظة للمبرمج علاء عبد السلام")
                .font(.subheadline.bold()).foregroundColor(Color(hex: "D8B25C"))
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(20).glassCard()
    }
}

struct PrayerSettingsDetail: View {
    @EnvironmentObject var state: AppState
    @State private var cityName = SharedStore.savedLocation.cityName
    @State private var method = SharedStore.savedMethod
    @State private var madhab = SharedStore.savedMadhab

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            let next = LamsaContent.nextPrayer(at: Date())
            HStack(spacing: 10) {
                Image(systemName: "moon.stars.fill").foregroundColor(Color(hex: "D8B25C"))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(next.name) • \(LamsaContent.timeString(next.date))")
                        .font(.headline).foregroundColor(.white)
                    Text(next.city).font(.caption).foregroundColor(.gray)
                }
                Spacer()
            }.padding(14).glassCard(radius: 16)

            Text("المدينة").font(.subheadline.bold()).foregroundColor(.white)
            Menu {
                ForEach(CityPreset.all) { city in
                    Button(city.name) {
                        cityName = city.name
                        SharedStore.saveLocation(latitude: city.latitude,
                                                 longitude: city.longitude, cityName: city.name)
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "location.fill").foregroundColor(state.accent)
                    Text(cityName).foregroundColor(.white)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundColor(.gray)
                }.padding(14).glassCard(radius: 15)
            }
            Text("طريقة الحساب").font(.subheadline.bold()).foregroundColor(.white)
            Menu {
                ForEach(CalculationMethod.allCases) { m in
                    Button(m.name) {
                        method = m
                        SharedStore.defaults.set(m.rawValue, forKey: SharedStore.Key.method)
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
            } label: {
                HStack {
                    Text(method.name).foregroundColor(.white).lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundColor(.gray)
                }.padding(14).glassCard(radius: 15)
            }
            Text("مذهب العصر").font(.subheadline.bold()).foregroundColor(.white)
            HStack(spacing: 9) {
                ForEach(AsrMadhab.allCases) { m in
                    Button {
                        madhab = m
                        SharedStore.defaults.set(m.rawValue, forKey: SharedStore.Key.madhab)
                        WidgetCenter.shared.reloadAllTimelines()
                    } label: {
                        Text(m.name).font(.caption.bold())
                            .foregroundColor(madhab == m ? .black : .white)
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(Capsule().fill(madhab == m ? Color.white : Color.white.opacity(0.09)))
                    }.buttonStyle(PressStyle())
                }
            }
        }
    }
}
