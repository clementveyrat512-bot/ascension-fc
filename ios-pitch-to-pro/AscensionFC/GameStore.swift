import Foundation
import Observation

let matchesPerSeason = 20
/// Tirage de Poisson (nombre de buts).
func samplePoisson(_ lambda: Double) -> Int {
    let l = exp(-max(0.05, lambda))
    var k = 0
    var p = 1.0
    repeat {
        k += 1
        p *= Double.random(in: 0...1)
    } while p > l && k < 20
    return k - 1
}

let monthNames = ["Août", "Septembre", "Octobre", "Novembre", "Décembre", "Janvier", "Février", "Mars", "Avril", "Mai"]

@Observable
final class GameStore {
    var state = GameState()
    var hasPlayer = false
    var lastMessage: String?
    var notice: GameNotice?

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("career.json")
    }()

    init() {
        load()
        seedScreenshotDemo()
    }

    // MARK: Persistence

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let s = try? JSONDecoder().decode(GameState.self, from: data) else { return }
        state = s
        // Migration popularité v2 : les carrières sans match repartent de 0
        // (les carrières avancées conservent leurs jauges).
        if s.popV2Done == nil {
            if s.totalMatches == 0 { state.popularity = Popularity() }
            state.popV2Done = true
        }
        hasPlayer = !s.name.isEmpty
        // Migration monde : les anciennes carrières sont des carrières françaises, au même club.
        if hasPlayer && state.clubID == nil {
            state.country = .france
            state.clubID = World.legacyID(tier: s.clubTier, country: .france)
            if state.leagueSeasonKey != nil { state.leagueSeasonKey = currentLeagueKey }
        }
        if hasPlayer {
            ensureLeague() // anciennes sauvegardes : construit le Championnat et rejoue les résultats
            ensureSeasonOffers()
            ensureWindow()
        }
    }

    func save() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func startCareer(name: String, country: Country = .france) {
        var s = GameState()
        s.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Lucas Moreau" : name
        s.country = country
        s.clubID = country.academyName
        s.morale = 70
        s.reputation = 0
        s.adaptation = 100
        s.nextOpponent = pickOpponent(club: s.club)
        s.ratingHistory = [RatingPoint(index: 0, overall: s.overall, label: "Début")]
        state = s
        hasPlayer = true
        ensureLeague()
        save()
    }

    func resetCareer() {
        state = GameState()
        hasPlayer = false
        try? FileManager.default.removeItem(at: fileURL)
    }

    // MARK: Calendar

    var isInteractiveMatch: Bool { state.matchday % 2 == 0 }
    var monthName: String { monthNames[min(state.matchday / 2, monthNames.count - 1)] }
    var matchdayLabel: String { "Journée \(min(state.matchday + 1, matchesPerSeason))/\(matchesPerSeason) · \(monthName)" }
    var seasonLabel: String {
        let start = 2026 + state.season - 1
        return "\(start)/\(String((start + 1) % 100))"
    }

    func pickOpponent(club: Club) -> String { club.opponents.randomElement() ?? "FC Adverse" }

    var opponentStrength: Int {
        state.club.opponentStrength + Int.random(in: -3...4) + (state.season - 1) * 0
    }

    // MARK: Energy

    var isInjured: Bool { state.injury != nil }

    var energyFactor: Double {
        let base = 0.85 + 0.15 * Double(state.energy) / 100
        return isInjured ? base * 0.9 : base
    }

    // MARK: Coach — relation et temps de jeu
    //
    // Ton temps de jeu suit ton % de relation avec le coach :
    // 100 % = tout le match, 75 % ≈ 68 min, 50 % ≈ 45 min, 25 % ≈ 23 min.
    // Relation < 50 % : tu commences sur le banc et tu entres en jeu
    // (au plus tôt à la mi-temps). Relation ≥ 50 % : titulaire, remplacé
    // en fin de match selon ton temps de jeu prévu.

    var coachPct: Int { min(100, max(0, state.coachRelation)) }
    var coachIsSubstitute: Bool { coachPct < 50 }
    var coachPlannedMinutes: Int { Int((Double(coachPct) * 90 / 100).rounded()) }
    /// Minute d'entrée quand on commence sur le banc (jamais avant la mi-temps).
    var coachEntryMinute: Int { coachIsSubstitute ? max(45, 90 - coachPlannedMinutes) : 0 }
    /// Minute de sortie quand on est titulaire (90 = jamais remplacé).
    var coachExitMinute: Int { !coachIsSubstitute ? coachPlannedMinutes : 90 }
    var coachStatusText: String {
        if coachPct >= 100 { return "Titulaire · tu joues tout le match" }
        if coachIsSubstitute { return "Remplaçant · tu entres vers la \(coachEntryMinute)' et tu joues ~\(coachPlannedMinutes) min" }
        return "Titulaire · remplacé vers la \(coachExitMinute)' (~\(coachPlannedMinutes) min jouées)"
    }
    var coachRelationLabel: String {
        switch coachPct {
        case 85...100: "Confiance totale"
        case 65..<85: "Bon rapport"
        case 50..<65: "Rapport correct"
        case 35..<50: "Rapport tendu"
        case 15..<35: "Relation difficile"
        default: "Au bord de la rupture"
        }
    }

    /// Fait bouger la relation avec le coach et garde la trace pour la rubrique Coach.
    func adjustCoach(_ delta: Int, note: String) {
        guard delta != 0 else { return }
        let before = state.coachRelation
        state.coachRelation = clamp(state.coachRelation + delta)
        let real = state.coachRelation - before
        guard real != 0 else { return }
        state.coachHistory.insert(CoachNote(text: note, delta: real, matchday: state.matchday, season: state.season), at: 0)
        if state.coachHistory.count > 15 { state.coachHistory.removeLast(state.coachHistory.count - 15) }
    }

    // MARK: Style de jeu

    var playStyle: PlayStyle { state.currentPlayStyle }

    func setPlayStyle(_ style: PlayStyle) {
        state.playStyle = style
        save()
    }

    // MARK: Blessures

    /// Probabilité de blessure : plus élevée quand on est fatigué, plus faible avec un gros Physique.
    private func injuryChance(base: Double) -> Double {
        let fatigue = Double(100 - state.energy) * 0.0010
        let robustness = Double(state.attributes.physical - 55) * 0.0010
        return min(0.2, max(0.015, base + fatigue - robustness))
    }

    private func makeInjury(cause: String) -> Injury? {
        guard state.injury == nil else { return nil }
        let roll = Double.random(in: 0...1)
        let name: String, severity: String, days: Int, cap: Int
        if roll < 0.55 {
            name = ["Entorse de cheville", "Coup sur la cuisse", "Petite gêne au mollet", "Contusion au genou"].randomElement() ?? "Entorse"
            severity = "Légère"; days = Int.random(in: 1...2); cap = 60
        } else if roll < 0.85 {
            name = ["Élongation à la cuisse", "Entorse du genou", "Tendinite du tendon d'Achille"].randomElement() ?? "Élongation"
            severity = "Moyenne"; days = Int.random(in: 3...5); cap = 45
        } else if roll < 0.97 {
            name = ["Lésion musculaire", "Entorse grave de la cheville", "Fracture de fatigue"].randomElement() ?? "Lésion musculaire"
            severity = "Grave"; days = Int.random(in: 6...10); cap = 30
        } else {
            name = ["Rupture des ligaments croisés", "Fracture du tibia"].randomElement() ?? "Rupture des ligaments croisés"
            severity = "Très grave"; days = Int.random(in: 12...18); cap = 20
        }
        // Un physique solide, un kiné ou un nutritionniste raccourcissent la convalescence.
        var d = days
        let cut = days >= 6 ? 2 : 1
        if state.attributes.physical >= 75 { d -= cut }
        if state.purchasedThisSeason.contains("kine") { d -= cut }
        if state.recoveryBonus > 0 { d -= cut }
        d = max(1, d)
        return Injury(name: name, severity: severity, matchdaysRemaining: d, energyCap: cap, cause: cause, season: state.season, totalMatchdays: d)
    }

    /// Applique une blessure si le tirage réussit. Retourne le texte d'alerte, le cas échéant.
    private func maybeInjure(cause: String, baseChance: Double) -> String? {
        guard state.injury == nil, Double.random(in: 0...1) < injuryChance(base: baseChance), let inj = makeInjury(cause: cause) else { return nil }
        state.injury = inj
        state.energy = min(state.energy, inj.energyCap)
        addMilestone("firstInjury", "Première blessure", "\(inj.name) · \(inj.severity.lowercased())")
        postNotice(GameNotice(title: "Blessure : \(inj.name)", text: "Indisponible \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "") (\(inj.severity.lowercased())).", symbol: "cross.case.fill", good: false))
        return "🚑 Blessure \(cause) : \(inj.name) (\(inj.severity.lowercased())). Tu seras indisponible \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "")."
    }

    func postNotice(_ n: GameNotice) { notice = n }

    /// Raison d'absence pour le prochain match (blessure ou suspension), nil si le joueur peut jouer.
    var absenceReason: String? {
        if state.injury != nil { return "Blessé" }
        if state.isSuspended { return "Suspendu" }
        return nil
    }

    /// Match joué sans toi (blessure / suspension) : l'équipe joue, tu regardes.
    func playAbsentMatch() -> MatchResult {
        let s = state
        let diff = Double(s.club.opponentStrength - opponentStrength)
        let gf = min(5, samplePoisson(1.15 + diff * 0.05))
        let ga = min(5, samplePoisson(1.0 - diff * 0.05))
        var hl: [String] = []
        for _ in 0..<gf { hl.append("\(Int.random(in: 3...89))' But de ton équipe") }
        for _ in 0..<ga { hl.append("\(Int.random(in: 3...89))' But de \(s.nextOpponent)") }
        hl.sort { (Int($0.split(separator: "'").first ?? "0") ?? 0) < (Int($1.split(separator: "'").first ?? "0") ?? 0) }
        var r = MatchResult(season: s.season, matchday: s.matchday, opponent: s.nextOpponent, goalsFor: gf, goalsAgainst: ga, playerGoals: 0, assists: 0, rating: 0, interactive: isInteractiveMatch, highlights: hl)
        r.absence = absenceReason ?? "Blessé"
        return r
    }

    // MARK: Training

    static let trainingCost = 25
    static let maxSessions = 2

    var canTrain: Bool { !isInjured && state.energy >= Self.trainingCost && state.sessionsThisMatchday < Self.maxSessions && !state.seasonFinished }

    @discardableResult
    func train(_ attr: Attr) -> Double {
        guard canTrain else { return 0 }
        let gain = addProgress(attr, Double.random(in: 0.7...1.3) * (0.7 + 0.3 * energyFactor))
        state.energy -= Self.trainingCost
        state.sessionsThisMatchday += 1
        if let alert = maybeInjure(cause: "à l'entraînement", baseChance: 0.1) {
            lastMessage = alert
            addBuzz("Blessure à l'entraînement", -2)
            state.popularity.fans = clamp(state.popularity.fans - 1)
        }
        save()
        return gain
    }

    func addProgress(_ attr: Attr, _ amount: Double) -> Double {
        let current = state.attributes[attr]
        // Progression ralentie : plus on est fort, plus chaque point coûte cher.
        let damping = max(0.15, 1.2 - Double(current - 50) / 45)
        let gain = amount * 0.25 * damping
        var p = (state.progress[attr.rawValue] ?? 0) + gain
        while p >= 1 {
            p -= 1
            state.attributes[attr] += 1
            lastMessage = "\(attr.label) +1 !"
        }
        state.progress[attr.rawValue] = p
        return gain
    }

    func progress(_ attr: Attr) -> Double { state.progress[attr.rawValue] ?? 0 }

    // MARK: Popularity actions

    func doInterview() {
        guard !state.interviewDone, state.energy >= 5 else { return }
        state.interviewDone = true
        state.energy -= 5
        state.popularity.media = min(100, state.popularity.media + 3)
        addBuzz("Interview média", 3)
        save()
    }

    func doSocialPost() {
        guard !state.socialDone else { return }
        state.socialDone = true
        state.popularity.social = min(100, state.popularity.social + 3)
        addBuzz("Publication sur les réseaux", 2)
        save()
    }

    func addBuzz(_ title: String, _ delta: Int) {
        state.buzz.insert(BuzzItem(title: title, delta: delta, matchday: state.matchday, season: state.season), at: 0)
        if state.buzz.count > 20 { state.buzz.removeLast() }
    }

    // MARK: Match result

    func apply(_ result: MatchResult) {
        if result.absence != nil { applyAbsence(result); return }
        var r = result
        var s = state

        // Popularité d'un match : uniquement si la note dépasse 8,0.
        var gain = 0
        if result.rating > 8 {
            s.popularity.media = clamp(s.popularity.media + 1)
            s.popularity.social = clamp(s.popularity.social + 1)
            s.popularity.fans = clamp(s.popularity.fans + 1)
            gain = 1
        }
        r.popularityGain = gain
        if result.rating >= 8 {
            adjustCoach(2, note: "Gros match contre \(result.opponent) (note \(String(format: "%.1f", result.rating)))")
        } else if result.rating <= 5 {
            adjustCoach(-2, note: "Match difficile contre \(result.opponent) (note \(String(format: "%.1f", result.rating)))")
        }
        if result.playerGoals >= 2 {
            s.buzz.insert(BuzzItem(title: "\(result.playerGoals == 2 ? "Doublé" : "Triplé") contre \(result.opponent)", delta: gain, matchday: s.matchday, season: s.season), at: 0)
        } else if result.playerGoals == 1 {
            s.buzz.insert(BuzzItem(title: "But contre \(result.opponent)", delta: gain, matchday: s.matchday, season: s.season), at: 0)
        } else if result.rating >= 7.5 {
            s.buzz.insert(BuzzItem(title: "Grosse performance contre \(result.opponent)", delta: gain, matchday: s.matchday, season: s.season), at: 0)
        }

        // Discipline : cartons et suspensions
        let y = result.yellowCards ?? 0
        var susNote: String? = nil
        s.totalYellows = (s.totalYellows ?? 0) + y
        if result.redCard == true {
            s.totalReds = (s.totalReds ?? 0) + 1
            let games = y >= 2 ? 1 : 2
            s.suspendedMatches = (s.suspendedMatches ?? 0) + games
            s.suspensionReason = y >= 2 ? "Double carton jaune" : "Carton rouge"
            susNote = "Expulsé : \(games) match\(games > 1 ? "s" : "") de suspension."
            s.buzz.insert(BuzzItem(title: "Expulsion contre \(result.opponent)", delta: -2, matchday: s.matchday, season: s.season), at: 0)
            s.popularity.fans = clamp(s.popularity.fans - 1)
        } else if y > 0 {
            s.yellowsSeason = (s.yellowsSeason ?? 0) + y
            let th = s.clubCountry.yellowThreshold
            if (s.yellowsSeason ?? 0) >= th {
                s.yellowsSeason = 0
                s.suspendedMatches = (s.suspendedMatches ?? 0) + 1
                s.suspensionReason = "Cumul de cartons jaunes"
                susNote = "Cumul de \(th) cartons jaunes : 1 match de suspension."
            }
        }
        r.suspensionNote = susNote
        if s.isSuspended, let reason = s.suspensionReason, susNote != nil {
            postNotice(GameNotice(title: "Suspendu", text: "\(reason) : tu manques les \(s.suspendedMatches ?? 1) prochain\((s.suspendedMatches ?? 1) > 1 ? "s" : "") match\((s.suspendedMatches ?? 1) > 1 ? "s" : "").", symbol: "rectangle.fill", good: false))
        }

        // Blessure pendant le match (la sortie est annotée dans le résumé)
        var gotInjured = false
        if s.injury == nil, r.minutesPlayed > 0, Double.random(in: 0...1) < injuryChance(base: 0.06) {
            state = s
            if let inj = makeInjury(cause: "en match") {
                s.injury = inj
                gotInjured = true
                if r.minutesPlayed > 15 {
                    let exit = Int.random(in: 10...(r.minutesPlayed - 1))
                    r.minutesPlayed = exit
                    r.injuryNote = "Sorti sur blessure à la \(exit)' : \(inj.name) (\(inj.severity.lowercased())). Indisponible \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "")."
                } else {
                    r.injuryNote = "Blessure \(inj.cause) : \(inj.name) (\(inj.severity.lowercased())). Indisponible \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "")."
                }
                s.buzz.insert(BuzzItem(title: "Blessure contre \(result.opponent)", delta: -2, matchday: s.matchday, season: s.season), at: 0)
                postNotice(GameNotice(title: "Blessure : \(inj.name)", text: "Indisponible \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "") (\(inj.severity.lowercased())).", symbol: "cross.case.fill", good: false))
            }
        }
        if s.buzz.count > 20 { s.buzz.removeLast(s.buzz.count - 20) }

        s.totalGoals += result.playerGoals
        s.totalAssists += result.assists
        s.totalMatches += 1
        s.results.insert(r, at: 0)
        if s.results.count > 60 { s.results.removeLast() }
        state = s
        if gotInjured, let inj = state.injury {
            addMilestone("firstInjury", "Première blessure", "\(inj.name) · \(inj.severity.lowercased())")
        }

        // Progression par le jeu : proportionnelle aux minutes jouées et au niveau du club
        let k = min(1, Double(r.minutesPlayed) / 90) * (0.8 + 0.07 * Double(state.clubTier))
        if result.playerGoals > 0 { _ = addProgress(.shot, 0.5 * Double(result.playerGoals) * k) }
        if result.assists > 0 { _ = addProgress(.pass, 0.5 * Double(result.assists) * k) }
        if result.rating >= 7 { _ = addProgress(.speed, 0.3 * k) }
        _ = addProgress(.physical, 0.25 * k)
        if result.interactive { _ = addProgress(Attr.allCases.randomElement() ?? .pass, 0.4 * k) }

        // Moral et réputation
        var mo = 0
        if result.rating >= 7 { mo += 3 } else if result.rating <= 5 { mo -= 3 }
        if result.goalsFor > result.goalsAgainst { mo += 2 } else if result.goalsFor < result.goalsAgainst { mo -= 2 }
        state.morale = min(100, max(0, state.moraleValue + mo))
        if result.rating >= 8 { state.reputation = min(100, state.reputationValue + 1) }

        recordLeagueMatch(r)
        advanceCalendar(gotInjured: gotInjured, absent: false)
    }

    /// Match joué sans toi (blessure ou suspension).
    private func applyAbsence(_ r: MatchResult) {
        state.results.insert(r, at: 0)
        if state.results.count > 60 { state.results.removeLast() }
        state.matchesMissed = (state.matchesMissed ?? 0) + 1
        state.morale = min(100, max(0, state.moraleValue - 1))
        recordLeagueMatch(r)
        advanceCalendar(gotInjured: false, absent: true)
    }

    /// Avance d'une journée : énergie, convalescence, suspension, moral, salaire, fin de saison.
    private func advanceCalendar(gotInjured: Bool, absent: Bool) {
        state.matchday += 1
        state.sessionsThisMatchday = 0
        state.interviewDone = false
        state.socialDone = false
        if gotInjured {
            if let cap = state.injury?.energyCap { state.energy = min(state.energy, cap) }
        } else if var inj = state.injury {
            inj.matchdaysRemaining -= 1
            state.energy = min(inj.energyCap, state.energy + 20 + state.recoveryBonus)
            if inj.matchdaysRemaining <= 0 {
                state.injury = nil
                state.energy = min(100, state.energy + 15)
                addMilestone("firstReturn", "De retour sur les terrains", "Blessure soignée, tu retrouves l'entraînement")
                postNotice(GameNotice(title: "De retour !", text: "\(inj.name) : tu es rétabli et peux rejouer.", symbol: "heart.fill", good: true))
            } else {
                state.injury = inj
            }
        } else {
            state.energy = min(100, state.energy + 40 + state.recoveryBonus)
        }
        if absent, (state.suspendedMatches ?? 0) > 0 {
            state.suspendedMatches = (state.suspendedMatches ?? 1) - 1
            if (state.suspendedMatches ?? 0) <= 0 {
                state.suspendedMatches = 0
                state.suspensionReason = nil
                postNotice(GameNotice(title: "Fin de suspension", text: "Tu es de nouveau disponible pour le prochain match.", symbol: "checkmark.circle.fill", good: true))
            }
        }
        if state.adaptationValue < 100 { state.adaptation = min(100, state.adaptationValue + 8) }
        state.popularity.media = clamp(state.popularity.media - 1)
        state.popularity.social = clamp(state.popularity.social - 1)

        if state.matchday % 2 == 0 {
            let month = monthNames[min(state.matchday / 2 - 1, monthNames.count - 1)]
            payMonth(label: "Salaire de \(month)")
        }

        state.ratingHistory.append(RatingPoint(index: state.ratingHistory.count, overall: state.overall, label: "S\(state.season) J\(state.matchday)"))
        checkMilestones()
        updateClubInterest()

        if state.matchday >= matchesPerSeason {
            state.seasonFinished = true
            generateSeasonOffers()
        } else {
            state.nextOpponent = leagueScheduleOpponent(for: state.matchday) ?? pickOpponent(club: state.club)
            ensureWindow()
        }
        save()
    }

    private func payMonth(label: String) {
        state.cash += state.monthlySalary
        state.seasonEarnings += state.monthlySalary
        state.salaryHistory.insert(SalaryEntry(label: label, amount: state.monthlySalary), at: 0)
        if state.salaryHistory.count > 24 { state.salaryHistory.removeLast() }
    }

    func clamp(_ v: Int) -> Int { min(100, max(0, v)) }

    // MARK: Milestones

    private func addMilestone(_ id: String, _ title: String, _ detail: String) {
        guard !state.milestones.contains(where: { $0.id == id }) else { return }
        state.milestones.insert(Milestone(id: id, title: title, detail: detail, season: state.season, age: state.age), at: 0)
    }

    func checkMilestones() {
        if state.totalGoals >= 1 { addMilestone("firstGoal", "Premier but", "Ton premier but en carrière") }
        if state.totalAssists >= 1 { addMilestone("firstAssist", "Première passe décisive", "Tu fais briller un coéquipier") }
        if state.totalGoals >= 10 { addMilestone("goals10", "10 buts en carrière", "Le compteur s'affole") }
        if state.overall >= 70 { addMilestone("ovr70", "Note de 70", "Tu passes un cap") }
        if state.overall >= 80 { addMilestone("ovr80", "Note de 80", "Niveau élite") }
        if state.overall >= 90 { addMilestone("ovr90", "Note de 90", "Légende en devenir") }
        if state.popularity.total >= 70 { addMilestone("pop70", "Révélation médiatique", "Toute la presse parle de toi") }
        if !state.isAcademy { addMilestone("pro", "Signature pro", "Tu signes à \(state.club.name)") }
        if state.currentClubID == "Real Madrid" { addMilestone("real", "Le rêve madrilène", "Tu portes le maillot du Real Madrid") }
    }

    // MARK: Season end

    func price(_ inv: Investment) -> Int { inv.price(tier: state.clubTier) }

    func canBuy(_ inv: Investment) -> Bool {
        !state.purchasedThisSeason.contains(inv.id) && state.cash >= price(inv)
    }

    func buy(_ inv: Investment) {
        guard canBuy(inv) else { return }
        state.cash -= price(inv)
        state.purchasedThisSeason.append(inv.id)
        switch inv.effect {
        case .attribute(let a, let n): state.attributes[a] += n
        case .media(let n): state.popularity.media = clamp(state.popularity.media + n)
        case .recovery(let n): state.recoveryBonus += n
        }
        save()
    }

    func startNextSeason() {
        payMonth(label: "Prime d'été (2 mois)")
        state.cash += state.monthlySalary
        state.seasonEarnings += state.monthlySalary

        state.season += 1
        state.age += 1
        state.matchday = 0
        state.seasonFinished = false
        state.sessionsThisMatchday = 0
        // Retour de prêt : on retrouve le club d'origine
        if let parent = state.loanParentID {
            let from = state.currentClubID
            state.loanParentID = nil
            state.clubID = parent
            state.clubTier = World.buildClub(id: parent, season: state.season, country: state.homeCountry).tier
            state.leagueSeasonKey = nil
            state.leagueTeams = nil
            state.adaptation = 60
            state.adaptationMax = nil
            var log = state.transferLog ?? []
            log.insert(TransferRecord(season: state.season, from: from, to: parent, kind: "loanReturn"), at: 0)
            state.transferLog = log
            postNotice(GameNotice(title: "Fin du prêt", text: "Tu retournes à \(parent).", symbol: "arrow.uturn.backward.circle.fill", good: true))
        }
        state.leagueStartMatchday = 0
        state.energy = 100
        // Repos estival : 8 journées de convalescence en moins
        if var inj = state.injury {
            inj.matchdaysRemaining -= 8
            if inj.matchdaysRemaining <= 0 {
                state.injury = nil
                postNotice(GameNotice(title: "De retour !", text: "\(inj.name) : soigné pendant l'été.", symbol: "heart.fill", good: true))
            } else {
                state.injury = inj
                state.energy = min(100, inj.energyCap)
            }
        }
        state.yellowsSeason = 0
        state.seasonOffers = nil
        state.windowOffers = nil
        state.purchasedThisSeason = []
        state.seasonEarnings = 0
        state.monthlySalary = Int(Double(state.monthlySalary) * 1.06)
        ensureLeague()
        if state.age <= 21 {
            for a in Attr.allCases { _ = addProgress(a, 2.0) }
        }
        state.ratingHistory.append(RatingPoint(index: state.ratingHistory.count, overall: state.overall, label: "Saison \(state.season)"))
        checkMilestones()
        updateClubInterest()
        save()
    }

    var seasonResults: [MatchResult] { state.results.filter { $0.season == state.season && $0.absence == nil } }
    var seasonAllResults: [MatchResult] { state.results.filter { $0.season == state.season } }

    var seasonRecord: (w: Int, d: Int, l: Int) {
        let r = seasonAllResults
        return (r.filter { $0.goalsFor > $0.goalsAgainst }.count,
                r.filter { $0.goalsFor == $0.goalsAgainst }.count,
                r.filter { $0.goalsFor < $0.goalsAgainst }.count)
    }

    var averageRating: Double {
        let r = seasonResults
        guard !r.isEmpty else { return 0 }
        return r.map(\.rating).reduce(0, +) / Double(r.count)
    }
}
