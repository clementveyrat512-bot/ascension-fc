import SwiftUI
import Charts

struct ProfilView: View {
    @Environment(GameStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        let s = store.state
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        if let inj = s.injury {
                            injuryAlert(inj)
                        }
                        if s.isSuspended {
                            HStack(spacing: 12) {
                                Image(systemName: "rectangle.portrait.fill").font(.title3).foregroundStyle(Theme.danger)
                                Text("Suspendu : \(s.suspensionReason ?? "cartons") · \(s.suspendedMatches ?? 1) match\((s.suspendedMatches ?? 1) > 1 ? "s" : "") à manquer.")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                                Spacer()
                            }
                            .card()
                            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7)))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("PROGRESSION").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                            Text("\(s.ratingHistory.first?.overall ?? s.overall) → \(s.overall)")
                                .font(.system(size: 40, weight: .heavy)).foregroundStyle(Theme.accent)
                            chart
                        }
                        .card(padding: 18)

                        HStack(spacing: 12) {
                            tile("Matchs", "\(s.totalMatches)")
                            tile("Buts", "\(s.totalGoals)")
                            tile("Passes déc.", "\(s.totalAssists)")
                        }

                        HStack(spacing: 12) {
                            tile("Popularité", "\(s.popularity.total)/100")
                            tile("Coach", "\(store.coachPct)%")
                            tile("Salaire", euros(s.monthlySalary))
                        }
                        HStack(spacing: 12) {
                            tile("Moral", "\(s.moraleValue)%")
                            tile("Réputation", "\(s.reputationValue)")
                            tile("Cartons", "\(s.yellowsSeason ?? 0) 🟨")
                        }
                        if s.adaptationValue < 100 {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Adaptation au club : \(s.adaptationValue)%").font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                                ProgressView(value: Double(s.adaptationValue), total: 100).tint(Theme.turquoise)
                                Text("Tes attributs sont temporairement réduits tant que tu ne t'es pas adapté.").font(.caption).foregroundStyle(Theme.secondary)
                            }
                            .card()
                        }
                        Text("Popularité, Coach et Salaire se consultent dans l'onglet Carrière (grille en haut de l'écran).").font(.caption).foregroundStyle(Theme.secondary)

                        SectionTitle("Étapes de carrière")
                        VStack(alignment: .leading, spacing: 0) {
                            if s.milestones.isEmpty {
                                Text("Marque, progresse et fais parler de toi pour débloquer des étapes.")
                                    .font(.subheadline).foregroundStyle(Theme.secondary)
                            }
                            ForEach(Array(s.milestones.enumerated()), id: \.element.id) { idx, m in
                                HStack(alignment: .top, spacing: 14) {
                                    VStack(spacing: 0) {
                                        Circle().fill(Theme.accent).frame(width: 12, height: 12)
                                        if idx < s.milestones.count - 1 {
                                            Rectangle().fill(Theme.accent.opacity(0.25)).frame(width: 2, height: 40)
                                        }
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(m.title).font(.headline).foregroundStyle(Theme.text)
                                        Text("\(m.detail) · \(m.age) ans").font(.caption).foregroundStyle(Theme.secondary)
                                    }
                                    Spacer()
                                }
                            }
                        }
                        .card()

                        if let log = s.transferLog, !log.isEmpty {
                            SectionTitle("Historique des transferts")
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(log.reversed().prefix(6)) { t in
                                    HStack {
                                        Image(systemName: t.kind == "loan" ? "arrow.triangle.2.circlepath" : "arrow.right.circle.fill").foregroundStyle(Theme.turquoise)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(t.from) → \(t.to)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                                            Text("Saison \(t.season) · \(t.kind == "loan" ? "Prêt" : (t.kind == "promotion" ? "Contrat pro" : "Transfert"))").font(.caption).foregroundStyle(Theme.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .card()
                        }

                        SectionTitle("Derniers matchs")
                        VStack(spacing: 0) {
                            ForEach(Array(s.results.prefix(8).enumerated()), id: \.element.id) { idx, r in
                                HStack {
                                    Image(systemName: r.interactive ? "sportscourt" : "bolt.horizontal")
                                        .foregroundStyle(Theme.secondary).frame(width: 24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(r.goalsFor)–\(r.goalsAgainst) vs \(r.opponent)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                                        Text("Saison \(r.season) · J\(r.matchday + 1)").font(.caption).foregroundStyle(Theme.secondary)
                                    }
                                    Spacer()
                                    if let a = r.absence {
                                        Text(a).font(.caption.weight(.bold)).foregroundStyle(Theme.danger)
                                    } else {
                                        if r.redCard == true { Text("🟥") } else if (r.yellowCards ?? 0) > 0 { Text("🟨") }
                                        Text(String(format: "%.1f", r.rating)).font(.headline).foregroundStyle(r.rating >= 7 ? Theme.accent : Theme.text)
                                    }
                                }
                                .padding(.vertical, 10)
                                if idx < min(s.results.count, 8) - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                            }
                            if s.results.isEmpty {
                                Text("Aucun match joué pour l'instant.").font(.subheadline).foregroundStyle(Theme.secondary)
                            }
                        }
                        .card()

                        VStack(spacing: 10) {
                            Link(destination: URL(string: "https://carriere-de-foot.rork.app/confidentialite")!) {
                                Label("Politique de confidentialité", systemImage: "hand.raised.fill")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                            }
                            Link(destination: URL(string: "https://carriere-de-foot.rork.app/")!) {
                                Label("Support", systemImage: "lifepreserver.fill")
                                    .font(.subheadline).foregroundStyle(Theme.secondary)
                            }
                        }
                        .padding(.top, 10)

                        Button("Recommencer une carrière", role: .destructive) { confirmReset = true }
                            .font(.subheadline).foregroundStyle(Theme.danger)
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Profil")
            .toolbarBackground(.hidden, for: .navigationBar)
            .confirmationDialog("Effacer cette carrière ?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Tout effacer", role: .destructive) { store.resetCareer() }
                Button("Annuler", role: .cancel) {}
            }
        }
    }

    private func injuryAlert(_ inj: Injury) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "cross.case.fill")
                .font(.title2).foregroundStyle(Theme.danger)
            VStack(alignment: .leading, spacing: 4) {
                Text("Blessé : \(inj.name)")
                    .font(.headline).foregroundStyle(Theme.text)
                Text("\(inj.severity) · survenue \(inj.cause)")
                    .font(.subheadline).foregroundStyle(Theme.secondary)
                Text("Encore \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "") d'indisponibilité — séances d'entraînement bloquées, énergie limitée à \(inj.energyCap)%. Tu ne joues pas tant que tu es blessé.")
                    .font(.caption).foregroundStyle(Theme.secondary)
            }
            Spacer()
        }
        .card(padding: 16)
        .overlay(alignment: .bottom) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule().fill(Theme.turquoise).frame(width: g.size.width * inj.recovery)
                }
            }
            .frame(height: 4).padding(.horizontal, 16).padding(.bottom, 6)
        }
        .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7), lineWidth: 1.5))
    }

    private var chart: some View {
        let pts = store.state.ratingHistory
        let lo = (pts.map(\.overall).min() ?? 50) - 3
        let hi = (pts.map(\.overall).max() ?? 70) + 3
        return Chart(pts) { p in
            LineMark(x: .value("Match", p.index), y: .value("Note", p.overall))
                .foregroundStyle(Theme.accent)
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
            AreaMark(x: .value("Match", p.index), y: .value("Note", p.overall))
                .foregroundStyle(LinearGradient(colors: [Theme.accent.opacity(0.25), .clear], startPoint: .top, endPoint: .bottom))
                .interpolationMethod(.monotone)
        }
        .chartYScale(domain: lo...hi)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing) { _ in
                AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                AxisValueLabel().foregroundStyle(Theme.secondary)
            }
        }
        .frame(height: 170)
    }

    private func tile(_ t: String, _ v: String) -> some View {
        VStack(spacing: 4) {
            Text(v).font(.system(size: 28, weight: .heavy)).foregroundStyle(Theme.accent)
            Text(t).font(.caption).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 14)
    }
}
