import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: NoorStore
    @State private var showIntro = true

    var body: some View {
        TabView {
            SurahListView()
                .tabItem { Label("المصحف", systemImage: "book.fill") }

            MemorizeView()
                .tabItem { Label("الحفظ", systemImage: "target") }

            ReciteView()
                .tabItem { Label("التسميع", systemImage: "mic.fill") }

            StatsView()
                .tabItem { Label("إحصائياتي", systemImage: "chart.bar.fill") }

            SettingsView()
                .tabItem { Label("الإعدادات", systemImage: "gearshape.fill") }
        }
        .tint(NoorTheme.gold)
        .buttonStyle(PressAnimationStyle())
        .overlay {
            if showIntro {
                IntroView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.7)) { showIntro = false }
            }
        }
    }
}

struct IntroView: View {
    @State private var appeared = false
    @State private var ringTrim: CGFloat = 0

    var body: some View {
        ZStack {
            NoorBackground()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .trim(from: 0, to: ringTrim)
                        .stroke(NoorTheme.goldGradient,
                                style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 150, height: 150)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(NoorTheme.goldGradient)
                        .scaleEffect(appeared ? 1 : 0.4)
                        .opacity(appeared ? 1 : 0)
                }

                VStack(spacing: 8) {
                    Text("نور")
                        .font(.system(size: 56, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Text("NOOR")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .tracking(10)
                        .foregroundStyle(NoorTheme.gold)
                    Text("«وَقُل رَّبِّ زِدْنِي عِلْمًا»")
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.top, 10)
                }
                .offset(y: appeared ? 0 : 26)
                .opacity(appeared ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.65)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 1.5)) {
                ringTrim = 1
            }
        }
    }
}
