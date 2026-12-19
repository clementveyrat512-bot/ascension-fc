import Foundation

nonisolated enum Attr: String, Codable, CaseIterable, Sendable {
    case speed, shot, pass, physical

    var label: String {
        switch self {
        case .speed: "Vitesse"
        case .shot: "Tir"
        case .pass: "Passe"
        case .physical: "Physique"
        }
    }

    var icon: String {
        switch self {
        case .speed: "bolt.fill"
        case .shot: "scope"
        case .pass: "arrow.triangle.branch"
        case .physical: "figure.strengthtraining.traditional"
        }
    }
}

nonisolated struct Attributes: Codable, Sendable {
    var speed = 69
    var shot = 62
    var pass = 66
    var physical = 59

    subscript(a: Attr) -> Int {
        get {
            switch a {
            case .speed: speed
            case .shot: shot
            case .pass: pass
            case .physical: physical
            }
        }
        set {
            let v = min(99, max(1, newValue))
            switch a {
            case .speed: speed = v
            case .shot: shot = v
            case .pass: pass = v
            case .physical: physical = v
            }
        }
    }

    var overall: Int { (speed + shot + pass + physical) / 4 }
}

nonisolated struct Club: Codable, Sendable, Identifiable, Hashable {
    var id: String { name }
    let tier: Int
    let name: String
    let league: String
    let minPopularity: Int
    let minOverall: Int
    var minAge: Int = 0
    let baseSalary: Int
    let opponentStrength: Int
    let opponents: [String]

    static let all: [Club] = [
        Club(tier: 0, name: "Académie de Lyon", league: "Championnat U17", minPopularity: 0, minOverall: 0, baseSalary: 2_400, opponentStrength: 58,
             opponents: ["OL U17", "AS Saint-Étienne U17", "Grenoble U17", "Clermont U17", "Dijon U17", "Annecy U17", "AJ Auxerre U17", "Le Havre U17", "Stade Lavallois U17"]),
        Club(tier: 1, name: "FC Annecy", league: "Ligue 2", minPopularity: 10, minOverall: 56, minAge: 17, baseSalary: 3_800, opponentStrength: 61,
             opponents: ["Pau FC", "Rodez AF", "US Quevilly", "Amiens SC", "SC Bastia", "Grenoble Foot", "Guingamp", "Dunkerque", "Troyes"]),
        Club(tier: 2, name: "AJ Auxerre", league: "Ligue 2", minPopularity: 20, minOverall: 62, minAge: 18, baseSalary: 5_500, opponentStrength: 64,
             opponents: ["Paris FC", "Caen", "Laval", "Metz", "Bordeaux", "Red Star", "Martigues", "Clermont Foot", "Ajaccio"]),
        Club(tier: 3, name: "Olympique Lyonnais", league: "Ligue 1", minPopularity: 32, minOverall: 67, minAge: 19, baseSalary: 8_500, opponentStrength: 67,
             opponents: ["FC Nantes", "Stade Rennais", "RC Lens", "LOSC Lille", "Montpellier", "Toulouse FC", "AS Saint-Étienne", "FC Metz", "RC Strasbourg"]),
        Club(tier: 4, name: "AS Monaco", league: "Ligue 1", minPopularity: 50, minOverall: 72, minAge: 20, baseSalary: 28_000, opponentStrength: 72,
             opponents: ["OGC Nice", "Olympique de Marseille", "Stade de Reims", "FC Lorient", "RC Strasbourg", "Brest", "FC Nantes", "LOSC Lille", "Stade Rennais"]),
        Club(tier: 5, name: "Paris Saint-Germain", league: "Ligue 1 · Ligue des champions", minPopularity: 68, minOverall: 78, minAge: 21, baseSalary: 90_000, opponentStrength: 78,
             opponents: ["Bayern Munich", "FC Barcelone", "Arsenal", "Inter Milan", "Olympique de Marseille", "Dortmund", "Real Madrid", "Manchester City", "Liverpool"]),
        Club(tier: 6, name: "Real Madrid", league: "Liga · Ligue des champions", minPopularity: 85, minOverall: 84, minAge: 22, baseSalary: 210_000, opponentStrength: 85,
             opponents: ["FC Barcelone", "Manchester City", "Liverpool", "Atlético Madrid", "Bayern Munich", "Juventus", "Paris Saint-Germain", "Arsenal", "Dortmund"]),
    ]

    static func named(tier: Int) -> Club { all[min(max(tier, 0), all.count - 1)] }

    var priceMultiplier: Double { [1, 1.5, 2.5, 5, 12, 28, 55][min(tier, 6)] }
}

nonisolated struct Popularity: Codable, Sendable {
    // Une carrière commence à 0 : la popularité se gagne par les choix publics
    // de la semaine (shooting, visite à l'hôpital, dédicaces, réseaux…) et les actions publiques.
    var media = 0
    var social = 0
    var fans = 0

    var total: Int { Int((Double(media) * 0.4 + Double(social) * 0.3 + Double(fans) * 0.3).rounded()) }

    var label: String {
        switch total {
        case 0: "Inconnu"
        case ..<12: "Espoir local"
        case ..<28: "Joueur à suivre"
        case ..<50: "Révélation"
        case ..<72: "Star montante"
        default: "Star mondiale"
        }
    }
}

nonisolated struct BuzzItem: Codable, Sendable, Identifiable {
    var id = UUID()
    let title: String
    let delta: Int
    let matchday: Int
    let season: Int
}

nonisolated struct MatchResult: Codable, Sendable, Identifiable {
    var id = UUID()
    let season: Int
    let matchday: Int
    let opponent: String
    let goalsFor: Int
    let goalsAgainst: Int
    let playerGoals: Int
    let assists: Int
    let rating: Double
    let interactive: Bool
    let highlights: [String]
    var popularityGain: Int = 0
    var minutesPlayed: Int = 0
    var injuryNote: String? = nil
    // Optionnels : anciennes sauvegardes
    var yellowCards: Int? = nil
    var redCard: Bool? = nil
    var absence: String? = nil        // "Blessé" / "Suspendu" : match joué sans toi
    var suspensionNote: String? = nil
}

nonisolated struct RatingPoint: Codable, Sendable, Identifiable {
    var id = UUID()
    let index: Int
    let overall: Int
    let label: String
}

nonisolated struct Milestone: Codable, Sendable, Identifiable {
    let id: String
    let title: String
    let detail: String
    let season: Int
    let age: Int
}

/// Trace d'un choix qui a fait bouger la relation avec le coach (rubrique Coach).
nonisolated struct CoachNote: Codable, Sendable, Identifiable {
    var id = UUID()
    let text: String
    let delta: Int
    let matchday: Int
    let season: Int
}

nonisolated struct SalaryEntry: Codable, Sendable, Identifiable {
    var id = UUID()
    let label: String
    let amount: Int
}

/// Effet chiffré d'un choix de semaine, tel qu'affiché dans le récapitulatif.
/// `kind` : speed / shot / pass / physical / energy / media / social / fans / cash.
/// `amount` : delta réel appliqué (points gagnés, % d'énergie, €…).
nonisolated struct WeekEffectRecord: Codable, Sendable, Identifiable {
    var id = UUID()
    let kind: String
    let text: String
    let colorHex: UInt32
    let positive: Bool
    let amount: Int
}

/// Un choix de semaine déjà fait, conservé pour le récapitulatif avant match.
nonisolated struct WeekDecisionRecord: Codable, Sendable, Identifiable {
    var id = UUID()
    let eventID: Int
    let title: String
    let category: String
    let choiceLabel: String
    let choiceSymbol: String
    let result: String
    let effects: [WeekEffectRecord]
}

/// Ligne de classement d'une équipe de la ligue (saison en cours).
nonisolated struct LeagueTeamRecord: Codable, Sendable, Identifiable {
    var id: String { team }
    let team: String
    var played = 0
    var won = 0
    var drawn = 0
    var lost = 0
    var goalsFor = 0
    var goalsAgainst = 0

    var points: Int { won * 3 + drawn }
    var goalDifference: Int { goalsFor - goalsAgainst }
}

/// Statistiques buteur/passeur d'un joueur de la ligue (saison en cours).
nonisolated struct LeaguePlayerStat: Codable, Sendable, Identifiable {
    var id: String { name }
    let name: String
    let team: String
    var goals = 0
    var assists = 0
}

/// Un match de la ligue sans le joueur (résultat simulé).
nonisolated struct LeagueMatchRecord: Codable, Sendable, Identifiable {
    var id = UUID()
    let matchday: Int // 0-based, comme MatchResult.matchday
    let home: String
    let away: String
    let homeGoals: Int
    let awayGoals: Int
}

nonisolated enum InvestmentEffect: Codable, Sendable {
    case attribute(Attr, Int)
    case media(Int)
    case recovery(Int)
}

nonisolated struct Investment: Sendable, Identifiable {
    let id: String
    let name: String
    let detail: String
    let basePrice: Int
    let icon: String
    let effect: InvestmentEffect
    let effectText: String

    static let catalog: [Investment] = [
        Investment(id: "kine", name: "Kiné personnel", detail: "Récupération et prévention des blessures", basePrice: 6_000, icon: "cross.case.fill", effect: .attribute(.physical, 3), effectText: "+3 Physique · blessures plus courtes"),
        Investment(id: "prepa", name: "Préparateur physique", detail: "Séances d'explosivité sur mesure", basePrice: 9_000, icon: "figure.run", effect: .attribute(.speed, 3), effectText: "+3 Vitesse"),
        Investment(id: "coachShot", name: "Coach de tir privé", detail: "Frappes, placement, sang-froid", basePrice: 7_500, icon: "scope", effect: .attribute(.shot, 3), effectText: "+3 Tir"),
        Investment(id: "coachPass", name: "Coach de jeu court", detail: "Vision de jeu et précision", basePrice: 7_500, icon: "arrow.triangle.branch", effect: .attribute(.pass, 3), effectText: "+3 Passe"),
        Investment(id: "agent", name: "Agent média", detail: "Interviews, partenariats, visibilité", basePrice: 5_000, icon: "megaphone.fill", effect: .media(10), effectText: "+10 Médias"),
        Investment(id: "nutrition", name: "Nutritionniste", detail: "Récupération plus rapide chaque journée", basePrice: 3_500, icon: "leaf.fill", effect: .recovery(8), effectText: "+8 énergie / journée"),
    ]

    func price(tier: Int) -> Int {
        Int((Double(basePrice) * Club.named(tier: tier).priceMultiplier / 100).rounded()) * 100
    }
}

nonisolated struct Injury: Codable, Sendable {
    let name: String            // ex. "Élongation"
    let severity: String        // Légère / Moyenne / Grave
    var matchdaysRemaining: Int // journées d'indisponibilité restantes
    let energyCap: Int          // plafond d'énergie pendant la convalescence
    let cause: String           // "en match" / "à l'entraînement"
    let season: Int
    var totalMatchdays: Int? = nil  // durée initiale (barre de guérison)

    var total: Int { max(totalMatchdays ?? matchdaysRemaining, matchdaysRemaining, 1) }
    var recovery: Double { 1 - Double(matchdaysRemaining) / Double(total) }
}

/// Proposition d'un club (fin de saison ou mercato d'hiver).
nonisolated struct TransferOffer: Codable, Sendable, Identifiable, Hashable {
    var id: String { clubID + kind }
    let clubID: String
    let kind: String      // transfer / loan / promotion
    let salary: Int
    let interest: Int
    let note: String
    var isLoan: Bool { kind == "loan" }
}

nonisolated struct TransferRecord: Codable, Sendable, Identifiable {
    var id = UUID()
    let season: Int
    let from: String
    let to: String
    let kind: String
}

/// Bannière in-app (blessure, retour, suspension…).
struct GameNotice: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let text: String
    let symbol: String
    let good: Bool
}

/// Style de jeu choisi avant chaque match : il règle la hauteur du bloc,
/// l'intensité du pressing et la tendance des passes vers l'avant.
nonisolated enum PlayStyle: String, Codable, CaseIterable, Sendable {
    case possession, counter, direct

    var label: String {
        switch self {
        case .possession: "Possession"
        case .counter: "Contre-attaque"
        case .direct: "Jeu direct"
        }
    }

    var icon: String {
        switch self {
        case .possession: "arrow.left.arrow.right.circle.fill"
        case .counter: "bolt.circle.fill"
        case .direct: "arrow.up.circle.fill"
        }
    }

    var detail: String {
        switch self {
        case .possession: "Bloc haut, passes courtes et sûres, pressing à trois."
        case .counter: "Bloc bas, on laisse venir puis on part vite en transition."
        case .direct: "Longs ballons vers les attaquants, jeu rapide vers l'avant."
        }
    }

    var blockLabel: String {
        switch self {
        case .possession: "Bloc haut"
        case .counter: "Bloc bas"
        case .direct: "Bloc médian"
        }
    }

    // Hauteur du bloc (décalage vertical dans le sens de l'attaque)
    var attackPush: CGFloat { switch self { case .possession: 0.065; case .counter: 0.030; case .direct: 0.050 } }
    var defendPush: CGFloat { switch self { case .possession: -0.005; case .counter: -0.080; case .direct: -0.025 } }
    var attackWidth: CGFloat { switch self { case .possession: 1.22; case .counter: 1.05; case .direct: 0.95 } }
    var defendWidth: CGFloat { switch self { case .possession: 1.00; case .counter: 0.78; case .direct: 0.85 } }
    var pressCount: Int { switch self { case .possession: 3; case .counter: 1; case .direct: 2 } }
    var forwardStretch: CGFloat { switch self { case .possession: 0.03; case .counter: 0.15; case .direct: 0.17 } }

    // Passe : poids de l'avancement contre la distance (petites passes en possession, longs ballons en direct)
    var forwardWeight: Double { switch self { case .possession: 1.1; case .counter: 3.4; case .direct: 4.2 } }
    var distancePenalty: Double { switch self { case .possession: 1.9; case .counter: 0.7; case .direct: 0.25 } }
    /// Seuil (après les 15 % de pertes) au-delà duquel le porteur dribble au lieu de passer.
    var passThreshold: Double { switch self { case .possession: 0.88; case .counter: 0.78; case .direct: 0.84 } }
    /// Durée du portage avant la passe : courte en jeu direct, plus posée en possession.
    var carryFactor: Double { switch self { case .possession: 0.9; case .counter: 0.7; case .direct: 0.45 } }
    /// Longueur des courses balle au pied.
    var dribbleAdvance: Double { switch self { case .possession: 0.65; case .counter: 1.3; case .direct: 0.85 } }

    // Match simulé : effet léger sur les buts et tes actions
    var quickAttackFactor: Double { switch self { case .possession: 1.05; case .counter: 1.12; case .direct: 1.08 } }
    var quickDefendFactor: Double { switch self { case .possession: 0.90; case .counter: 1.08; case .direct: 1.02 } }
}

nonisolated struct GameState: Codable, Sendable {
    var name = ""
    var age = 16
    var number = 10
    var clubTier = 0
    var attributes = Attributes()
    var progress: [String: Double] = [:]
    var energy = 100
    var recoveryBonus = 0
    var season = 1
    var matchday = 0          // matchs joués cette saison
    var sessionsThisMatchday = 0
    var interviewDone = false
    var socialDone = false
    var cash = 1_200
    var monthlySalary = 2_400
    var salaryHistory: [SalaryEntry] = []
    var seasonEarnings = 0
    var popularity = Popularity()
    var coachRelation = 65   // % : confiance du coach (0–100)
    var coachHistory: [CoachNote] = []
    var popV2Done: Bool? = nil // migration : popularité repartie de 0 pour les carrières sans match
    var buzz: [BuzzItem] = []
    var results: [MatchResult] = []
    var ratingHistory: [RatingPoint] = []
    var milestones: [Milestone] = []
    var purchasedThisSeason: [String] = []
    var totalGoals = 0
    var totalAssists = 0
    var totalMatches = 0
    var nextOpponent = ""
    var seasonFinished = false
    var pendingOffer: Int? = nil   // tier proposé
    var injury: Injury? = nil      // blessure en cours (optionnel : anciennes sauvegardes)
    var playStyle: PlayStyle? = nil // style de jeu (optionnel : anciennes sauvegardes)
    var eventsWeek: Int? = nil      // semaine (saison*100 + journée) des choix tirés
    var pendingEvents: [Int]? = nil // choix de semaine restants
    var seenEvents: [Int]? = nil    // derniers choix vus (évite les répétitions)
    var eventsTotal: Int? = nil     // nombre de choix de la semaine
    var weekDecisionsKey: Int? = nil // semaine des choix faits (récapitulatif avant match)
    var weekDecisions: [WeekDecisionRecord]? = nil // choix faits cette semaine, dans l'ordre
    // Championnat (optionnels : anciennes sauvegardes)
    var leagueSeasonKey: Int? = nil       // saison*10 + tier du championnat courant
    var leagueTeams: [String]? = nil      // 10 équipes : ton club + 9 adversaires
    var leagueSchedule: [String]? = nil   // adversaire du joueur par journée (20)
    var leagueStanding: [LeagueTeamRecord]? = nil
    var leaguePlayerStats: [LeaguePlayerStat]? = nil
    var leagueOtherResults: [LeagueMatchRecord]? = nil // autres matchs simulés

    // Monde (optionnels : anciennes sauvegardes)
    var country: Country? = nil
    var clubID: String? = nil
    var morale: Int? = nil
    var reputation: Int? = nil
    var adaptation: Int? = nil
    var adaptationMax: Int? = nil
    var suspendedMatches: Int? = nil
    var suspensionReason: String? = nil
    var yellowsSeason: Int? = nil
    var totalYellows: Int? = nil
    var totalReds: Int? = nil
    var clubInterest: [String: Int]? = nil
    var windowSeason: Int? = nil
    var loanParentID: String? = nil
    var leagueStartMatchday: Int? = nil
    var transferLog: [TransferRecord]? = nil
    var matchesMissed: Int? = nil
    var recentCategories: [String]? = nil
    var seasonOffers: [TransferOffer]? = nil
    var windowOffers: [TransferOffer]? = nil

    var currentPlayStyle: PlayStyle { playStyle ?? .possession }
    var homeCountry: Country { country ?? .france }
    var currentClubID: String { clubID ?? World.legacyID(tier: clubTier, country: homeCountry) }
    var isAcademy: Bool { World.academyCountry(currentClubID) != nil }
    var club: Club {
        var c = World.buildClub(id: currentClubID, season: season, country: homeCountry)
        // Saison en cours : on garde les adversaires déjà tirés (migration, mercato)
        if let teams = leagueTeams, !teams.isEmpty, leagueSeasonKey != nil {
            let opp = teams.filter { $0 != c.name }
            if opp.count >= 9 { c = Club(tier: c.tier, name: c.name, league: c.league, minPopularity: c.minPopularity, minOverall: c.minOverall, minAge: c.minAge, baseSalary: c.baseSalary, opponentStrength: c.opponentStrength, opponents: opp) }
        }
        return c
    }
    var freshClub: Club { World.buildClub(id: currentClubID, season: season, country: homeCountry) }
    var clubCountry: Country { World.club(currentClubID)?.country ?? homeCountry }
    var moraleValue: Int { morale ?? 70 }
    var reputationValue: Int { reputation ?? popularity.total }
    var adaptationValue: Int { adaptation ?? 100 }
    var isSuspended: Bool { (suspendedMatches ?? 0) > 0 }
    var overall: Int { attributes.overall }
}
