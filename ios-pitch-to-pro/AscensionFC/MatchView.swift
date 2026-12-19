import SwiftUI

struct MatchView: View {
    @Environment(GameStore.self) private var store
    @State private var sim: MatchSim?
    @State private var summary: MatchResult?
    @State private var quickLoading = false
    /// Semaine (clé saison+journée) dont les choix obligatoires sont terminés.
    @State private var weekDoneKey: Int?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                if let summary {
                    MatchSummaryView(result: summary) {
                        self.summary = nil
                        self.sim = nil
                    }
                } else if let sim {
                    LiveMatchView(sim: sim) {
                        finishInteractive(sim)
                    }
                    .screenshotScreen("match", scenario: "app-store")
                } else if needsWeekChoices {
                    // Les choix de semaine sont obligatoires : ils s'affichent
                    // avant la préparation du match, impossible à lancer sans eux.
                    WeekView(onComplete: { weekDoneKey = store.weekKey })
                        .screenshotScreen("week", scenario: "app-store")
                } else {
                    preMatch
                }
            }
            .navigationTitle(sim == nil && summary == nil ? "Match" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.hidden, for: .navigationBar)
            .onAppear {
                store.prepareWeek()
                prepareScreenshotMatch()
            }
            .onChange(of: store.state.matchday) { store.prepareWeek() }
        }
    }

    /// Captures App Store : ouvre directement un moment clé du match 2D.
    private func prepareScreenshotMatch() {
        guard RorkScreenshotMode.scenario == "app-store", RorkScreenshotMode.target == "match", sim == nil else { return }
        weekDoneKey = store.weekKey
        let s = store.state
        let m = MatchSim(playerName: s.name, attrs: s.attributes, energyFactor: store.energyFactor, opponent: s.nextOpponent, teamStrength: s.club.opponentStrength + 4, oppStrength: s.club.opponentStrength, playStyle: store.playStyle, fixedMomentKind: 0, coachPct: store.coachPct)
        m.teamName = s.club.name
        for _ in 0..<4000 {
            m.tick(0.1)
            if m.phase == .paused { break }
        }
        sim = m
    }

    /// Vrai tant que les choix de la semaine en cours n'ont pas été faits.
    private var needsWeekChoices: Bool {
        !store.state.seasonFinished
            && store.state.eventsWeek == store.weekKey
            && weekDoneKey != store.weekKey
    }

    private var preMatch: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Text(store.matchdayLabel.uppercased())
                        .font(.caption.weight(.bold)).tracking(1.2)
                        .foregroundStyle(Theme.secondary)
                    Text("\(store.state.club.name) vs \(store.state.nextOpponent)")
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.text)
                    Text(store.isCupWeek ? store.competitionLabel : store.state.club.league)
                        .font(.subheadline.weight(store.isCupWeek ? .heavy : .regular))
                        .foregroundStyle(store.isCupWeek ? Theme.accent : Theme.secondary)
                }
                .padding(.top, 8)

                if store.isInteractiveMatch {
                    VStack(spacing: 10) {
                        Image(systemName: "sportscourt.fill")
                            .font(.system(size: 44)).foregroundStyle(Theme.accent)
                        Text("Match en direct 2D")
                            .font(.headline).foregroundStyle(Theme.text)
                        Text("Suis le match vu du dessus. À 4 moments clés, le jeu se met en pause et c'est toi qui décides. Ou simule complètement le match d'un coup.")
                            .font(.subheadline).foregroundStyle(Theme.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .card(padding: 22)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "bolt.horizontal.fill")
                            .font(.system(size: 40)).foregroundStyle(Theme.accent)
                        Text("Match simulé")
                            .font(.headline).foregroundStyle(Theme.text)
                        Text("Ce match est simulé en résumé. Le prochain sera à jouer en 2D avec tes décisions.")
                            .font(.subheadline).foregroundStyle(Theme.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .card(padding: 22)
                }

                if let reason = store.absenceReason {
                    HStack(spacing: 12) {
                        Image(systemName: reason == "Blessé" ? "cross.case.fill" : "rectangle.portrait.fill").foregroundStyle(Theme.danger)
                        if let inj = store.state.injury {
                            Text("Blessé (\(inj.name.lowercased())) : tu ne joues pas ce match. Plus que \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "") de convalescence.")
                                .font(.subheadline).foregroundStyle(Theme.text)
                        } else {
                            Text("Suspendu : \(store.state.suspensionReason ?? "cartons"). Tu manques ce match, plus que \(store.state.suspendedMatches ?? 1) match\((store.state.suspendedMatches ?? 1) > 1 ? "s" : "") de suspension.")
                                .font(.subheadline).foregroundStyle(Theme.text)
                        }
                    }
                    .card()
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7)))
                }

                opponentAnalysisCard

                coachStatusCard

                HStack(spacing: 12) {
                    statTile("Forme", "\(store.state.overall)", "Note")
                    statTile("Énergie", "\(store.state.energy)%", store.state.energy < 50 ? "Fatigué" : "En forme")
                }

                physicalFormGauge

                if !store.state.seasonFinished {
                    playStylePicker
                }

                if store.state.seasonFinished {
                    Text("La saison est terminée. Ouvre l'onglet Carrière pour faire tes choix de fin de saison.")
                        .font(.subheadline).foregroundStyle(Theme.secondary)
                        .card()
                } else if quickLoading {
                    HStack(spacing: 10) {
                        ProgressView().tint(Theme.accent)
                        Text("Simulation du match…").foregroundStyle(Theme.secondary)
                    }
                    .padding(.vertical, 18)
                } else if store.absenceReason != nil {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.apply(store.playAbsentMatch())
                        summary = store.state.results.first
                    } label: {
                        Label("Passer le match", systemImage: "forward.end.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    Button {
                        startMatch()
                    } label: {
                        Label(store.isInteractiveMatch ? "Jouer le match" : "Simuler le match", systemImage: "play.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    if store.isInteractiveMatch {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            startMatch(forceQuick: true)
                        } label: {
                            Label("Simuler complètement le match", systemImage: "forward.end.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.turquoise)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Theme.surfaceHigh, in: Capsule())
                                .overlay(Capsule().strokeBorder(Theme.turquoise.opacity(0.6), lineWidth: 1.5))
                        }
                        .accessibilityHint("Le match est résolu en résumé, sans moments à jouer.")
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 90) // laisse le bouton passer au-dessus de la barre d'onglets
        }
    }

    /// Choix du style de jeu : mémorisé et appliqué au prochain match (2D comme simulé).
    private var playStylePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.doc.horizontal").foregroundStyle(Theme.accent)
                Text("Style de jeu")
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                Spacer()
                Text(store.playStyle.blockLabel)
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.accent)
            }
            Text("Il règle la hauteur de ton bloc, le pressing et tes passes vers l'avant pour ce match.")
                .font(.caption).foregroundStyle(Theme.secondary)
            ForEach(PlayStyle.allCases, id: \.self) { style in
                let selected = store.playStyle == style
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    store.setPlayStyle(style)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: style.icon)
                            .font(.title3)
                            .foregroundStyle(selected ? Theme.accent : Theme.secondary)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(style.label).font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                            Text(style.detail).font(.caption).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        if selected {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(12)
                    .background(selected ? Theme.accent.opacity(0.14) : Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(selected ? Theme.accent.opacity(0.7) : Color.white.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }
        }
        .card(padding: 16)
        .accessibilityElement(children: .contain)
    }

    /// Forme physique avant le match : même jauge et même couleur que dans les moments clés.
    private var physicalFormGauge: some View {
        let energy = store.state.energy
        let color = energyColor(energy)
        let status = energyStatus(energy)
        let delta = Int(((store.energyFactor - 1) * 100).rounded())
        let impact: String = delta == 0 ? "Énergie optimale" : "\(delta) % sur tes chances"
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: store.isInjured ? "cross.case.fill" : "heart.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text("Forme physique \(energy)%")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.text)
                Text("· \(status)")
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
                Spacer()
                Text(impact)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
            }
            ProgressView(value: Double(energy), total: 100)
                .tint(color)
            Text("C'est cette forme qui déterminera tes chances dans les moments clés" + (store.isInjured ? ", réduites par ta blessure." : "."))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
        .card(padding: 16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Forme physique \(energy) pour cent, \(status). Impact : \(impact)")
    }

    /// Analyse de l'adversaire : classement, tactique probable, forme et 5 derniers résultats.
    private var opponentAnalysisCard: some View {
        let opp = store.state.nextOpponent
        let record = store.opponentRecord(for: opp)
        let position = store.opponentLeaguePosition(for: opp)
        let lines = store.opponentLastResults(for: opp)
        let seasonLines = store.opponentSeasonLines(for: opp)
        let tactic = store.opponentTacticProfile(for: opp)
        let top = store.opponentTopScorer(for: opp)
        let played = record?.played ?? 0
        let avgFor = played > 0 ? Double(record?.goalsFor ?? 0) / Double(played) : 0
        let avgAgainst = played > 0 ? Double(record?.goalsAgainst ?? 0) / Double(played) : 0
        let formPoints = lines.reduce(0) { $0 + $1.points }
        let formMax = max(1, lines.count * 3)
        let attackScore = Int(min(100, avgFor / 3 * 100))
        let defenseScore = Int(max(5, 100 - avgAgainst / 3 * 100))
        let formScore = Int(Double(formPoints) / Double(formMax) * 100)
        let homeText = splitRecord(seasonLines, home: true)
        let awayText = splitRecord(seasonLines, home: false)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.accent)
                Text("Analyse de l'adversaire").font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                Spacer()
                if let position, let record {
                    Text("\(position)e · \(record.points) pts")
                        .font(.caption.weight(.bold)).foregroundStyle(Color(hex: 0x0B1410))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Theme.accent, in: Capsule())
                }
            }

            if let record {
                Text("\(record.won)V · \(record.drawn)N · \(record.lost)D en \(played) match\(played > 1 ? "s" : "") · Diff. \(record.goalDifference > 0 ? "+" : "")\(record.goalDifference) · \(store.opponentStrengthLabel(for: opp))")
                    .font(.caption).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: tactic.icon).font(.title3).foregroundStyle(Theme.accent).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tactique probable : \(tactic.name)").font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                    Text(tactic.detail).font(.caption).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }

            if played > 0 {
                VStack(spacing: 6) {
                    analysisBar("Attaque", attackScore, "\(fmtAvg(avgFor)) buts/match", Theme.pink)
                    analysisBar("Défense", defenseScore, "\(fmtAvg(avgAgainst)) encaissés/match", Theme.blue)
                    analysisBar("Dynamique", formScore, "\(formPoints) pts sur les \(lines.count) derniers", Theme.green)
                }
                Text("À domicile : \(homeText)   ·   À l'extérieur : \(awayText)")
                    .font(.caption).foregroundStyle(Theme.secondary)
            }

            if lines.isEmpty {
                Text("Premier duel de la saison contre cette équipe : pas encore de résultats à analyser.")
                    .font(.caption).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Ses 5 derniers résultats").font(.caption.weight(.bold)).foregroundStyle(Theme.secondary)
                VStack(spacing: 0) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                        HStack(spacing: 8) {
                            Text("J\(line.matchday + 1)").font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary).frame(width: 30, alignment: .leading)
                            Text(line.isHome ? "vs" : "chez").font(.caption).foregroundStyle(Theme.secondary)
                            Text(line.opponent).font(.caption.weight(.semibold)).foregroundStyle(Theme.text)
                                .lineLimit(1).minimumScaleFactor(0.7).allowsTightening(true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(line.goalsFor) – \(line.goalsAgainst)")
                                .font(.caption.weight(.heavy).monospacedDigit()).foregroundStyle(Theme.text)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            Text(line.outcome)
                                .font(.caption2.weight(.heavy)).foregroundStyle(Color(hex: 0x0B1410))
                                .frame(width: 20, height: 20)
                                .background(outcomeColor(line.outcome), in: Circle())
                        }
                        .padding(.vertical, 5)
                        if idx < lines.count - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                    }
                }
            }

            if let top {
                HStack(spacing: 8) {
                    Image(systemName: "person.fill").font(.caption).foregroundStyle(Theme.accent)
                    Text("Joueur à surveiller : \(top.name) — \(top.goals) but\(top.goals > 1 ? "s" : "")")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.text)
                }
            }

            Text(opponentVerdict(record: record, formPoints: formPoints, lines: lines))
                .font(.caption.italic()).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 16)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Analyse de l'adversaire \(opp)")
    }

    private func analysisBar(_ label: String, _ score: Int, _ value: String, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Text(label).font(.caption.weight(.bold)).foregroundStyle(color).frame(width: 74, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule().fill(LinearGradient(colors: [color.opacity(0.7), color], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(min(max(score, 0), 100)) / 100)
                }
            }
            .frame(height: 7)
            Text(value).font(.caption.monospacedDigit()).foregroundStyle(Theme.secondary)
                .frame(width: 118, alignment: .trailing)
        }
    }

    private func fmtAvg(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }

    private func outcomeColor(_ o: String) -> Color {
        o == "V" ? Theme.green : (o == "N" ? Theme.secondary : Theme.danger)
    }

    private func splitRecord(_ lines: [OpponentMatchLine], home: Bool) -> String {
        let sel = lines.filter { $0.isHome == home }
        guard !sel.isEmpty else { return "—" }
        let w = sel.filter { $0.outcome == "V" }.count
        let d = sel.filter { $0.outcome == "N" }.count
        let l = sel.filter { $0.outcome == "D" }.count
        return "\(w)V \(d)N \(l)D"
    }

    private func opponentVerdict(record: LeagueTeamRecord?, formPoints: Int, lines: [OpponentMatchLine]) -> String {
        guard let record, record.played > 0, !lines.isEmpty else {
            return "Lecture encore impossible : les premiers résultats de la saison donneront le ton de ce duel."
        }
        if formPoints >= 10 { return "En pleine confiance : \(oppNameForVerdict) enchaîne les bons résultats. Méfiance maximale." }
        if formPoints >= 8 { return "Équipe en forme sur ses derniers matchs : un duel serré en perspective." }
        if formPoints >= 5 { return "Dynamique irrégulière : capable de battre n'importe qui, mais aussi de passer à côté." }
        return "En difficulté sur ses derniers matchs : une occasion à saisir, sans pour autant le sous-estimer."
    }

    private var oppNameForVerdict: String { store.state.nextOpponent }

    /// Statut coach avant le match : titulaire/remplaçant et temps de jeu prévu.
    private var coachStatusCard: some View {
        let pct = store.coachPct
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: store.coachIsSubstitute ? "chair.lounge.fill" : "person.badge.shield.checkmark.fill")
                .font(.title3).foregroundStyle(store.coachIsSubstitute ? Theme.danger : Theme.accent)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Coach · \(pct)%").font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                    Text(store.coachRelationLabel).font(.caption).foregroundStyle(Theme.secondary)
                }
                Text(store.coachStatusText).font(.caption).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Ta relation évolue avec tes choix de la semaine face au coach. Détail dans Carrière → Coach.")
                    .font(.caption2).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private func statTile(_ title: String, _ value: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
            Text(value).font(.system(size: 34, weight: .heavy, design: .default)).foregroundStyle(Theme.accent)
            Text(sub).font(.caption).foregroundStyle(Theme.secondary)
        }
        .card()
    }

    private func startMatch(forceQuick: Bool = false) {
        guard !needsWeekChoices else { return }
        let s = store.state
        let teamStrength = s.club.opponentStrength + 2
        let oppStrength = store.opponentStrength
        let attrs = store.effectiveAttributes
        let aggr = max(0.6, min(1.6, 1.0 + Double(70 - s.moraleValue) / 100 + Double(50 - s.energy) / 200))
        if store.isInteractiveMatch && !forceQuick {
            sim = MatchSim(playerName: s.name, attrs: attrs, energyFactor: store.energyFactor, opponent: s.nextOpponent, teamStrength: teamStrength + (s.overall - s.club.opponentStrength) / 3, oppStrength: oppStrength, playStyle: store.playStyle, coachPct: store.coachPct)
            sim?.aggression = aggr
            sim?.teamName = s.club.name
        } else {
            quickLoading = true
            Task {
                try? await Task.sleep(for: .seconds(1.4))
                let r = QuickMatch.play(attrs: attrs, energyFactor: store.energyFactor, opponent: s.nextOpponent, teamStrength: teamStrength + (s.overall - s.club.opponentStrength) / 3, oppStrength: oppStrength, season: s.season, matchday: s.matchday, name: s.name, playStyle: store.playStyle, coachPct: store.coachPct, aggression: aggr)
                quickLoading = false
                store.apply(r)
                summary = store.state.results.first
            }
        }
    }

    private func finishInteractive(_ sim: MatchSim) {
        let r = sim.finalResult(season: store.state.season, matchday: store.state.matchday)
        store.apply(r)
        summary = store.state.results.first
    }
}

// MARK: - Live

struct LiveMatchView: View {
    @Bindable var sim: MatchSim
    let onFinish: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        ScrollView {
        VStack(spacing: 12) {
            scoreboard
            ZStack {
                LiveTrackerView(sim: sim)
                if let label = sim.replayLabel {
                    VStack {
                        Text(label.uppercased())
                            .font(.caption.weight(.heavy))
                            .tracking(1)
                            .foregroundStyle(Color(hex: 0x0B1410))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Theme.turquoise, in: Capsule())
                            .padding(.top, 14)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(false)
                }
            }
            .animation(.spring(duration: 0.3), value: sim.phase)
            .sensoryFeedback(.success, trigger: sim.celebration?.id)
            .onChange(of: sim.celebration?.id) { _, id in if id != nil { SoundManager.shared.goal() } }
            .onAppear { SoundManager.shared.startMatch() }
            .onDisappear { SoundManager.shared.startMenu() }

            if sim.phase == .resolution {
                Text(sim.resolutionText)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.text)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.12)))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if sim.phase == .paused, let m = sim.moment {
                decisionCard(m)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if sim.phase == .finished {
                Button("Voir le résumé") { onFinish() }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                controls
            }
            LiveStatsCard(sim: sim)
            LiveTimelineCard(sim: sim)
        }
        .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, 16)
        .overlay {
            if let c = sim.celebration {
                GoalCelebrationView(celebration: c)
                    .id(c.id)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: sim.celebration?.id)
        .animation(.spring(duration: 0.35), value: sim.phase)
        .task {
            while !Task.isCancelled && sim.phase != .finished {
                try? await Task.sleep(for: .milliseconds(33))
                sim.tick(0.033)
            }
        }
    }

    private var scoreboard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.state.club.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).lineLimit(1)
                Text("\(sim.homeScore)").font(.system(size: 40, weight: .heavy)).foregroundStyle(Theme.text)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(Int(sim.minute))'")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.accent)
                Text(sim.phase == .paused ? "MOMENT CLÉ" : "EN DIRECT")
                    .font(.system(size: 10, weight: .heavy)).tracking(1)
                    .foregroundStyle(sim.phase == .paused ? Theme.accent : Theme.secondary)
                Text(sim.playStyle.label.uppercased())
                    .font(.system(size: 9, weight: .bold)).tracking(1)
                    .foregroundStyle(Theme.accent.opacity(0.85))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(sim.opponent).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).lineLimit(1)
                Text("\(sim.awayScore)").font(.system(size: 40, weight: .heavy)).foregroundStyle(Theme.text)
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
    }

    /// Légende des ronds du terrain 2D : couleurs, côté et sens d'attaque de chaque équipe.
    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(outer: Color(hex: 0xF2F5EF), inner: Color(hex: 0xD84A3A), label: "Domicile · bas ▲")
            legendItem(outer: Color(hex: 0xE8E8E8), inner: Color(hex: 0x3A4A66), label: "Extérieur · haut ▼")
            legendItem(outer: Theme.accent, inner: Theme.accent, label: sim.playerOnPitch ? "Toi" : "Toi · sur le banc")
            legendItem(outer: .white, inner: .white, label: "Ballon", ball: true)
        }
        .frame(maxWidth: .infinity)
    }

    private func legendItem(outer: Color, inner: Color, label: String, ball: Bool = false) -> some View {
        HStack(spacing: 5) {
            ZStack {
                Circle().fill(outer).frame(width: 12, height: 12)
                if ball {
                    Circle().stroke(.black, lineWidth: 1).frame(width: 12, height: 12)
                } else {
                    Circle().fill(inner).frame(width: 8, height: 8)
                }
            }
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary).lineLimit(1)
        }
    }

    private var simulateRestButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            sim.simulateToEnd()
        } label: {
            Label("Simuler la fin", systemImage: "forward.end.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.turquoise)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(Theme.surfaceHigh, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.turquoise.opacity(0.6), lineWidth: 1.5))
        }
        .accessibilityLabel("Simuler la fin du match")
        .accessibilityHint("Le reste du match est résolu automatiquement jusqu'au coup de sifflet final.")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
        HStack(spacing: 10) {
            ForEach([1.0, 2.0, 4.0], id: \.self) { s in
                Button {
                    sim.speed = s
                } label: {
                    Text("x\(Int(s))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(sim.speed == s ? Color(hex: 0x0B1410) : Theme.text)
                        .padding(.horizontal, 15).padding(.vertical, 9)
                        .background(sim.speed == s ? Theme.accent : Theme.surface, in: Capsule())
                }
            }
            Spacer()
            simulateRestButton
        }
        if let last = sim.feed.first {
            Text(last).font(.caption).foregroundStyle(Theme.secondary).lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        }
    }

    private var energyGauge: some View {
        let energy = store.state.energy
        let factor = store.energyFactor
        let delta = Int(((factor - 1) * 100).rounded())
        let color = energyColor(energy)
        let status = energyStatus(energy)
        let impact: String = delta == 0 ? "Énergie optimale" : "\(delta) % sur tes chances"
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: store.isInjured ? "cross.case.fill" : "bolt.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text("Énergie \(energy)%")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.text)
                Text("· \(status)")
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
                Spacer()
                Text(impact)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
            }
            ProgressView(value: Double(energy), total: 100)
                .tint(color)
            Text("Les % des choix tiennent déjà compte de ton énergie" + (store.isInjured ? " et de ta blessure." : "."))
                .font(.system(size: 10))
                .foregroundStyle(Theme.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Énergie \(energy) pour cent, \(status). Impact : \(impact)")
    }

    private func decisionCard(_ m: KeyMoment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(m.minute)' · \(m.title)").font(.headline).foregroundStyle(Theme.accent)
                Spacer()
            }
            Text(m.situation).font(.subheadline).foregroundStyle(Theme.secondary)
            energyGauge
            HStack(alignment: .top, spacing: 8) {
                ForEach(m.choices) { c in
                    ActionChoiceCard(choice: c, kind: ActionKind.of(choice: c)) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        sim.choose(c)
                    }
                }
            }
            HStack {
                Spacer()
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    sim.simulateToEnd()
                } label: {
                    Label("Simuler la fin du match", systemImage: "forward.end.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.turquoise)
                }
                .accessibilityHint("Le reste du match est résolu automatiquement, ce moment clé compris.")
            }
        }
        .card()
    }
}

// MARK: - Cartes d'action des moments clés

/// Le geste que la carte illustre, déduit du choix proposé.
enum ActionKind {
    case shot, passMate, dribble, throughBall, run, hold, tackle, press, dropBack, cross, shortPass

    static func of(choice: Choice) -> ActionKind {
        switch choice.title {
        case "Tirer", "Tir direct": return .shot
        case "Passer à Diallo": return .passMate
        case "Dribbler": return .dribble
        case "Passe en profondeur": return .throughBall
        case "Course balle au pied": return .run
        case "Temporiser": return .hold
        case "Tacler": return .tackle
        case "Presser": return .press
        case "Se replacer": return .dropBack
        case "Centre dans la surface": return .cross
        case "Jouer court": return .shortPass
        default:
            switch choice.icon {
            case "scope": return .shot
            case "figure.run": return .dribble
            default: return .passMate
            }
        }
    }
}

/// Carte d'un choix : le mini-terrain dessine l'action (trajectoire, appels,
/// duels), le titre la nomme et le pourcentage reste toujours visible.
struct ActionChoiceCard: View {
    let choice: Choice
    let kind: ActionKind
    let onTap: () -> Void

    private var pct: Int { Int(choice.chance * 100) }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                ZStack(alignment: .bottomTrailing) {
                    ActionDiagram(kind: kind)
                        .frame(height: 74)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    Text("\(pct)%")
                        .font(.caption2.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Color(hex: 0x0B1410))
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Theme.accent, in: Capsule())
                        .padding(5)
                }
                Text(choice.title)
                    .font(.footnote.weight(.bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .frame(height: 30, alignment: .top)
                Text(choice.detail)
                    .font(.caption2)
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.85)
                    .frame(height: 26, alignment: .top)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule().fill(Theme.accent)
                            .frame(width: geo.size.width * CGFloat(choice.chance))
                    }
                }
                .frame(height: 4)
            }
            .foregroundStyle(Theme.text)
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.accent.opacity(0.35)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(choice.title), \(pct) pour cent de réussite. \(choice.detail)")
    }
}

/// Mini-terrain schématique de l'action : toi en vert fluo, tes coéquipiers en
/// blanc/rouge, les adversaires en bleu-gris, la trajectoire en pointillés.
struct ActionDiagram: View {
    let kind: ActionKind

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: w * x, y: h * y) }
            let mate = Color(hex: 0xF2F5EF)
            let mateCore = Color(hex: 0xD84A3A)
            let opp = Color(hex: 0x8FA8CC)
            let oppCore = Color(hex: 0x2C3E5E)
            let meCol = Theme.accent
            let dash = StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [4, 3])
            let solid = StrokeStyle(lineWidth: 1.6, lineCap: .round)

            func dot(_ c: CGPoint, _ fill: Color, core: Color? = nil, r: CGFloat = 5) {
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(fill))
                if let core {
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.55, y: c.y - r * 0.55, width: r * 1.1, height: r * 1.1)), with: .color(core))
                }
            }
            func me(_ c: CGPoint) { dot(c, meCol, r: 6) }
            func ballAt(_ c: CGPoint) {
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(.white))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(.black.opacity(0.6)), lineWidth: 0.8)
            }
            func dashed(_ pts: [CGPoint]) {
                let path = Path { p in p.move(to: pts[0]); for pt in pts.dropFirst() { p.addLine(to: pt) } }
                ctx.stroke(path, with: .color(.white.opacity(0.9)), style: dash)
            }
            func curved(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint) {
                var path = Path(); path.move(to: a); path.addQuadCurve(to: b, control: c)
                ctx.stroke(path, with: .color(.white.opacity(0.9)), style: dash)
            }
            func arrowHead(_ tip: CGPoint, _ from: CGPoint) {
                let ang = atan2(tip.y - from.y, tip.x - from.x)
                for d: CGFloat in [-0.45, 0.45] {
                    var p = Path(); p.move(to: tip)
                    p.addLine(to: CGPoint(x: tip.x - 7 * cos(ang + d), y: tip.y - 7 * sin(ang + d)))
                    ctx.stroke(p, with: .color(.white.opacity(0.9)), style: solid)
                }
            }
            func goalBar(top: Bool) {
                let y: CGFloat = top ? 5 : h - 5
                ctx.fill(Path(CGRect(x: w * 0.32, y: y - 2, width: w * 0.36, height: 4)), with: .color(.white.opacity(0.9)))
            }
            func boxRect(top: Bool) {
                let bw = w * 0.68, bh = h * 0.30
                let rect = top ? CGRect(x: (w - bw) / 2, y: 3, width: bw, height: bh) : CGRect(x: (w - bw) / 2, y: h - bh - 3, width: bw, height: bh)
                ctx.stroke(Path(rect), with: .color(.white.opacity(0.35)), lineWidth: 1)
            }

            // Pelouse
            for i in 0..<4 {
                let rect = CGRect(x: 0, y: h * CGFloat(i) / 4, width: w, height: h / 4 + 1)
                ctx.fill(Path(rect), with: .color(i % 2 == 0 ? Color(hex: 0x1B4A2C) : Color(hex: 0x205533)))
            }
            ctx.stroke(Path(CGRect(x: 3, y: 3, width: w - 6, height: h - 6)), with: .color(.white.opacity(0.3)), lineWidth: 1)

            switch kind {
            case .shot:
                boxRect(top: true); goalBar(top: true)
                dot(P(0.5, 0.20), opp, core: oppCore)                       // gardien
                dot(P(0.28, 0.38), opp, core: oppCore); dot(P(0.74, 0.38), opp, core: oppCore)
                me(P(0.5, 0.74)); ballAt(P(0.54, 0.66))
                dashed([P(0.54, 0.66), P(0.66, 0.10)]); arrowHead(P(0.66, 0.10), P(0.54, 0.66))
            case .passMate:
                dot(P(0.78, 0.28), opp, core: oppCore)
                dot(P(0.45, 0.52), opp, core: oppCore)                       // défenseur à contourner
                dot(P(0.26, 0.30), mate, core: mateCore)                     // Diallo, démarqué
                me(P(0.62, 0.74)); ballAt(P(0.57, 0.67))
                dashed([P(0.57, 0.67), P(0.30, 0.34)]); arrowHead(P(0.30, 0.34), P(0.57, 0.67))
            case .dribble:
                dot(P(0.58, 0.55), opp, core: oppCore); dot(P(0.34, 0.32), opp, core: oppCore)
                dot(P(0.75, 0.22), mate, core: mateCore)
                me(P(0.30, 0.78)); ballAt(P(0.34, 0.71))
                curved(P(0.34, 0.71), P(0.68, 0.52), P(0.44, 0.18)); arrowHead(P(0.44, 0.18), P(0.60, 0.40))
            case .throughBall:
                boxRect(top: true); goalBar(top: true)
                dot(P(0.36, 0.44), opp, core: oppCore); dot(P(0.64, 0.44), opp, core: oppCore) // deux défenseurs, couloir entre eux
                dot(P(0.5, 0.18), mate, core: mateCore)                      // attaquant en appel
                me(P(0.5, 0.84)); ballAt(P(0.5, 0.76))
                dashed([P(0.5, 0.76), P(0.5, 0.24)]); arrowHead(P(0.5, 0.24), P(0.5, 0.76))
            case .run:
                dot(P(0.62, 0.42), opp, core: oppCore); dot(P(0.22, 0.30), opp, core: oppCore)
                dot(P(0.78, 0.16), mate, core: mateCore)
                me(P(0.28, 0.82)); ballAt(P(0.33, 0.74))
                for off in [-0.07, 0.0, 0.07] {                              // lignes de vitesse
                    var p = Path(); p.move(to: P(0.28 + off, 0.92)); p.addLine(to: P(0.36 + off, 0.80))
                    ctx.stroke(p, with: .color(.white.opacity(0.55)), style: solid)
                }
                dashed([P(0.33, 0.74), P(0.66, 0.24)]); arrowHead(P(0.66, 0.24), P(0.33, 0.74))
            case .hold:
                dot(P(0.5, 0.28), opp, core: oppCore)
                dot(P(0.24, 0.44), mate, core: mateCore); dot(P(0.76, 0.44), mate, core: mateCore)
                me(P(0.5, 0.62)); ballAt(P(0.5, 0.54))
                dashed([P(0.48, 0.55), P(0.28, 0.46)]); dashed([P(0.52, 0.55), P(0.72, 0.46)])
            case .shortPass:
                dot(P(0.5, 0.30), opp, core: oppCore)
                dot(P(0.22, 0.50), mate, core: mateCore); dot(P(0.78, 0.50), mate, core: mateCore)
                me(P(0.5, 0.68)); ballAt(P(0.53, 0.61))
                dashed([P(0.53, 0.61), P(0.74, 0.52)]); arrowHead(P(0.74, 0.52), P(0.53, 0.61))
            case .tackle:
                boxRect(top: false); goalBar(top: false)
                dot(P(0.5, 0.34), opp, core: oppCore); ballAt(P(0.5, 0.44))  // porteur adverse
                dot(P(0.72, 0.24), opp, core: oppCore)
                me(P(0.30, 0.66))                                            // toi, en glissade
                var slide = Path(); slide.move(to: P(0.32, 0.63)); slide.addLine(to: P(0.47, 0.48))
                ctx.stroke(slide, with: .color(meCol), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                dashed([P(0.52, 0.46), P(0.76, 0.58)]); arrowHead(P(0.76, 0.58), P(0.52, 0.46)) // ballon dégagé sur le côté
            case .press:
                dot(P(0.42, 0.36), opp, core: oppCore); ballAt(P(0.38, 0.30))
                dot(P(0.75, 0.22), opp, core: oppCore)
                dot(P(0.22, 0.60), mate, core: mateCore)
                me(P(0.58, 0.52))                                            // toi, dessus
                ctx.stroke(Path(ellipseIn: CGRect(x: w * 0.42 - 11, y: h * 0.36 - 11, width: 22, height: 22)), with: .color(meCol.opacity(0.8)), style: dash) // cercle de pression
                curved(P(0.60, 0.50), P(0.48, 0.44), P(0.44, 0.39))
            case .dropBack:
                boxRect(top: false); goalBar(top: false)
                dot(P(0.5, 0.30), opp, core: oppCore); ballAt(P(0.5, 0.39))
                dot(P(0.72, 0.22), opp, core: oppCore)
                let shield = Path(CGRect(x: w * 0.24, y: h * 0.52, width: w * 0.52, height: h * 0.16))
                ctx.fill(shield, with: .color(meCol.opacity(0.18)))
                me(P(0.5, 0.60))
                dashed([P(0.5, 0.75), P(0.5, 0.63)]); arrowHead(P(0.5, 0.63), P(0.5, 0.75))     // tu recules fermer l'espace
            case .cross:
                boxRect(top: true); goalBar(top: true)
                dot(P(0.5, 0.18), opp, core: oppCore)
                dot(P(0.36, 0.32), opp, core: oppCore); dot(P(0.68, 0.32), opp, core: oppCore)
                dot(P(0.56, 0.26), mate, core: mateCore)                     // tête au second poteau
                me(P(0.14, 0.68)); ballAt(P(0.18, 0.62))
                curved(P(0.18, 0.62), P(0.22, 0.30), P(0.54, 0.24)); arrowHead(P(0.54, 0.24), P(0.30, 0.32))
            }
        }
    }
}

// MARK: - Pitch

struct PitchView: View {
    var sim: MatchSim
    @State private var pulse = false

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            // Pelouse rayée
            let stripes = 10
            for i in 0..<stripes {
                let rect = CGRect(x: 0, y: h * CGFloat(i) / CGFloat(stripes), width: w, height: h / CGFloat(stripes) + 1)
                ctx.fill(Path(rect), with: .color(i % 2 == 0 ? Color(hex: 0x1B4A2C) : Color(hex: 0x205533)))
            }
            let line = Color.white.opacity(0.45)
            let inset: CGFloat = 8
            let field = CGRect(x: inset, y: inset, width: w - 2 * inset, height: h - 2 * inset)
            ctx.stroke(Path(field), with: .color(line), lineWidth: 1.5)
            var mid = Path()
            mid.move(to: CGPoint(x: field.minX, y: h / 2)); mid.addLine(to: CGPoint(x: field.maxX, y: h / 2))
            ctx.stroke(mid, with: .color(line), lineWidth: 1.5)
            ctx.stroke(Path(ellipseIn: CGRect(x: w / 2 - 34, y: h / 2 - 34, width: 68, height: 68)), with: .color(line), lineWidth: 1.5)
            let boxW = w * 0.56, boxH = h * 0.15
            ctx.stroke(Path(CGRect(x: (w - boxW) / 2, y: field.minY, width: boxW, height: boxH)), with: .color(line), lineWidth: 1.5)
            ctx.stroke(Path(CGRect(x: (w - boxW) / 2, y: field.maxY - boxH, width: boxW, height: boxH)), with: .color(line), lineWidth: 1.5)
            let goalW = w * 0.2
            ctx.fill(Path(CGRect(x: (w - goalW) / 2, y: field.minY - 4, width: goalW, height: 5)), with: .color(.white.opacity(0.8)))
            ctx.fill(Path(CGRect(x: (w - goalW) / 2, y: field.maxY - 1, width: goalW, height: 5)), with: .color(.white.opacity(0.8)))

            func pt(_ p: CGPoint) -> CGPoint {
                CGPoint(x: field.minX + p.x * field.width, y: field.minY + p.y * field.height)
            }
            // Adversaires
            for d in sim.away {
                let c = pt(d.pos)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12)), with: .color(Color(hex: 0xE8E8E8).opacity(0.9)))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4, y: c.y - 4, width: 8, height: 8)), with: .color(Color(hex: 0x3A4A66)))
            }
            // Ton équipe
            for d in sim.home where d.id != MatchSim.playerIndex {
                let c = pt(d.pos)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12)), with: .color(Color(hex: 0xF2F5EF)))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4, y: c.y - 4, width: 8, height: 8)), with: .color(Color(hex: 0xD84A3A)))
            }
            // Ballon
            let b = pt(sim.ball)
            ctx.fill(Path(ellipseIn: CGRect(x: b.x - 5, y: b.y - 5, width: 10, height: 10)), with: .color(.white))
            ctx.stroke(Path(ellipseIn: CGRect(x: b.x - 5, y: b.y - 5, width: 10, height: 10)), with: .color(.black), lineWidth: 1)
        }
        .overlay {
            GeometryReader { geo in
                let inset: CGFloat = 8
                let fw = geo.size.width - 2 * inset, fh = geo.size.height - 2 * inset
                let p = sim.home[MatchSim.playerIndex].pos
                let c = CGPoint(x: inset + p.x * fw, y: inset + p.y * fh)
                ZStack {
                    Circle().stroke(Theme.accent.opacity(0.7), lineWidth: 2)
                        .frame(width: 26, height: 26)
                        .scaleEffect(pulse ? 1.45 : 1)
                        .opacity(pulse ? 0 : 1)
                    Circle().fill(Theme.accent).frame(width: 14, height: 14)
                    Circle().stroke(Color.black.opacity(0.5), lineWidth: 1).frame(width: 14, height: 14)
                }
                .position(c)
                // Repères de côté : domicile en bas (marque en haut), extérieur en haut (marque en bas)
                endLabel(text: "EXTÉRIEUR · marque en bas ▼", color: Color(hex: 0x8FA8CC))
                    .position(x: geo.size.width / 2, y: 20)
                endLabel(text: "DOMICILE · marque en haut ▲", color: Color(hex: 0xFF8A7A))
                    .position(x: geo.size.width / 2, y: geo.size.height - 20)
            }
            .allowsHitTesting(false)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.1).repeatForever(autoreverses: false)) { pulse = true }
        }
    }

    private func endLabel(text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 9, weight: .heavy)).tracking(0.4).foregroundStyle(.white)
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(.black.opacity(0.45), in: Capsule())
    }
}

// MARK: - Résumé

struct MatchSummaryView: View {
    let result: MatchResult
    let onClose: () -> Void
    @Environment(GameStore.self) private var store

    var ratingColor: Color {
        result.rating >= 7 ? Theme.accent : (result.rating >= 6 ? Theme.text : Theme.danger)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(result.goalsFor > result.goalsAgainst ? "VICTOIRE" : (result.goalsFor == result.goalsAgainst ? "MATCH NUL" : "DÉFAITE"))
                    .font(.caption.weight(.heavy)).tracking(2)
                    .foregroundStyle(result.goalsFor > result.goalsAgainst ? Theme.accent : Theme.secondary)
                    .padding(.top, 20)
                Text("\(result.goalsFor) – \(result.goalsAgainst)")
                    .font(.system(size: 64, weight: .heavy)).foregroundStyle(Theme.text)
                Text("vs \(result.opponent)").font(.headline).foregroundStyle(Theme.secondary)

                if let abs = result.absence {
                    HStack(spacing: 12) {
                        Image(systemName: abs == "Blessé" ? "cross.case.fill" : "rectangle.portrait.fill").font(.title3).foregroundStyle(Theme.danger)
                        Text("\(abs) : tu as regardé ce match depuis les tribunes. Aucune note, aucune progression.")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    }
                    .card()
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7)))
                }
                if result.absence == nil {
                VStack(spacing: 4) {
                    Text("Ta note").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                    Text(String(format: "%.1f", result.rating))
                        .font(.system(size: 72, weight: .heavy)).foregroundStyle(ratingColor)
                }
                .card()

                HStack(spacing: 12) {
                    tile("Buts", "\(result.playerGoals)")
                    tile("Passes déc.", "\(result.assists)")
                    tile("Popularité", result.popularityGain >= 0 ? "+\(result.popularityGain)" : "\(result.popularityGain)")
                }

                }
                if result.redCard == true || (result.yellowCards ?? 0) > 0 {
                    HStack(spacing: 10) {
                        Image(systemName: "rectangle.portrait.fill").foregroundStyle(result.redCard == true ? Theme.danger : Theme.accent)
                        Text(result.redCard == true ? "Expulsé ! Carton rouge." : "Carton jaune reçu.")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                        Spacer()
                    }
                    .card(padding: 14)
                }
                if let note = result.suspensionNote {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.danger)
                        Text(note).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    }
                    .card(padding: 14)
                }
                if result.minutesPlayed > 0 {
                    HStack(spacing: 10) {
                        Image(systemName: result.minutesPlayed >= 90 ? "checkmark.seal.fill" : "clock.fill").foregroundStyle(Theme.accent)
                        Text(result.minutesPlayed >= 90 ? "Tu as joué tout le match (90 min)." : "Tu as joué \(result.minutesPlayed) minutes.")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                        Spacer()
                    }
                    .card(padding: 14)
                }

                if let note = result.injuryNote {
                    HStack(spacing: 12) {
                        Image(systemName: "cross.case.fill").font(.title3).foregroundStyle(Theme.danger)
                        Text(note).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    }
                    .card()
                    .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7)))
                }

                if !result.highlights.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Temps forts").font(.headline).foregroundStyle(Theme.text)
                        ForEach(result.highlights, id: \.self) { h in
                            Text(h).font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                    }
                    .card()
                }

                Button("Continuer", action: onClose)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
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


// MARK: - Animation de but (type GIF, entièrement dessinée)

/// Boucle de ~2,4 s : un ballon file dans le filet, le filet ondule, des
/// confettis éclatent. Dessous : équipe qui marque, buteur et minute.
struct GoalCelebrationView: View {
    let celebration: MatchSim.GoalCelebration
    @State private var start = Date()

    private var tint: Color { celebration.isHome ? Theme.accent : Theme.danger }

    var body: some View {
        ZStack {
            Theme.canvas
            VStack(spacing: 10) {
                TimelineView(.animation) { ctx in
                    Canvas { gc, size in
                        draw(&gc, size: size, t: ctx.date.timeIntervalSince(start).truncatingRemainder(dividingBy: 2.4))
                    }
                }
                .frame(height: 170)
                .padding(.horizontal, 24)

                Text("BUT !")
                    .font(.system(size: 40, weight: .black))
                    .foregroundStyle(tint)
                    .shadow(color: tint.opacity(0.6), radius: 14)
                VStack(spacing: 4) {
                    Text(celebration.team)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Theme.text)
                    Text("\(celebration.scorer) · \(celebration.minute)'")
                        .font(.headline)
                        .foregroundStyle(tint)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("But de \(celebration.team), marqué par \(celebration.scorer), \(celebration.minute)e minute")
    }

    private func draw(_ gc: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let goal = CGRect(x: w * 0.12, y: h * 0.08, width: w * 0.76, height: h * 0.52)
        let impact = t > 0.9 ? min(1, (t - 0.9) / 0.25) : 0
        let ripple = t > 0.9 ? sin((t - 0.9) * 14) * 5 * exp(-(t - 0.9) * 2.6) : 0

        // Filet : lignes verticales/horizontales qui ondulent autour du point d'impact.
        let target = CGPoint(x: goal.midX + w * 0.1, y: goal.midY)
        var net = Path()
        for i in 0...12 {
            let x = goal.minX + goal.width * CGFloat(i) / 12
            net.move(to: CGPoint(x: x, y: goal.minY))
            for j in 1...8 {
                let y = goal.minY + goal.height * CGFloat(j) / 8
                let d = hypot(x - target.x, y - target.y)
                let bulge = CGFloat(ripple) * max(0, 1 - d / 130)
                net.addLine(to: CGPoint(x: x + (x - target.x) * 0.02 * bulge, y: y + bulge))
            }
        }
        for j in 0...8 {
            let y = goal.minY + goal.height * CGFloat(j) / 8
            net.move(to: CGPoint(x: goal.minX, y: y))
            for i in 1...12 {
                let x = goal.minX + goal.width * CGFloat(i) / 12
                let d = hypot(x - target.x, y - target.y)
                net.addLine(to: CGPoint(x: x, y: y + CGFloat(ripple) * max(0, 1 - d / 130)))
            }
        }
        gc.stroke(net, with: .color(.white.opacity(0.35)), lineWidth: 1)
        // Poteaux et barre
        var frame = Path()
        frame.move(to: CGPoint(x: goal.minX, y: goal.maxY)); frame.addLine(to: CGPoint(x: goal.minX, y: goal.minY))
        frame.addLine(to: CGPoint(x: goal.maxX, y: goal.minY)); frame.addLine(to: CGPoint(x: goal.maxX, y: goal.maxY))
        gc.stroke(frame, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        // Ligne de but
        gc.fill(Path(CGRect(x: goal.minX - 10, y: goal.maxY, width: goal.width + 20, height: 3)), with: .color(.white.opacity(0.5)))

        // Ballon : part du bas, grossit en s'éloignant, entre dans le filet.
        let flight = min(1, t / 0.95)
        let e = 1 - pow(1 - flight, 3)
        let start = CGPoint(x: w * 0.2, y: h * 0.98)
        let end = CGPoint(x: target.x, y: target.y)
        let bx = start.x + (end.x - start.x) * e
        let by = start.y + (end.y - start.y) * e - sin(flight * .pi) * h * 0.12
        let r = 15 - 5 * e
        // Traînée
        for k in 1...5 {
            let ke = max(0, e - Double(k) * 0.05)
            let tx = start.x + (end.x - start.x) * ke
            let ty = start.y + (end.y - start.y) * ke - sin(ke / max(e, 0.01) * flight * .pi) * h * 0.12
            gc.fill(Path(ellipseIn: CGRect(x: tx - r * 0.6, y: ty - r * 0.6, width: r * 1.2, height: r * 1.2)), with: .color(.white.opacity(0.14 - Double(k) * 0.02)))
        }
        gc.fill(Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)), with: .color(.white))
        gc.stroke(Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)), with: .color(.black.opacity(0.6)), lineWidth: 1.5)
        gc.fill(Path(ellipseIn: CGRect(x: bx - r * 0.38, y: by - r * 0.38, width: r * 0.76, height: r * 0.76)), with: .color(.black.opacity(0.75)))

        // Confettis
        if impact > 0 {
            let colors: [Color] = [Theme.accent, Theme.turquoise, .white, tint]
            for i in 0..<80 {
                let seed = Double(i) * 12.9898
                let ang = (sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1) * .pi * 2
                let speed = 70 + abs((sin(seed * 1.7) * 9631.1).truncatingRemainder(dividingBy: 1)) * 170
                let dt = t - 0.9
                let x = target.x + cos(ang) * speed * dt
                let y = target.y + sin(ang) * speed * dt + 90 * dt * dt
                let alpha = max(0, 1 - dt / 1.5)
                gc.fill(Path(CGRect(x: x, y: y, width: 10, height: 6)), with: .color(colors[i % colors.count].opacity(alpha)))
            }
        }
    }
}
