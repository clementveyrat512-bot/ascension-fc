import SwiftUI

struct ContentView: View {
    @Environment(GameStore.self) private var store
    @State private var tab: Int = {
        switch RorkScreenshotMode.target {
        case "championship": return 1
        case "match", "week": return 2
        case "training": return 3
        case "profile": return 4
        default: return 0
        }
    }()

    var body: some View {
        Group {
            if store.hasPlayer {
                TabView(selection: $tab) {
                    CareerView(goToMatch: { tab = 2 })
                        .screenshotScreen("career", scenario: "app-store")
                        .tabItem { Label("Carrière", systemImage: "house.fill") }
                        .tag(0)
                    ChampionshipView()
                        .screenshotScreen("championship", scenario: "app-store")
                        .tabItem { Label("Championnat", systemImage: "trophy.fill") }
                        .tag(1)
                    MatchView()
                        .tabItem { Label("Match", systemImage: "soccerball") }
                        .tag(2)
                    TrainingView()
                        .screenshotScreen("training", scenario: "app-store")
                        .tabItem { Label("Entraînement", systemImage: "dumbbell.fill") }
                        .tag(3)
                    ProfilView()
                        .screenshotScreen("profile", scenario: "app-store")
                        .tabItem { Label("Profil", systemImage: "person.fill") }
                        .tag(4)
                }
                .tint(Theme.accent)
                .onAppear { store.prepareWeek() }
                .onChange(of: store.state.matchday) { store.prepareWeek() }
                .onChange(of: store.state.season) { store.prepareWeek() }
            } else {
                OnboardingView()
            }
        }
        .overlay(alignment: .top) {
            if let n = store.notice {
                NoticeBanner(notice: n)
                    .padding(.horizontal, 16).padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(n.id)
                    .onTapGesture { store.notice = nil }
                    .task(id: n.id) {
                        try? await Task.sleep(for: .seconds(4.5))
                        if store.notice?.id == n.id { store.notice = nil }
                    }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: store.notice?.id)
        .sheet(isPresented: Binding(get: { store.hasWindowOffers && store.hasPlayer }, set: { _ in })) {
            TransferWindowView()
        }
        .preferredColorScheme(.dark)
        .background(Theme.canvas)
        .onChange(of: store.hasPlayer) { store.prepareWeek() }
    }
}

struct OnboardingView: View {
    @Environment(GameStore.self) private var store
    @State private var name = ""
    @State private var choosingCountry = false
    @State private var country: Country = .france

    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            GeometryReader { geo in
                Image("hero")
                    .resizable().scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.55)
                    .overlay(LinearGradient(colors: [.clear, Theme.canvas], startPoint: .center, endPoint: .bottom))
            }
            .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Spacer()
                Text("ASCENSION FC").font(.caption.weight(.heavy)).tracking(3).foregroundStyle(Theme.accent)
                Text("De l'académie\nà la légende.")
                    .font(.system(size: 42, weight: .heavy)).foregroundStyle(Theme.text)
                    .lineLimit(2).minimumScaleFactor(0.65).allowsTightening(true)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Entraîne-toi, joue tes matchs, fais les bons choix et attire les plus grands clubs.")
                    .font(.body).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                TextField("", text: $name, prompt: Text("Ton nom de joueur").foregroundStyle(Theme.secondary))
                    .padding(16)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(Theme.text)
                    .padding(.top, 8)
                Button("Continuer") { choosingCountry = true }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .clipped()
        .fullScreenCover(isPresented: $choosingCountry) { countryPicker }
        .screenshotScreen("onboarding", scenario: "app-store")
    }

    private var countryPicker: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Button { choosingCountry = false } label: {
                            Image(systemName: "chevron.left").font(.headline).foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                    }
                    Text("TON PAYS").font(.caption.weight(.heavy)).tracking(3).foregroundStyle(Theme.accent)
                    Text("Où commence\nta carrière ?").font(.system(size: 34, weight: .heavy)).foregroundStyle(Theme.text)
                    Text("Tu débutes dans l'académie d'un club de ce pays et tu montes jusqu'à ses divisions pros.")
                        .font(.subheadline).foregroundStyle(Theme.secondary)
                    ForEach(Country.allCases) { c in
                        Button { country = c } label: {
                            HStack(spacing: 14) {
                                Text(c.flag).font(.system(size: 34))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).font(.headline).foregroundStyle(Theme.text)
                                    Text(c.tagline).font(.caption).foregroundStyle(Theme.secondary).multilineTextAlignment(.leading)
                                    Text(c.academyName).font(.caption.weight(.bold)).foregroundStyle(Theme.turquoise)
                                }
                                Spacer()
                                Image(systemName: country == c ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(country == c ? Theme.accent : Theme.secondary)
                            }
                            .card()
                            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(country == c ? Theme.accent : .clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                    Button("Commencer ma carrière") {
                        store.startCareer(name: name, country: country)
                        choosingCountry = false
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
                }
                .padding(24)
            }
        }
    }
}

struct NoticeBanner: View {
    let notice: GameNotice
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: notice.symbol).font(.title3).foregroundStyle(notice.good ? Theme.turquoise : Theme.danger)
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title).font(.subheadline.weight(.heavy)).foregroundStyle(Theme.text)
                Text(notice.text).font(.caption).foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder((notice.good ? Theme.turquoise : Theme.danger).opacity(0.7)))
        .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
    }
}
