import SwiftUI

enum CareerSection: String, CaseIterable, Identifiable {
    case profil = "Profil"
    case popularite = "Popularité"
    case coach = "Coach"
    case salaire = "Salaire"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .profil: "person.fill"
        case .popularite: "star.fill"
        case .coach: "person.badge.shield.checkmark.fill"
        case .salaire: "eurosign.circle.fill"
        }
    }
}

struct CareerView: View {
    @Environment(GameStore.self) private var store
    @State private var section: CareerSection = .profil
    @State private var showSeasonEnd = false
    var goToMatch: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Rubriques fixées en haut, hors du ScrollView : sur iPad, les boutons
                    // placés dans le contenu défilant ne recevaient pas les tapts.
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            sectionButton(.profil)
                            sectionButton(.popularite)
                        }
                        HStack(spacing: 10) {
                            sectionButton(.coach)
                            sectionButton(.salaire)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                    ScrollView {
                        VStack(spacing: 18) {
                            if store.state.seasonFinished {
                                seasonBanner
                            }

                            switch section {
                            case .profil: ProfileSection(goToMatch: goToMatch, openSection: { sec in section = sec })
                            case .popularite: PopularitySection()
                            case .coach: CoachSection()
                            case .salaire: SalarySection(openSeasonEnd: { showSeasonEnd = true })
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                    }
                }
            }
            .navigationTitle("Carrière")
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .fullScreenCover(isPresented: $showSeasonEnd) {
            SeasonEndView()
        }
        .onChange(of: store.state.seasonFinished) { _, finished in
            if finished { showSeasonEnd = true }
        }
    }

    private func sectionButton(_ sec: CareerSection) -> some View {
        Button {
            withAnimation(.snappy) { section = sec }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: sec.icon).font(.subheadline.weight(.bold))
                Text(sec.rawValue).font(.headline)
            }
            .foregroundStyle(section == sec ? Color(hex: 0x0B1410) : Theme.text)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(section == sec ? Theme.accent : Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(sec.rawValue), rubrique")
        .accessibilityAddTraits(section == sec ? [.isSelected, .isButton] : .isButton)
    }

    private var seasonBanner: some View {
        Button {
            showSeasonEnd = true
        } label: {
            HStack {
                Image(systemName: "flag.checkered").foregroundStyle(Theme.accent)
                VStack(alignment: .leading) {
                    Text("Saison terminée").font(.headline).foregroundStyle(Theme.text)
                    Text("Fais tes choix de fin de saison").font(.caption).foregroundStyle(Theme.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.secondary)
            }
            .card()
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.accent.opacity(0.6)))
        }
    }
}

// MARK: - Profil

struct ProfileSection: View {
    @Environment(GameStore.self) private var store
    var goToMatch: () -> Void
    var openSection: (CareerSection) -> Void = { _ in }

    var body: some View {
        let s = store.state
        VStack(spacing: 18) {
            ZStack(alignment: .trailing) {
                Image("hero")
                    .resizable()
                    .scaledToFill()
                    .frame(height: 210)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .overlay(
                        LinearGradient(colors: [Theme.canvas.opacity(0.95), Theme.canvas.opacity(0.4), .clear], startPoint: .leading, endPoint: .trailing)
                    )
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.name).font(.title2.weight(.bold)).foregroundStyle(Theme.text)
                        Text("\(s.age) ans").font(.subheadline).foregroundStyle(Theme.secondary)
                        Text(s.club.name).font(.subheadline).foregroundStyle(Theme.secondary)
                        Text("\(s.overall)")
                            .font(.system(size: 76, weight: .heavy))
                            .foregroundStyle(Theme.accent)
                            .contentTransition(.numericText())
                        Text("Général").font(.caption).foregroundStyle(Theme.secondary)
                    }
                    Spacer()
                }
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Color.white.opacity(0.06)))

            // Accès direct aux autres rubriques de la carrière.
            HStack(spacing: 10) {
                careerTile(.popularite, titre: "Popularité", valeur: "\(s.popularity.total)/100", sous: s.popularity.label, icon: "star.fill")
                careerTile(.coach, titre: "Coach", valeur: "\(store.coachPct)%", sous: store.coachIsSubstitute ? "Remplaçant" : "Titulaire", icon: "person.badge.shield.checkmark.fill")
                careerTile(.salaire, titre: "Salaire", valeur: euros(s.monthlySalary), sous: "par mois", icon: "eurosign.circle.fill")
            }

            SectionTitle("Attributs")
            VStack(spacing: 14) {
                ForEach(Attr.allCases, id: \.self) { a in
                    AttributeBar(label: a.label, value: s.attributes[a], color: a.color)
                }
            }
            .card()

            SectionTitle("Prochain match")
            Button(action: goToMatch) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill((store.isInteractiveMatch ? Theme.green : Theme.purple).opacity(0.25)).frame(width: 48, height: 48)
                        Image(systemName: store.isInteractiveMatch ? "sportscourt.fill" : "bolt.horizontal.fill").foregroundStyle(store.isInteractiveMatch ? Theme.green : Theme.purple)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("vs \(s.nextOpponent)").font(.headline).foregroundStyle(Theme.text)
                        Text(store.isCupWeek ? store.competitionLabel : s.club.league).font(.subheadline).foregroundStyle(store.isCupWeek ? Theme.accent : Theme.secondary)
                        Text(store.matchdayLabel + (store.isInteractiveMatch ? " · 2D" : " · Simulé") + (!store.pendingEventList.isEmpty ? " · À toi de faire tes choix de semaine" : ""))
                            .font(.caption).foregroundStyle(Theme.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Theme.secondary)
                }
                .card()
            }
            .disabled(s.seasonFinished)

            if let last = s.results.first {
                SectionTitle("Dernier match")
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(last.goalsFor) – \(last.goalsAgainst) vs \(last.opponent)").font(.headline).foregroundStyle(Theme.text)
                        Text(last.absence.map { "\($0) : match sans toi" } ?? "\(last.playerGoals) but · \(last.assists) passe déc.").font(.caption).foregroundStyle(Theme.secondary)
                    }
                    Spacer()
                    if last.absence == nil {
                        Text(String(format: "%.1f", last.rating))
                            .font(.title2.weight(.heavy)).foregroundStyle(last.rating >= 7 ? Theme.accent : Theme.text)
                    } else {
                        Image(systemName: "cross.case.fill").foregroundStyle(Theme.danger)
                    }
                }
                .card()
            }
        }
    }
}

extension ProfileSection {
    private func careerTile(_ sec: CareerSection, titre: String, valeur: String, sous: String, icon: String) -> some View {
        Button { openSection(sec) } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.caption.weight(.bold)).foregroundStyle(Theme.accent)
                Text(titre).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                Text(valeur).font(.subheadline.weight(.heavy)).foregroundStyle(Theme.text).lineLimit(1).minimumScaleFactor(0.7)
                Text(sous).font(.caption2).foregroundStyle(Theme.secondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.06)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(titre) \(valeur)")
    }
}

// MARK: - Popularité

struct PopularitySection: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let s = store.state
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text("POPULARITÉ").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(s.popularity.total)").font(.system(size: 84, weight: .heavy)).foregroundStyle(Theme.accent)
                    Text("/100").font(.title3.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                Text(s.popularity.label).font(.headline).foregroundStyle(Theme.text)
            }
            .frame(maxWidth: .infinity)
            .card(padding: 20)

            VStack(spacing: 14) {
                AttributeBar(label: "Médias", value: s.popularity.media, color: Theme.blue)
                AttributeBar(label: "Réseaux", value: s.popularity.social, color: Theme.pink)
                AttributeBar(label: "Supporters", value: s.popularity.fans, color: Theme.orange)
            }
            .card()

            HStack(spacing: 12) {
                actionButton("Interview", "mic.fill", done: s.interviewDone) { store.doInterview() }
                actionButton("Publier", "camera.fill", done: s.socialDone) { store.doSocialPost() }
            }

            SectionTitle("Clubs intéressés")
            let interested = store.interestedClubs
            VStack(spacing: 0) {
                ForEach(Array(interested.enumerated()), id: \.element.club.id) { idx, item in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.club.name).font(.headline).foregroundStyle(Theme.text)
                            Text("\(item.club.division.name) · \(item.club.country.name)").font(.caption).foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                        Text(GameStore.interestLabel(item.interest))
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .foregroundStyle(item.interest >= 65 ? Color(hex: 0x0B1410) : Theme.text)
                            .background(item.interest >= 65 ? Theme.accent : Theme.surfaceHigh, in: Capsule())
                    }
                    .padding(.vertical, 12)
                    if idx < interested.count - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                }
                if interested.isEmpty {
                    Text("Aucun club ne te suit encore. Joue, marque et progresse pour te faire remarquer.").font(.subheadline).foregroundStyle(Theme.secondary)
                }
            }
            .card(padding: 16)
            Text("Les offres arrivent au mercato d'hiver (autour de la journée 11) et en fin de saison.")
                .font(.caption).foregroundStyle(Theme.secondary)

            SectionTitle("Buzz récent")
            VStack(spacing: 0) {
                if s.buzz.isEmpty {
                    Text("Joue des matchs et fais parler de toi.").font(.subheadline).foregroundStyle(Theme.secondary)
                }
                ForEach(Array(s.buzz.prefix(6).enumerated()), id: \.element.id) { idx, b in
                    HStack {
                        Text(b.title).font(.subheadline).foregroundStyle(Theme.text)
                        Spacer()
                        Text(b.delta >= 0 ? "+\(b.delta)" : "\(b.delta)")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(b.delta >= 0 ? Theme.accent : Theme.danger)
                    }
                    .padding(.vertical, 10)
                    if idx < min(s.buzz.count, 6) - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                }
            }
            .card()
        }
    }

    private func actionButton(_ title: String, _ icon: String, done: Bool, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            Label(done ? "\(title) · fait" : title, systemImage: done ? "checkmark" : icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(done ? Theme.secondary : Theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(done ? Color.white.opacity(0.06) : Theme.accent.opacity(0.4)))
        }
        .disabled(done)
    }
}


// MARK: - Coach

struct CoachSection: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let s = store.state
        let pct = store.coachPct
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text("RELATION AVEC LE COACH").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(pct)").font(.system(size: 72, weight: .heavy)).foregroundStyle(pct >= 50 ? Theme.accent : Theme.danger)
                    Text("%").font(.title3.weight(.semibold)).foregroundStyle(Theme.secondary)
                }
                Text(store.coachRelationLabel).font(.headline).foregroundStyle(Theme.text)
                ProgressView(value: Double(pct), total: 100).tint(pct >= 50 ? Theme.accent : Theme.danger)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)
            .card(padding: 20)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: store.coachIsSubstitute ? "chair.lounge.fill" : "checkmark.seal.fill").font(.title3).foregroundStyle(store.coachIsSubstitute ? Theme.danger : Theme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.coachIsSubstitute ? "Tu commences sur le banc" : "Tu es titulaire").font(.headline).foregroundStyle(Theme.text)
                        Text(store.coachStatusText).font(.subheadline).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Divider().overlay(Color.white.opacity(0.08))
                Text("Ton temps de jeu suit ta relation avec le coach : 100 % = tout le match, 75 % ≈ 68 minutes, 50 % ≈ 45 minutes, 25 % ≈ 23 minutes. Sous 50 %, tu es remplaçant : tu entres en jeu au plus tôt à la mi-temps. Améliore ta relation par tes choix de la semaine avec lui (accepter ses séances, appliquer ses consignes, écouter ses critiques…) et par de grosses performances en match.")
                    .font(.caption).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .card(padding: 16)

            SectionTitle("Historique avec le coach")
            VStack(spacing: 0) {
                if s.coachHistory.isEmpty {
                    Text("Aucun échange marquant pour l'instant. Tes choix avec le coach apparaîtront ici.").font(.subheadline).foregroundStyle(Theme.secondary)
                }
                ForEach(Array(s.coachHistory.prefix(8).enumerated()), id: \.element.id) { idx, n in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: n.delta > 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .foregroundStyle(n.delta > 0 ? Theme.turquoise : Theme.danger)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n.text).font(.subheadline.weight(.medium)).foregroundStyle(Theme.text)
                            Text("Saison \(n.season) · Journée \(n.matchday + 1)").font(.caption).foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                        Text("\(n.delta > 0 ? "+" : "")\(n.delta)%").font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(n.delta > 0 ? Theme.turquoise : Theme.danger)
                    }
                    .padding(.vertical, 10)
                    if idx < min(s.coachHistory.count, 8) - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                }
            }
            .card(padding: 16)
        }
    }
}

// MARK: - Salaire

struct SalarySection: View {
    @Environment(GameStore.self) private var store
    var openSeasonEnd: () -> Void

    var body: some View {
        let s = store.state
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("SALAIRE MENSUEL").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                Text("\(euros(s.monthlySalary))")
                    .font(.system(size: 44, weight: .heavy)).foregroundStyle(Theme.accent)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text("par mois · \(s.club.name)").font(.subheadline).foregroundStyle(Theme.secondary)
                Divider().overlay(Color.white.opacity(0.08))
                HStack {
                    VStack(alignment: .leading) {
                        Text("Solde disponible").font(.caption).foregroundStyle(Theme.secondary)
                        Text(euros(s.cash)).font(.title3.weight(.bold)).foregroundStyle(Theme.text)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Perçu cette saison").font(.caption).foregroundStyle(Theme.secondary)
                        Text(euros(s.seasonEarnings)).font(.title3.weight(.bold)).foregroundStyle(Theme.text)
                    }
                }
            }
            .card(padding: 20)

            SectionTitle("Investir en fin de saison")
            HStack(spacing: 10) {
                Image(systemName: s.seasonFinished ? "lock.open.fill" : "lock.fill").foregroundStyle(Theme.accent)
                Text(s.seasonFinished ? "C'est le moment de choisir !" : "Choix disponibles à la fin de la saison (journée \(matchesPerSeason)).")
                    .font(.subheadline).foregroundStyle(Theme.secondary)
            }
            .card()

            VStack(spacing: 0) {
                ForEach(Array(Investment.catalog.enumerated()), id: \.element.id) { idx, inv in
                    HStack(spacing: 12) {
                        Image(systemName: inv.icon).foregroundStyle(Theme.green).frame(width: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(inv.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                            Text(inv.effectText).font(.caption).foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                        Text(euros(store.price(inv))).font(.subheadline.weight(.bold).monospacedDigit()).foregroundStyle(Theme.text)
                    }
                    .padding(.vertical, 12)
                    if idx < Investment.catalog.count - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                }
            }
            .card()

            if s.seasonFinished {
                Button("Faire mes choix", action: openSeasonEnd).buttonStyle(PrimaryButtonStyle())
            }

            if !s.salaryHistory.isEmpty {
                SectionTitle("Derniers versements")
                VStack(spacing: 0) {
                    ForEach(Array(s.salaryHistory.prefix(5).enumerated()), id: \.element.id) { idx, e in
                        HStack {
                            Text(e.label).font(.subheadline).foregroundStyle(Theme.text)
                            Spacer()
                            Text("+\(euros(e.amount))").font(.subheadline.weight(.bold)).foregroundStyle(Theme.green)
                        }
                        .padding(.vertical, 10)
                        if idx < min(s.salaryHistory.count, 5) - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                    }
                }
                .card()
            }
        }
    }
}
