import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.fajrInterfaceStyle) private var interfaceStyle
    @State private var duaPage = 0
    private var liquid: Bool { interfaceStyle == "liquidGlass" }

    var body: some View {
        let theme = Theme(scheme: scheme)
        ScreenScroll {
            hero.cardMotion(0)
            if liquid {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHead(title: store.tr("الصلوات"),
                                badge: store.tr("صلّيت \(store.achievement.prayed) من ٥"))
                    prayerTracking(theme)
                }.cardMotion(1)
            }
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("نور يومك"), actionTitle: store.tr("وِردي")) { store.tab = 3 }
                if liquid { noorCarousel(theme) } else { bento(theme) }
            }.cardMotion(liquid ? 2 : 1)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("إنجاز اليوم"), badge: store.tr("يُحسب مما تنجزه فعلًا"))
                AchievementCard()
            }.cardMotion(liquid ? 3 : 2)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("أدعية"), badge: store.tr("اسحب للتنقل"))
                duasCarousel
            }.cardMotion(liquid ? 4 : 3)
            VStack(alignment: .leading, spacing: 12) {
                SectionHead(title: store.tr("وصول سريع"))
                quickAccess(theme)
            }.cardMotion(liquid ? 5 : 4)
            studioCard.cardMotion(liquid ? 6 : 5)
        }
    }

    private var hero: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let next = store.nextPrayer(at: context.date)
            let remaining = max(0, Int(next.1.timeIntervalSince(context.date)))
            let times = store.times(on: context.date)
            let ordered = times.ordered.filter { $0.prayer.isPrayer }
            let previous = ordered.last { $0.time <= context.date }?.time
                ?? next.1.addingTimeInterval(-6 * 3600)
            let span = max(next.1.timeIntervalSince(previous), 1)
            let progress = min(max(context.date.timeIntervalSince(previous) / span, 0), 1)
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [DS.green950, DS.green800, hexColor(0x7A4A14)],
                               startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(RadialGradient(colors: [DS.amberLight, DS.amber.opacity(0)],
                                         center: .center, startRadius: 4, endRadius: 90))
                    .frame(width: 180, height: 180)
                    .offset(y: 120)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("\(gregorianString(context.date, timeZone: store.city.timeZone)) · \(hijriString(context.date, timeZone: store.city.timeZone))")
                            .font(store.font(13, .semibold)).foregroundColor(.white.opacity(0.85))
                            .lineLimit(1).minimumScaleFactor(0.8)
                        Spacer()
                        Text(store.tr(store.cityName))
                            .font(store.font(12, .bold)).foregroundColor(DS.amberPale)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.16)))
                    }
                    Text(store.tr("صلاة \(store.t(next.0.rawValue)) بعد"))
                        .font(store.font(15, .bold)).foregroundColor(DS.amberLight)
                    Text(String(format: "%d:%02d:%02d", remaining / 3600,
                                (remaining % 3600) / 60, remaining % 60))
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .monospacedDigit()
                        .contentTransition(store.mNumbers && store.motionActive
                                           ? .numericText() : .identity)
                    Text(store.tr("الأذان \(store.timeString(next.1)) · \(store.cityName)"))
                        .font(store.font(14)).foregroundColor(.white.opacity(0.88))
                    DSProgress(value: progress, color: DS.amberLight,
                               track: Color.white.opacity(0.22))
                    HStack {
                        Text(previousLabel(times: times, now: context.date))
                            .font(store.font(12)).foregroundColor(.white.opacity(0.75))
                        Spacer()
                        Text(store.t(next.0.rawValue))
                            .font(store.font(12, .bold)).foregroundColor(DS.amberLight)
                    }
                    HStack(spacing: 10) {
                        FajrButton(title: store.tr("كل المواقيت"), kind: .amber) { store.tab = 1 }
                        FajrButton(title: store.tr("أذكار الصباح"), kind: .glass) {
                            store.adhkarCategory = 0
                            store.tab = 3
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(22)
            }
            .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
            .shadow(color: DS.green950.opacity(0.35), radius: 18, y: 10)
        }
    }
    private func previousLabel(times: DayPrayerTimes, now: Date) -> String {
        let previous = times.ordered.filter { $0.prayer.isPrayer && $0.time <= now }.last
        return previous.map { store.t($0.prayer.rawValue) } ?? store.tr("العشاء")
    }


    /// Packages-preview transfer: prayer tracking on home, five glass
    /// toggles wired to the same real tracking as the times screen.
    private func prayerTracking(_ theme: Theme) -> some View {
        HStack(spacing: 8) {
            ForEach(Prayer.allCases.filter { $0.isPrayer }, id: \.self) { prayer in
                let done = store.prayed(prayer)
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                        store.togglePrayed(prayer)
                    }
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(done ? DS.green600 : theme.ink3)
                        Text(store.t(prayer.rawValue))
                            .font(store.font(12.5, .bold))
                            .foregroundColor(done ? DS.green800 : theme.ink2)
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .dsCard(theme, radius: 20)
                .accessibilityLabel(store.t(prayer.rawValue))
                .accessibilityAddTraits(done ? .isSelected : [])
            }
        }
    }

    /// Packages-preview transfer: «نور يومك» is an Embla-style swipe
    /// carousel in the Liquid Glass interface, not the classic bento.
    private func noorCarousel(_ theme: Theme) -> some View {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let ayah = FajrData.ayahs[day % FajrData.ayahs.count]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                Button {
                    store.selectedAyahText = ayah.0
                    store.selectedAyahSource = ayah.1
                    store.studioKind = 4
                    store.showStudio = true
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(store.tr("آية اليوم"), systemImage: "sparkles")
                            .font(store.font(14, .bold)).foregroundColor(DS.amberLight)
                        Text(ayah.0)
                            .font(store.ayahFont(24)).lineSpacing(8)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                        Text(ayah.1).font(store.font(13))
                            .foregroundColor(.white.opacity(0.8))
                        Spacer(minLength: 0)
                        Label(store.tr("اضغط لصنع فيديو منها"), systemImage: "video.fill")
                            .font(store.font(12, .semibold)).foregroundColor(DS.amberPale)
                    }
                    .padding(18)
                    .frame(width: 292, height: 218, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [DS.green900, DS.green700],
                                             startPoint: .top, endPoint: .bottom)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())

                Button { store.tab = 2 } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(store.tr("وِرد اليوم"), systemImage: "book.fill")
                            .font(store.font(14, .bold)).foregroundColor(DS.green700)
                        Text(store.tr("\(Int(store.wardToday() * 100))٪"))
                            .font(store.font(40, .bold)).foregroundColor(theme.ink)
                            .contentTransition(store.mNumbers && store.motionActive
                                               ? .numericText() : .identity)
                        Text(store.tr("سورة \(bookmarkSurahName) · الآية \(store.bookmarkAyah)"))
                            .font(store.font(13)).foregroundColor(theme.ink2)
                            .lineLimit(2).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        DSProgress(value: store.wardToday(), color: DS.green600,
                                   track: Color.white.opacity(0.55))
                    }
                    .padding(18)
                    .frame(width: 232, height: 218, alignment: .topLeading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle()).dsCard(theme, radius: 28)

                VStack(alignment: .leading, spacing: 10) {
                    Label(store.tr("سلسلة الأيام"), systemImage: "flame.fill")
                        .font(store.font(14, .bold)).foregroundColor(DS.orange)
                    Text("\(store.streakCount) \(store.streakCount == 1 ? "يوم" : "أيام")")
                        .font(store.font(40, .bold)).foregroundColor(theme.ink)
                    Text(store.streakCount > 0 ? store.tr("أذكار دون انقطاع") : store.tr("أكمل وِرد أذكار لتبدأ سلسلتك"))
                        .font(store.font(13)).foregroundColor(theme.ink2)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(18)
                .frame(width: 232, height: 218, alignment: .topLeading)
                .dsCard(theme, radius: 28)
            }
            .padding(.vertical, 2)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .padding(.horizontal, -20)
        .contentMargins(.horizontal, 20, for: .scrollContent)
    }

    private func bento(_ theme: Theme) -> some View {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let ayah = FajrData.ayahs[day % FajrData.ayahs.count]
        return HStack(alignment: .top, spacing: 12) {
            Button {
                store.selectedAyahText = ayah.0
                store.selectedAyahSource = ayah.1
                store.studioKind = 4
                store.showStudio = true
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    Label(store.tr("آية اليوم"), systemImage: "sparkles")
                        .font(store.font(14, .bold)).foregroundColor(DS.amberLight)
                    Text(ayah.0)
                        .font(store.ayahFont(24)).lineSpacing(8)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                    Text(ayah.1).font(store.font(13)).foregroundColor(.white.opacity(0.8))
                    Spacer(minLength: 0)
                    Label(store.tr("اضغط لصنع فيديو منها"), systemImage: "video.fill")
                        .font(store.font(12, .semibold)).foregroundColor(DS.amberPale)
                }
                .padding(18)
                .frame(maxWidth: .infinity, minHeight: 248, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [DS.green900, DS.green700],
                                         startPoint: .top, endPoint: .bottom)))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .frame(maxWidth: .infinity)
            VStack(spacing: 12) {
                Button { store.tab = 2 } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(store.tr("وِرد اليوم"), systemImage: "book.fill")
                            .font(store.font(14, .bold)).foregroundColor(DS.green700)
                        Text(store.tr("\(Int(store.wardToday() * 100))٪"))
                            .font(store.font(28, .bold)).foregroundColor(theme.ink)
                            .contentTransition(store.mNumbers && store.motionActive
                                               ? .numericText() : .identity)
                        Text(store.tr("سورة \(bookmarkSurahName) · الآية \(store.bookmarkAyah)"))
                            .font(store.font(12)).foregroundColor(theme.ink2)
                            .lineLimit(2).multilineTextAlignment(.leading)
                        DSProgress(value: store.wardToday(), color: DS.green600,
                                   track: theme.surface2)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle()).dsCard(theme, radius: 28)
                VStack(alignment: .leading, spacing: 8) {
                    Label(store.tr("سلسلة الأيام"), systemImage: "flame.fill")
                        .font(store.font(14, .bold)).foregroundColor(DS.orange)
                    Text("\(store.streakCount) \(store.streakCount == 1 ? "يوم" : "أيام")")
                        .font(store.font(28, .bold)).foregroundColor(theme.ink)
                    Text(store.streakCount > 0 ? store.tr("أذكار دون انقطاع") : store.tr("أكمل وِرد أذكار لتبدأ سلسلتك"))
                        .font(store.font(12)).foregroundColor(theme.ink2)
                        .multilineTextAlignment(.leading)
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                .dsCard(theme, radius: 28)
            }
            .frame(width: 150)
        }
    }
    private var bookmarkSurahName: String {
        QuranNames.names[safe: store.bookmarkSurah - 1] ?? store.tr("الكهف")
    }

    private var duasCarousel: some View {
        let duas = Array(FajrData.duas.prefix(3))
        return VStack(spacing: 10) {
            TabView(selection: $duaPage) {
                ForEach(Array(duas.enumerated()), id: \.offset) { index, dua in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.tr(dua.0)).font(store.font(15, .bold)).foregroundColor(DS.amberLight)
                        Text(dua.1).font(store.ayahFont(23)).lineSpacing(8)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        FajrButton(title: store.tr("اصنع فيديو"), icon: "video.fill", kind: .glass) {
                            store.selectedAyahText = dua.1
                            store.selectedAyahSource = dua.0
                            store.studioKind = 1
                            store.showStudio = true
                        }
                        .frame(width: 170)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 210, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(
                            colors: index == 1
                                ? [hexColor(0x5C3A10), hexColor(0x8A5A10)]
                                : [DS.green900, DS.green700],
                            startPoint: .top, endPoint: .bottom)))
                    .padding(.horizontal, 2)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 214)
            HStack(spacing: 6) {
                ForEach(0..<duas.count, id: \.self) { i in
                    Capsule()
                        .fill(i == duaPage ? DS.amber : Color.secondary.opacity(0.3))
                        .frame(width: i == duaPage ? 22 : 7, height: 7)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: duaPage)
                }
            }
        }
    }

    private func quickAccess(_ theme: Theme) -> some View {
        let items: [(String, String, Color, () -> Void)] = [
            (store.tr("القبلة"), "location.north.fill", DS.orange, { store.tab = 1 }),
            (store.tr("السبحة"), "circle.dotted.circle", DS.green700, { store.tab = 3 }),
            (store.tr("تركيز الوِرد"), "eye.fill", hexColor(0x1D5A6E),
             { withAnimation { store.focusWard = true } }),
            (store.tr("المساعد"), "sparkles", hexColor(0x5B5EA6), { store.showAssistant = true })
        ]
        return HStack(spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button(action: item.3) {
                    VStack(spacing: 9) {
                        Image(systemName: item.1)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 52, height: 52)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(item.2))
                        Text(item.0).font(store.font(13, .semibold))
                            .foregroundColor(theme.ink).lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle()).dsCard(theme, radius: 20)
            }
        }
    }

    private var studioCard: some View {
        Button { store.showStudio = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(colors: [DS.green800, DS.amber],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 64, height: 112)
                    Image(systemName: "play.fill")
                        .font(.system(size: 22)).foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(store.tr("استوديو فجر")).font(store.font(19, .bold)).foregroundColor(.white)
                        Text(store.tr("جديد")).font(store.font(11, .bold))
                            .foregroundColor(hexColor(0x4A2E05))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(DS.amberLight))
                    }
                    Text(store.tr("فيديو عمودي من آية أو دعاء"))
                        .font(store.font(16, .semibold)).foregroundColor(.white)
                    Text(store.tr("قوالب ٩:١٦ وحركة نص وتصدير فعلي من جهازك"))
                        .font(store.font(13)).foregroundColor(.white.opacity(0.82))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.left").foregroundColor(.white.opacity(0.8))
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [DS.green950, DS.green800],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
