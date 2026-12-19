import Foundation

// MARK: - Championnat
//
// Ligue de 10 équipes par niveau : ton club + les 9 adversaires du niveau.
// Le calendrier de tes 20 journées est généré en début de saison et persisté.
// Dès que tu joues ton match, les 4 autres matchs de la journée sont simulés
// (buteurs et passeurs attribués dans des pools de joueurs par équipe), ce qui
// alimente le classement, les meilleurs buteurs et les meilleurs passeurs.

/// Un match passé d'une équipe de la ligue, vu de son côté (pour l'analyse adverse).
nonisolated struct OpponentMatchLine: Sendable {
    let matchday: Int
    let opponent: String
    let goalsFor: Int
    let goalsAgainst: Int
    let isHome: Bool
    var outcome: String { goalsFor > goalsAgainst ? "V" : (goalsFor == goalsAgainst ? "N" : "D") }
    var points: Int { goalsFor > goalsAgainst ? 3 : (goalsFor == goalsAgainst ? 1 : 0) }
}

extension GameStore {

    var currentLeagueKey: Int { World.opponentSeed(state.currentClubID, state.season) }

    var leagueName: String { state.club.league }

    /// Hash déterministe d'un nom d'équipe (pas de dépassement : arithmétique &-wrapped).
    private func teamHash(_ team: String) -> Int {
        var h = 7
        for s in team.unicodeScalars { h = h &* 31 &+ Int(s.value) }
        return ((h % 100000) + 100000) % 100000
    }

    /// Force d'une équipe de la ligue, déterministe autour de la force du niveau.
    func leagueStrength(_ team: String) -> Int {
        if let s = World.strength(of: team) { return s }
        let base = state.club.opponentStrength
        return base + (teamHash(team) % 13) - 6
    }

    /// Trois joueurs offensifs déterministes par équipe (buteurs simulés).
    func leaguePlayers(for team: String) -> [String] {
        let c = World.club(team)?.country ?? state.clubCountry
        let firsts = c.firstNames
        let lasts = c.lastNames
        let h = teamHash(team)
        var out: [String] = []
        for i in 0..<3 {
            let fn = firsts[(h + i * 7) % firsts.count]
            let ln = lasts[(h / 3 + i * 11) % lasts.count]
            out.append("\(fn) \(ln)")
        }
        return out
    }

    private func weightedPick(_ pool: [String]) -> String? {
        guard !pool.isEmpty else { return nil }
        let r = Double.random(in: 0...1)
        let idx = r < 0.5 ? 0 : (r < 0.8 ? 1 : 2)
        return pool[min(idx, pool.count - 1)]
    }

    private func poisson(_ lambda: Double) -> Int { samplePoisson(lambda) }

    /// Adversaire prévu à la journée donnée (0-based) dans le calendrier persisté.
    func leagueScheduleOpponent(for matchday: Int) -> String? {
        guard let s = state.leagueSchedule, matchday >= 0, matchday < s.count else { return nil }
        return s[matchday]
    }

    /// Les 4 autres matchs de la journée : les 8 équipes restantes, appariées
    /// par une rotation déterministe selon le numéro de journée.
    func leagueOtherPairings(matchday: Int, opponent: String? = nil) -> [(home: String, away: String)] {
        let teams = state.leagueTeams ?? ([state.club.name] + state.club.opponents)
        let opp = opponent ?? leagueScheduleOpponent(for: matchday) ?? ""
        let remaining = teams.filter { $0 != state.club.name && $0 != opp }
        guard remaining.count >= 2 else { return [] }
        let rot = ((matchday % remaining.count) + remaining.count) % remaining.count
        let rotated = Array(remaining[rot...]) + Array(remaining[..<rot])
        var pairs: [(home: String, away: String)] = []
        var i = 0
        while i + 1 < rotated.count {
            pairs.append((rotated[i], rotated[i + 1]))
            i += 2
        }
        return pairs
    }

    /// Construit le championnat de la saison si besoin (nouvelle partie, nouvelle
    /// saison, ou migration d'une ancienne sauvegarde par rejeu des résultats).
    func ensureLeague() {
        guard hasPlayer, !state.seasonFinished else { return }
        guard state.leagueSeasonKey != currentLeagueKey else { return }

        let fresh = state.freshClub
        let opponents = fresh.opponents
        var teams: [String] = []
        for t in [fresh.name] + opponents where !teams.contains(t) { teams.append(t) }
        guard teams.count >= 2 else { return }

        var schedule = opponents + opponents
        while schedule.count < matchesPerSeason { schedule.append(opponents.randomElement() ?? opponents[0]) }
        schedule.shuffle()

        state.leagueSeasonKey = currentLeagueKey
        state.leagueTeams = teams
        state.leagueSchedule = Array(schedule.prefix(matchesPerSeason))
        state.leagueStanding = teams.map { LeagueTeamRecord(team: $0) }
        state.leaguePlayerStats = [LeaguePlayerStat(name: state.name, team: state.club.name)]
        state.leagueOtherResults = []
        if let first = state.leagueSchedule?.first { state.nextOpponent = first }

        // Migration : rejoue les matchs déjà joués cette saison.
        let startDay = state.leagueStartMatchday ?? 0
        let played = state.results.filter { $0.season == state.season && $0.matchday >= startDay }.sorted { $0.matchday < $1.matchday }
        for r in played { recordLeagueMatch(r) }
        if let opp = leagueScheduleOpponent(for: state.matchday) { state.nextOpponent = opp }
        save()
    }

    private func recordStanding(home: String, away: String, homeGoals: Int, awayGoals: Int) {
        guard var rows = state.leagueStanding else { return }
        func applyRow(_ team: String, gf: Int, ga: Int) {
            guard let i = rows.firstIndex(where: { $0.team == team }) else { return }
            rows[i].played += 1
            rows[i].goalsFor += gf
            rows[i].goalsAgainst += ga
            if gf > ga { rows[i].won += 1 } else if gf == ga { rows[i].drawn += 1 } else { rows[i].lost += 1 }
        }
        applyRow(home, gf: homeGoals, ga: awayGoals)
        applyRow(away, gf: awayGoals, ga: homeGoals)
        state.leagueStanding = rows
    }

    private func addLeagueStat(name: String, team: String, goals: Int = 0, assists: Int = 0) {
        guard !name.isEmpty else { return }
        var stats = state.leaguePlayerStats ?? []
        if let i = stats.firstIndex(where: { $0.name == name && $0.team == team }) {
            stats[i].goals += goals
            stats[i].assists += assists
        } else {
            stats.append(LeaguePlayerStat(name: name, team: team, goals: goals, assists: assists))
        }
        state.leaguePlayerStats = stats
    }

    /// Attribue les buts (et la plupart des passes) d'une équipe à son pool.
    private func attributeGoals(team: String, goals: Int, pool: [String]) {
        guard goals > 0, !pool.isEmpty else { return }
        for _ in 0..<goals {
            guard let scorer = weightedPick(pool) else { return }
            addLeagueStat(name: scorer, team: team, goals: 1)
            if Double.random(in: 0...1) < 0.7 {
                let others = pool.filter { $0 != scorer }
                if let passer = others.randomElement() {
                    addLeagueStat(name: passer, team: team, assists: 1)
                }
            }
        }
    }

    /// Enregistre le match du joueur dans le championnat et simule les 4 autres
    /// matchs de la journée. Appelé par `apply(_:)` avant l'avance du calendrier.
    func recordLeagueMatch(_ result: MatchResult) {
        ensureLeague()
        guard state.leagueSeasonKey == currentLeagueKey else { return }
        // Déjà enregistré (rejeu de migration ou double appel) ?
        if (state.leagueOtherResults ?? []).contains(where: { $0.matchday == result.matchday }) { return }

        let clubName = state.club.name
        recordStanding(home: clubName, away: result.opponent, homeGoals: result.goalsFor, awayGoals: result.goalsAgainst)

        // Toi
        addLeagueStat(name: state.name, team: clubName, goals: result.playerGoals, assists: result.assists)
        // Tes coéquipiers pour les buts d'équipe non marqués par toi
        let mates = leaguePlayers(for: clubName).filter { $0 != state.name }
        attributeGoals(team: clubName, goals: max(0, result.goalsFor - result.playerGoals), pool: mates)
        // L'adversaire
        attributeGoals(team: result.opponent, goals: result.goalsAgainst, pool: leaguePlayers(for: result.opponent))

        // Les autres matchs de la journée
        for pair in leagueOtherPairings(matchday: result.matchday, opponent: result.opponent) {
            let diff = leagueStrength(pair.home) - leagueStrength(pair.away)
            let lambdaHome = max(0.25, 1.3 + Double(diff) * 0.04)
            let lambdaAway = max(0.25, 1.05 - Double(diff) * 0.04)
            let hg = poisson(lambdaHome)
            let ag = poisson(lambdaAway)
            recordStanding(home: pair.home, away: pair.away, homeGoals: hg, awayGoals: ag)
            attributeGoals(team: pair.home, goals: hg, pool: leaguePlayers(for: pair.home))
            attributeGoals(team: pair.away, goals: ag, pool: leaguePlayers(for: pair.away))
            var others = state.leagueOtherResults ?? []
            others.append(LeagueMatchRecord(matchday: result.matchday, home: pair.home, away: pair.away, homeGoals: hg, awayGoals: ag))
            state.leagueOtherResults = others
        }
    }

    // MARK: Accesseurs pour l'affichage

    var leagueTableSorted: [LeagueTeamRecord] {
        (state.leagueStanding ?? []).sorted {
            if $0.points != $1.points { return $0.points > $1.points }
            if $0.goalDifference != $1.goalDifference { return $0.goalDifference > $1.goalDifference }
            if $0.goalsFor != $1.goalsFor { return $0.goalsFor > $1.goalsFor }
            return $0.team < $1.team
        }
    }

    var leagueScorersSorted: [LeaguePlayerStat] {
        (state.leaguePlayerStats ?? []).sorted {
            if $0.goals != $1.goals { return $0.goals > $1.goals }
            if $0.assists != $1.assists { return $0.assists > $1.assists }
            return $0.name < $1.name
        }
    }

    var leagueAssistersSorted: [LeaguePlayerStat] {
        (state.leaguePlayerStats ?? []).sorted {
            if $0.assists != $1.assists { return $0.assists > $1.assists }
            if $0.goals != $1.goals { return $0.goals > $1.goals }
            return $0.name < $1.name
        }
    }

    var userLeaguePosition: Int? {
        let table = leagueTableSorted
        guard let i = table.firstIndex(where: { $0.team == state.club.name }) else { return nil }
        return i + 1
    }

    // MARK: Analyse de l'adversaire (page Match)

    /// Fiche classement de l'adversaire dans la saison en cours.
    func opponentRecord(for team: String) -> LeagueTeamRecord? {
        (state.leagueStanding ?? []).first { $0.team == team }
    }

    /// Position de l'adversaire au classement (1 = premier).
    func opponentLeaguePosition(for team: String) -> Int? {
        let table = leagueTableSorted
        guard let i = table.firstIndex(where: { $0.team == team }) else { return nil }
        return i + 1
    }

    /// Tous les matchs déjà joués de l'équipe cette saison, du plus ancien au plus récent.
    func opponentSeasonLines(for team: String) -> [OpponentMatchLine] {
        var lines: [OpponentMatchLine] = []
        for o in state.leagueOtherResults ?? [] where o.matchday < state.matchday {
            if o.home == team {
                lines.append(OpponentMatchLine(matchday: o.matchday, opponent: o.away, goalsFor: o.homeGoals, goalsAgainst: o.awayGoals, isHome: true))
            } else if o.away == team {
                lines.append(OpponentMatchLine(matchday: o.matchday, opponent: o.home, goalsFor: o.awayGoals, goalsAgainst: o.homeGoals, isHome: false))
            }
        }
        // Les duels contre toi ne sont pas dans les « autres résultats » : ils sont dans tes résultats.
        for r in state.results where r.season == state.season && r.opponent == team && r.matchday < state.matchday {
            lines.append(OpponentMatchLine(matchday: r.matchday, opponent: state.club.name, goalsFor: r.goalsAgainst, goalsAgainst: r.goalsFor, isHome: false))
        }
        return lines.sorted { $0.matchday < $1.matchday }
    }

    /// Les derniers matchs de l'équipe (plus récent en premier).
    func opponentLastResults(for team: String, limit: Int = 5) -> [OpponentMatchLine] {
        Array(opponentSeasonLines(for: team).suffix(limit).reversed())
    }

    /// Meilleur buteur de l'adversaire cette saison.
    func opponentTopScorer(for team: String) -> LeaguePlayerStat? {
        (state.leaguePlayerStats ?? [])
            .filter { $0.team == team && $0.goals > 0 }
            .max { $0.goals < $1.goals }
    }

    /// Tactique probable, déterministe par équipe : même lecture avant chaque duel.
    func opponentTacticProfile(for team: String) -> (name: String, detail: String, icon: String) {
        let profiles: [(String, String, String)] = [
            ("Pressing haut et jeu direct", "Ils pressent dès la perte de balle et jouent vite vers l'avant. Prépare-toi à un début de match intense.", "bolt.fill"),
            ("Bloc bas et contre-attaque", "Ils attendent dans leur camp et frappent en transition. Il faudra patienter et ne pas découvrir ton dos.", "shield.fill"),
            ("Possession et passes courtes", "Ils gardent le ballon et font tourner pour ouvrir des brèches. Coupe leurs circuits au milieu.", "arrow.left.arrow.right"),
            ("Attaque rapide sur les ailes", "Leurs danger vient des débordements sur les côtés. Surveille les centres et les retours défensifs.", "wind"),
            ("Jeu physique et coups de pied arrêtés", "Équipe volontaire qui mise sur les duels et les corners. Reste concentré sur les phases arrêtées.", "target"),
            ("Attaque placée patiente", "Ils construisent posément et cherchent la faille dans la surface. Compact défensivement, tu peux les contrer.", "flag.fill"),
        ]
        return profiles[teamHash(team) % profiles.count]
    }

    /// Niveau estimé de l'adversaire par rapport à la moyenne du championnat.
    func opponentStrengthLabel(for team: String) -> String {
        let diff = leagueStrength(team) - state.club.opponentStrength
        if diff >= 4 { return "Cadre du championnat" }
        if diff >= 1 { return "Équipe solide" }
        if diff >= -3 { return "Niveau moyen du championnat" }
        return "À portée, en bas de tableau des forces"
    }

    var userLeagueStat: LeaguePlayerStat? {
        (state.leaguePlayerStats ?? []).first { $0.name == state.name && $0.team == state.club.name }
    }

    /// Adversaire du joueur à une journée : résultat passé, sinon calendrier.
    func leagueOpponent(forMatchday matchday: Int) -> String? {
        if let r = state.results.first(where: { $0.season == state.season && $0.matchday == matchday }) {
            return r.opponent
        }
        return leagueScheduleOpponent(for: matchday)
    }
}
