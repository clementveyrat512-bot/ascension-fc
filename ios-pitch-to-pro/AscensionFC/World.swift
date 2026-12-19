import Foundation

// MARK: - Monde : 5 pays, 10 divisions, académies

nonisolated enum Country: String, Codable, CaseIterable, Sendable, Identifiable {
    case france, spain, england, germany, italy
    var id: String { rawValue }

    var name: String {
        switch self {
        case .france: "France"
        case .spain: "Espagne"
        case .england: "Angleterre"
        case .germany: "Allemagne"
        case .italy: "Italie"
        }
    }
    var flag: String {
        switch self {
        case .france: "🇫🇷"
        case .spain: "🇪🇸"
        case .england: "\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}"
        case .germany: "🇩🇪"
        case .italy: "🇮🇹"
        }
    }
    var tagline: String {
        switch self {
        case .france: "Formation à la française, talents précoces"
        case .spain: "Jeu de passes, technique et patience"
        case .england: "Intensité, duels et stades en fusion"
        case .germany: "Rigueur, pressing et organisation"
        case .italy: "Tactique, défense et sang-froid"
        }
    }
    /// Couleurs nationales (dégradé de la carte pays).
    var colors: [UInt32] {
        switch self {
        case .france: [0x1B3FA0, 0xF4F6FF, 0xE0303C]
        case .spain: [0xC8102E, 0xFFC400, 0x7A0A1E]
        case .england: [0xF4F6FF, 0xCF142B, 0x1B2A6B]
        case .germany: [0x111111, 0xDD0000, 0xFFCE00]
        case .italy: [0x008C45, 0xF4F5F0, 0xCD212A]
        }
    }
    var academyName: String {
        switch self {
        case .france: "Académie de Lyon"
        case .spain: "Cantera de Valence"
        case .england: "Académie de Southampton"
        case .germany: "Académie de Fribourg"
        case .italy: "Settore Giovanile Atalanta"
        }
    }
    var academyParent: String {
        switch self {
        case .france: "Olympique Lyonnais"
        case .spain: "Valence CF"
        case .england: "Southampton"
        case .germany: "SC Fribourg"
        case .italy: "Atalanta"
        }
    }
    var academyLeague: String {
        switch self {
        case .france: "Championnat U17"
        case .spain: "Liga Juvenil"
        case .england: "Premier League U18"
        case .germany: "Junioren-Bundesliga"
        case .italy: "Campionato Primavera"
        }
    }
    var firstDivision: String { World.divisions.first { $0.country == self && $0.level == 1 }?.name ?? "" }
    var cupName: String {
        switch self {
        case .france: "Coupe de France"
        case .spain: "Copa del Rey"
        case .england: "FA Cup"
        case .germany: "DFB-Pokal"
        case .italy: "Coppa Italia"
        }
    }
    /// Nombre de cartons jaunes cumulés qui entraînent un match de suspension.
    var yellowThreshold: Int { self == .france ? 3 : 5 }
    var firstNames: [String] {
        switch self {
        case .france: ["Léo", "Hugo", "Nathan", "Lucas", "Enzo", "Maël", "Paul", "Antoine", "Théo", "Louis", "Raphaël", "Adam", "Noah", "Ethan", "Jules", "Arthur", "Tom", "Nolan", "Elias", "Gabriel"]
        case .spain: ["Pablo", "Álvaro", "Diego", "Sergio", "Iker", "Hugo", "Marcos", "Adrián", "Carlos", "Rubén", "Mario", "Javi", "Óscar", "Dani", "Nico", "Aitor", "Unai", "Raúl", "Jorge", "Iván"]
        case .england: ["Jack", "Harry", "Oliver", "George", "Charlie", "Jamie", "Callum", "Reece", "Mason", "Declan", "Tyler", "Ben", "Liam", "Ollie", "Connor", "Kieran", "Luke", "Danny", "Joe", "Sam"]
        case .germany: ["Jonas", "Lukas", "Felix", "Leon", "Maximilian", "Niklas", "Florian", "Tim", "Jan", "Moritz", "Finn", "Paul", "Julian", "Kai", "Lars", "Timo", "David", "Marvin", "Elias", "Noah"]
        case .italy: ["Marco", "Matteo", "Luca", "Andrea", "Federico", "Davide", "Simone", "Riccardo", "Alessio", "Lorenzo", "Nicolò", "Giacomo", "Stefano", "Emanuele", "Filippo", "Gabriele", "Tommaso", "Daniele", "Pietro", "Edoardo"]
        }
    }
    var lastNames: [String] {
        switch self {
        case .france: ["Martin", "Bernard", "Dubois", "Thomas", "Robert", "Richard", "Petit", "Durand", "Leroy", "Moreau", "Simon", "Laurent", "Lefèvre", "Michel", "Garcia", "David", "Bertrand", "Roux", "Vincent", "Fournier"]
        case .spain: ["García", "Fernández", "López", "Martínez", "Sánchez", "Pérez", "Gómez", "Ruiz", "Díaz", "Moreno", "Álvarez", "Romero", "Navarro", "Torres", "Ramos", "Vega", "Iglesias", "Castro", "Ortega", "Molina"]
        case .england: ["Smith", "Jones", "Taylor", "Brown", "Wilson", "Evans", "Walker", "Wright", "Robinson", "Thompson", "White", "Hughes", "Edwards", "Green", "Hall", "Wood", "Harris", "Clarke", "Cooper", "Ward"]
        case .germany: ["Müller", "Schmidt", "Schneider", "Fischer", "Weber", "Meyer", "Wagner", "Becker", "Hoffmann", "Schäfer", "Koch", "Bauer", "Richter", "Klein", "Wolf", "Schröder", "Neumann", "Schwarz", "Zimmermann", "Braun"]
        case .italy: ["Rossi", "Russo", "Ferrari", "Esposito", "Bianchi", "Romano", "Colombo", "Ricci", "Marino", "Greco", "Bruno", "Gallo", "Conti", "De Luca", "Costa", "Giordano", "Mancini", "Rizzo", "Lombardi", "Moretti"]
        }
    }
}

nonisolated struct WorldClub: Sendable, Identifiable, Hashable {
    let name: String
    let strength: Int
    let divisionID: String
    var id: String { name }
    var division: Division { World.division(divisionID) }
    var country: Country { division.country }
}

nonisolated struct Division: Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let country: Country
    let level: Int
    let clubs: [WorldClub]
    static func == (a: Division, b: Division) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

nonisolated enum World {
    private static func make(_ id: String, _ name: String, _ c: Country, _ lvl: Int, _ raw: String) -> Division {
        let clubs: [WorldClub] = raw.split(separator: ",").compactMap {
            let p = $0.split(separator: ":")
            guard p.count == 2, let s = Int(p[1]) else { return nil }
            return WorldClub(name: String(p[0]).trimmingCharacters(in: .whitespaces), strength: s, divisionID: id)
        }
        return Division(id: id, name: name, country: c, level: lvl, clubs: clubs)
    }

    static let divisions: [Division] = [
        make("fr1", "Ligue 1", .france, 1, "Paris Saint-Germain:78,Olympique de Marseille:74,AS Monaco:72,LOSC Lille:70,RC Lens:69,OGC Nice:68,Stade Rennais:68,Olympique Lyonnais:67,RC Strasbourg:66,Brest:65,Toulouse FC:64,FC Nantes:64"),
        make("fr2", "Ligue 2", .france, 2, "AJ Auxerre:64,FC Metz:63,Paris FC:62,AS Saint-Étienne:62,FC Annecy:61,SC Bastia:60,Guingamp:60,Amiens SC:59,Caen:59,Grenoble Foot:58,Pau FC:57,Rodez AF:56"),
        make("es1", "Liga", .spain, 1, "Real Madrid:85,FC Barcelone:84,Atlético Madrid:80,Athletic Bilbao:76,Villarreal:75,Real Sociedad:75,Real Betis:73,Valence CF:72,Séville FC:72,Girona:70,Celta Vigo:68,Getafe:66"),
        make("es2", "Segunda División", .spain, 2, "Racing Santander:63,Real Saragosse:62,Sporting Gijón:62,Málaga CF:61,Deportivo La Corogne:61,Elche CF:60,Granada CF:60,Cadix CF:59,Albacete:58,Eibar:58,Burgos CF:57,Cordoue:56"),
        make("en1", "Premier League", .england, 1, "Manchester City:84,Arsenal:83,Liverpool:83,Chelsea:80,Manchester United:78,Tottenham:78,Newcastle:76,Aston Villa:75,Brighton:72,West Ham:70,Brentford:68,Fulham:67"),
        make("en2", "Championship", .england, 2, "Leeds United:64,Southampton:63,Sheffield United:63,Leicester City:63,Sunderland:62,Norwich City:61,Middlesbrough:61,Watford:60,Coventry City:60,Bristol City:59,Millwall:58,Preston:56"),
        make("de1", "Bundesliga", .germany, 1, "Bayern Munich:84,Bayer Leverkusen:80,Dortmund:79,RB Leipzig:77,Eintracht Francfort:73,VfB Stuttgart:73,SC Fribourg:70,Wolfsburg:68,Gladbach:67,Hoffenheim:67,Werder Brême:66,Mayence:64"),
        make("de2", "2. Bundesliga", .germany, 2, "Hambourg:63,Schalke 04:63,Hertha Berlin:62,FC Cologne:62,Fortuna Düsseldorf:61,Hanovre 96:60,FC Nuremberg:60,Kaiserslautern:59,Karlsruhe:59,Magdebourg:58,Paderborn:57,Elversberg:56"),
        make("it1", "Serie A", .italy, 1, "Inter Milan:80,Juventus:79,AC Milan:79,Naples:79,AS Rome:75,Atalanta:74,Lazio:73,Fiorentina:71,Bologne:70,Torino:67,Udinese:65,Genoa:64"),
        make("it2", "Serie B", .italy, 2, "Palerme:63,Sampdoria:62,Parme:62,Venise:61,Bari:60,Spezia:60,Cremonese:59,Pise:59,Brescia:58,Modène:57,Catanzaro:57,Cesena:56"),
    ]

    static let allClubs: [WorldClub] = divisions.flatMap { $0.clubs }
    static let byName: [String: WorldClub] = Dictionary(allClubs.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })

    static func division(_ id: String) -> Division { divisions.first { $0.id == id } ?? divisions[0] }
    static func club(_ name: String) -> WorldClub? { byName[name] }
    static func academyCountry(_ name: String) -> Country? { Country.allCases.first { $0.academyName == name } }

    static let academyStrength = 58

    /// Niveau de club (0 = académie … 6 = élite) d'après la force.
    static func tier(forStrength s: Int, academy: Bool = false) -> Int {
        if academy { return 0 }
        switch s {
        case ..<62: return 1
        case ..<65: return 2
        case ..<69: return 3
        case ..<74: return 4
        case ..<80: return 5
        default: return 6
        }
    }
    static let baseSalaries = [2_400, 3_800, 5_500, 8_500, 28_000, 90_000, 210_000]

    /// Force d'une équipe de ligue (club du monde, équipe U17/U19 d'académie, ou club hérité inconnu).
    static func strength(of team: String) -> Int? {
        if let c = byName[team] { return c.strength }
        if team.hasSuffix(" U19") { return academyStrength }
        return nil
    }

    static func opponentSeed(_ s: String, _ season: Int) -> Int {
        var h = season &* 131
        for u in s.unicodeScalars { h = h &* 31 &+ Int(u.value) }
        return abs(h % 1_000_003)
    }

    /// 9 adversaires déterministes (selon saison + club) dans la division du club.
    static func opponents(for club: WorldClub, season: Int) -> [String] {
        let others = club.division.clubs.filter { $0.name != club.name }.map(\.name)
        guard others.count > 9 else { return others }
        var seed = opponentSeed(club.name, season)
        var pool = others
        var out: [String] = []
        while out.count < 9 && !pool.isEmpty {
            seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
            out.append(pool.remove(at: seed % pool.count))
        }
        return out
    }

    static func academyOpponents(_ c: Country) -> [String] {
        let tops = divisions.first { $0.country == c && $0.level == 1 }?.clubs.map(\.name) ?? []
        return tops.filter { $0 != c.academyParent }.prefix(9).map { "\($0) U19" }
    }

    /// Construit le `Club` joué pour un identifiant donné.
    static func buildClub(id: String, season: Int, country: Country) -> Club {
        if let c = academyCountry(id) {
            return Club(tier: 0, name: c.academyName, league: c.academyLeague, minPopularity: 0, minOverall: 0, baseSalary: 2_400,
                        opponentStrength: academyStrength, opponents: academyOpponents(c))
        }
        if let wc = club(id) {
            let t = tier(forStrength: wc.strength)
            let opp = opponents(for: wc, season: season)
            var league = wc.division.name
            if wc.division.level == 1 && t >= 5 { league += " · Ligue des champions" }
            return Club(tier: t, name: wc.name, league: league, minPopularity: max(0, (t - 1) * 14),
                        minOverall: max(40, wc.strength - 3), minAge: [0, 17, 18, 19, 20, 21, 22][t],
                        baseSalary: baseSalaries[t], opponentStrength: wc.strength, opponents: opp)
        }
        return Club.named(tier: 0)
    }

    /// Identifiant du club hérité d'une ancienne sauvegarde.
    static func legacyID(tier: Int, country: Country) -> String {
        switch tier {
        case 0: return country.academyName
        case 1: return "FC Annecy"
        case 2: return "AJ Auxerre"
        case 3: return "Olympique Lyonnais"
        case 4: return "AS Monaco"
        case 5: return "Paris Saint-Germain"
        default: return "Real Madrid"
        }
    }
}
