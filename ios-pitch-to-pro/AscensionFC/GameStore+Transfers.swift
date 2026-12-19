import Foundation

// MARK: - Intérêt des clubs, offres, mercato, adaptation

private let allWorldClubs: [WorldClub] = World.divisions.flatMap(\.clubs)

extension GameStore {

    // MARK: Adaptation

    /// Malus temporaire (en points d'attributs) tant que le joueur s'adapte à son nouveau niveau.
    var adaptationPenalty: Int {
        let mx = Double(state.adaptationMax ?? 0)
        return Int((mx * Double(100 - state.adaptationValue) / 100).rounded())
    }

    /// Attributs utilisés en match : les attributs permanents moins le malus d'adaptation.
    var effectiveAttributes: Attributes {
        var a = state.attributes
        let p = adaptationPenalty
        guard p > 0 else { return a }
        for k in Attr.allCases { a[k] = a[k] - p }
        return a
    }

    // MARK: Intérêt des clubs

    private func recentAverageRating() -> Double {
        let r = state.results.filter { $0.absence == nil && $0.minutesPlayed > 0 }.prefix(6)
        guard !r.isEmpty else { return 6 }
        return r.map(\.rating).reduce(0, +) / Double(r.count)
    }

    private func interestTarget(for c: WorldClub, avg: Double, minutes: Bool) -> Int {
        let s = state
        let ovr = Double(s.overall)
        let perf = min(36, max(0, (avg - 5.5) * 18))
        let level = min(26, max(0, 12 + (ovr - Double(c.strength - 8)) * 1.6))
        let prestige = Double(max(0, c.strength - 62)) * 1.5
        var v = perf + level - prestige + Double(s.popularity.total) * 0.15 + Double(s.reputationValue) * 0.1
        if s.age <= 19 { v += 8 } else if s.age <= 22 { v += 5 } else if s.age <= 25 { v += 2 }
        if minutes { v += 5 }
        if c.country == s.homeCountry { v += 5 } else if s.overall < 68 && s.reputationValue < 35 { v -= 12 }
        if s.isAcademy && c.name == s.homeCountry.academyParent { v += 25 }
        let cur = s.club.opponentStrength
        if Double(c.strength) > ovr + 12 || (s.age < 17 && c.strength > cur + 4) { v = min(v, 20) }
        if c.strength < cur && s.coachRelation >= 50 { v -= 15 }
        return Int(min(100, max(0, v)).rounded())
    }

    /// Met à jour l'intérêt de chaque club (±6 par journée vers la cible).
    func updateClubInterest() {
        guard hasPlayer else { return }
        let avg = recentAverageRating()
        let last = state.results.filter { $0.absence == nil }.prefix(3)
        let minutes = !last.isEmpty && last.map(\.minutesPlayed).reduce(0, +) / last.count >= 60
        var d = state.clubInterest ?? [:]
        for c in allWorldClubs {
            if c.name == state.currentClubID { d[c.name] = 0; continue }
            let target = interestTarget(for: c, avg: avg, minutes: minutes)
            let cur = d[c.name] ?? target / 2
            d[c.name] = cur + min(6, max(-6, target - cur))
        }
        state.clubInterest = d
    }

    func interest(of club: String) -> Int { state.clubInterest?[club] ?? 0 }

    static func interestLabel(_ v: Int) -> String { v >= 65 ? "Élevé" : (v >= 40 ? "Moyen" : "Faible") }

    /// Clubs qui te suivent (intérêt ≥ 25), les plus intéressés d'abord, 10 au maximum.
    var interestedClubs: [(club: WorldClub, interest: Int)] {
        let d = state.clubInterest ?? [:]
        return allWorldClubs
            .compactMap { c -> (WorldClub, Int)? in
                guard c.name != state.currentClubID, let v = d[c.name], v >= 25 else { return nil }
                return (c, v)
            }
            .sorted { $0.1 > $1.1 }
            .prefix(10)
            .map { (club: $0.0, interest: $0.1) }
    }

    // MARK: Offres

    private func salary(for c: WorldClub) -> Int {
        let t = World.tier(forStrength: c.strength)
        let minOvr = max(40, c.strength - 3)
        return Int(Double(World.baseSalaries[t]) * (0.9 + 0.01 * Double(max(0, state.overall - minOvr))))
    }

    private func offer(_ c: WorldClub, kind: String, interest: Int, note: String) -> TransferOffer {
        TransferOffer(clubID: c.name, kind: kind, salary: kind == "loan" ? state.monthlySalary : salary(for: c), interest: interest, note: note)
    }

    func generateSeasonOffers() {
        guard state.loanParentID == nil else { state.seasonOffers = []; return }
        let d = state.clubInterest ?? [:]
        var out: [TransferOffer] = []
        let ranked = allWorldClubs.filter { $0.name != state.currentClubID && (d[$0.name] ?? 0) >= 45 }.sorted { (d[$0.name] ?? 0) > (d[$1.name] ?? 0) }
        for c in ranked.prefix(4) {
            let isParent = state.isAcademy && c.name == state.homeCountry.academyParent
            out.append(offer(c, kind: isParent ? "promotion" : "transfer", interest: d[c.name] ?? 0,
                             note: isParent ? "Ton club formateur te propose ton premier contrat pro." : "\(c.division.name) · \(c.country.name)"))
        }
        if out.isEmpty, state.isAcademy, let parent = World.club(state.homeCountry.academyParent) {
            out.append(offer(parent, kind: "promotion", interest: d[parent.name] ?? 45, note: "Ton club formateur te propose ton premier contrat pro."))
        }
        state.seasonOffers = out
    }

    func ensureSeasonOffers() {
        guard hasPlayer, state.seasonFinished, state.seasonOffers == nil else { return }
        updateClubInterest()
        generateSeasonOffers()
        save()
    }

    /// Mercato d'hiver (journées 11 à 13) : une seule fois par saison.
    func ensureWindow() {
        guard hasPlayer, !state.seasonFinished, (10...12).contains(state.matchday), state.windowSeason != state.season else { return }
        if let w = state.windowOffers, !w.isEmpty { return }
        guard state.loanParentID == nil else { state.windowSeason = state.season; return }
        updateClubInterest()
        let d = state.clubInterest ?? [:]
        var perDiv: [String: Int] = [:]
        var out: [TransferOffer] = []
        let curTier = state.clubTier
        let ranked = allWorldClubs.filter { $0.name != state.currentClubID && (d[$0.name] ?? 0) >= 40 }.sorted { (d[$0.name] ?? 0) > (d[$1.name] ?? 0) }
        for c in ranked {
            if out.count >= 5 { break }
            if perDiv[c.divisionID, default: 0] >= 2 { continue }
            perDiv[c.divisionID, default: 0] += 1
            let t = World.tier(forStrength: c.strength)
            let loan = (state.age <= 22 || state.coachRelation < 50) && t <= curTier
            out.append(offer(c, kind: loan ? "loan" : "transfer", interest: d[c.name] ?? 0,
                             note: loan ? "Prêt jusqu'à la fin de la saison pour jouer davantage." : "\(c.division.name) · \(c.country.name)"))
        }
        if out.count < 3 && out.count > 0 { /* peu d'offres : on garde celles qui existent */ }
        if out.isEmpty {
            state.windowSeason = state.season
        } else {
            state.windowOffers = out
        }
    }

    func declineWindow() {
        state.windowOffers = nil
        state.windowSeason = state.season
        save()
    }

    var hasWindowOffers: Bool { !(state.windowOffers ?? []).isEmpty && !state.seasonFinished }

    func acceptOffer(_ o: TransferOffer) {
        let from = state.currentClubID
        let oldStrength = state.club.opponentStrength
        let nc = World.buildClub(id: o.clubID, season: state.season, country: state.homeCountry)
        let midSeason = !state.seasonFinished
        if o.isLoan {
            if state.loanParentID == nil { state.loanParentID = from }
        } else {
            state.loanParentID = nil
            state.monthlySalary = o.salary
        }
        state.clubID = o.clubID
        state.clubTier = nc.tier
        var log = state.transferLog ?? []
        log.insert(TransferRecord(season: state.season, from: from, to: o.clubID, kind: o.kind), at: 0)
        state.transferLog = log
        state.leagueSeasonKey = nil
        state.leagueTeams = nil
        state.leagueStartMatchday = midSeason ? state.matchday : 0
        // Adaptation : plus l'écart de niveau est grand, plus il faut de temps
        let gap = max(0, nc.opponentStrength - oldStrength)
        let foreign = (World.club(o.clubID)?.country ?? state.homeCountry) != (World.club(from)?.country ?? state.homeCountry)
        var mx = 2.0 + Double(gap) * 0.5 + (foreign ? 2 : 0)
        mx = min(8, max(2, mx)) * (midSeason ? 1.5 : 1)
        state.adaptationMax = Int(min(10, mx).rounded())
        state.adaptation = 40
        state.coachRelation = Int.random(in: 42...45)
        state.coachHistory.insert(CoachNote(text: "Nouveau club : le coach doit encore te découvrir", delta: 0, matchday: state.matchday, season: state.season), at: 0)
        state.seasonOffers = nil
        state.windowOffers = nil
        if midSeason { state.windowSeason = state.season }
        state.clubInterest?[from] = 20
        state.clubInterest?[o.clubID] = 0
        let what = o.isLoan ? "Prêt à \(o.clubID)" : "Transfert à \(o.clubID)"
        postNotice(GameNotice(title: what, text: "Nouveau défi : une période d'adaptation t'attend.", symbol: "arrow.left.arrow.right.circle.fill", good: true))
        if midSeason { ensureLeague() }
        checkMilestones()
        save()
    }
}
