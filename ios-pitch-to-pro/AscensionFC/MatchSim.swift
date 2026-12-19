import SwiftUI
import Observation

// MARK: - Key moments

struct Choice: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let icon: String
    let chance: Double
    let goalOnSuccess: Double
    let concedeOnFail: Double
    let ratingSuccess: Double
    let ratingFail: Double
    let playerScores: Bool
    let playerAssists: Bool
    let successText: String
    let failText: String
}

struct KeyMoment: Identifiable {
    let id = UUID()
    let minute: Int
    let title: String
    let situation: String
    let choices: [Choice]
}

enum ScriptKind {
    case ambientGoal(home: Bool)
    case key
}

enum PopupTone { case neutral, good, bad, yellow, red }

struct TrackerPopup: Equatable, Identifiable {
    let id = UUID()
    let symbol: String
    let title: String
    let detail: String
    let home: Bool?
    let tone: PopupTone
}

struct ScriptEvent {
    let minute: Int
    let kind: ScriptKind
}

// MARK: - Simulation

struct Dot: Identifiable {
    let id: Int
    var pos: CGPoint
}

enum SimPhase: Equatable {
    case normal
    case goalAnim(home: Bool)
    case paused
    case resolution
    case finished
}

@Observable
final class MatchSim {
    // Entrées
    let playerName: String
    let attrs: Attributes
    let energyFactor: Double
    let opponent: String
    let teamStrength: Int
    let oppStrength: Int
    let playStyle: PlayStyle

    // État publié
    var minute: Double = 0
    var homeScore = 0
    var awayScore = 0
    var ball = CGPoint(x: 0.5, y: 0.5)
    var home: [Dot] = []
    var away: [Dot] = []
    var phase: SimPhase = .normal
    var moment: KeyMoment?
    var resolutionText = ""
    var speed: Double = 1
    var feed: [String] = []
    var playerHasBall = false
    /// Ton joueur est-il sur le terrain ? (banc si remplaçant pas encore entré, ou sorti)
    var playerOnPitch = true

    // Suivi live (façon applications de paris)
    var possHomeTime = 0.0
    var possAwayTime = 0.0
    var shotsHome = 0
    var shotsAway = 0
    var onTargetHome = 0
    var onTargetAway = 0
    var cornersHome = 0
    var cornersAway = 0
    var dangerHome = 0
    var dangerAway = 0
    /// -1 (pression adverse) … +1 (pression de ton équipe)
    var momentum = 0.0
    var trackerBall = CGPoint(x: 0.5, y: 0.5)
    private var lastHomeScore = 0
    private var lastAwayScore = 0
    private var chanceCooldown = 1.0
    private var wasDanger = false

    var possessionPct: Int {
        let t = possHomeTime + possAwayTime
        return t < 0.01 ? 50 : Int((possHomeTime / t * 100).rounded())
    }
    /// Statut affiché : texte, niveau de danger 0…2, équipe (true = ton équipe).
    var trackerStatus: (text: String, level: Int, home: Bool) {
        switch phase {
        case .goalAnim(let h): return (h ? "BUT !" : "But adverse", 2, h)
        case .finished: return ("Match terminé", 0, true)
        default: break
        }
        let homeOwns: Bool
        switch ballOwner { case .home: homeOwns = true; case .away: homeOwns = false; case .loose: homeOwns = possessionHome }
        let depth = homeOwns ? 1 - trackerBall.y : trackerBall.y // 0 = loin du but adverse, 1 = sur le but
        let team = homeOwns ? teamName : opponent
        if depth > 0.72 { return ("Attaque dangereuse · \(team)", 2, homeOwns) }
        if depth > 0.45 { return ("Attaque · \(team)", 1, homeOwns) }
        return ("Possession · \(team)", 0, homeOwns)
    }

    private func updateTracker(_ dt: Double) {
        guard phase != .finished else { return }
        if phase == .normal || phase == .paused {
            let k = min(1, dt * 3.5)
            trackerBall.x += (ball.x - trackerBall.x) * k
            trackerBall.y += (ball.y - trackerBall.y) * k
        }
        guard phase == .normal, stagingTimer <= 0 else { return }
        let dm = dt * MatchSim.minutesPerSecond * speed
        let homeOwns: Bool
        switch ballOwner { case .home: homeOwns = true; case .away: homeOwns = false; case .loose: homeOwns = possessionHome }
        if homeOwns { possHomeTime += dm } else { possAwayTime += dm }
        let target = (0.5 - trackerBall.y) * 2.0 * 0.8 + (homeOwns ? 0.2 : -0.2)
        momentum += (max(-1, min(1, target)) - momentum) * min(1, dt * 0.6)
        chanceCooldown -= dm
        foulClock -= dm
        eventClock -= dm
        if foulClock <= 0 { foulClock = Double.random(in: 6...14); checkDiscipline() }
        if eventClock <= 0 { eventClock = Double.random(in: 2.5...5.5); if popup == nil { cosmeticEvent() } }
        let st = trackerStatus
        let isDanger = st.level == 2
        if isDanger && !wasDanger { if st.home { dangerHome += 1 } else { dangerAway += 1 } }
        wasDanger = isDanger
        if isDanger && chanceCooldown <= 0 && Double.random(in: 0...1) < dt * speed * 0.9 {
            chanceCooldown = Double.random(in: 2.0...4.5)
            let isHome = st.home
            let names = isHome ? MatchSim.homeScorers : MatchSim.awayScorers
            let who = names.randomElement() ?? "Un joueur"
            let team = isHome ? teamName : opponent
            let r = Double.random(in: 0...1)
            let m = Int(minute)
            if r < 0.5 {
                if isHome { shotsHome += 1 } else { shotsAway += 1 }
                feed.insert("\(m)' Tir de \(who) (\(team)), à côté.", at: 0)
                if popup == nil { showPopup("scope", "Tir à côté", "\(who) (\(team))", home: isHome) }
            } else if r < 0.82 {
                if isHome { shotsHome += 1; onTargetHome += 1 } else { shotsAway += 1; onTargetAway += 1 }
                feed.insert("\(m)' Tir cadré de \(who) (\(team)), arrêt du gardien.", at: 0)
                if popup == nil { showPopup("hand.raised.fill", "Arrêt du gardien", "Tir de \(who) repoussé", home: isHome) }
            } else {
                if isHome { cornersHome += 1 } else { cornersAway += 1 }
                feed.insert("\(m)' Corner pour \(team).", at: 0)
                if popup == nil { showPopup("flag.fill", "Corner", team, home: isHome) }
            }
        }
        if homeScore > lastHomeScore { shotsHome += homeScore - lastHomeScore; onTargetHome += homeScore - lastHomeScore }
        if awayScore > lastAwayScore { shotsAway += awayScore - lastAwayScore; onTargetAway += awayScore - lastAwayScore }
        lastHomeScore = homeScore; lastAwayScore = awayScore
    }

    // Stats du joueur
    var playerGoals = 0
    var assists = 0
    var rating = 6.0
    var highlights: [String] = []

    // Le ballon appartient toujours à un joueur (ou est en vol vers un receveur /
    // un but) : il reste collé aux pieds du porteur quand il est dribbé.
    enum BallOwner: Equatable { case home(Int), away(Int), loose }
    var ballOwner: BallOwner = .home(7)
    private var flightReceiver: BallOwner? = nil   // passe en cours vers ce joueur
    private var flightPoint: CGPoint? = nil        // frappe vers ce point (but adverse…)
    private var dribbleTarget = CGPoint(x: 0.5, y: 0.35)
    private var carryTimer = 2.0
    // Mouvement : vitesses, cibles imposées (mise en place), côté qui attaque.
    private var homeVel = [CGPoint](repeating: .zero, count: 11)
    private var awayVel = [CGPoint](repeating: .zero, count: 11)
    private var homeTargets: [Int: CGPoint] = [:]
    private var awayTargets: [Int: CGPoint] = [:]
    private var stageBoost: CGFloat = 1
    private var stagingTimer = 0.0
    private var pendingMoment: KeyMoment?
    private var stagingOwner: BallOwner = .loose
    private var shotDelay = 0.0
    private var concedePending = false
    private var attackSideHome = true
    private var feetDir = CGPoint(x: 0, y: -1)

    // Mise en scène d'un but né d'un choix : suite d'étapes (déplacements + ballon).
    private struct SceneStep {
        var dur: Double
        var home: [Int: CGPoint] = [:]
        var away: [Int: CGPoint] = [:]
        var ball: CGPoint
    }
    private var scene: [SceneStep] = []
    private var sceneIndex = 0
    private var sceneTimer = 0.0
    private var sceneGoalFollows = false
    private var sceneStart: (home: [CGPoint], away: [CGPoint], ball: CGPoint) = ([], [], .zero)
    private var pendingHomeGoal = false
    /// Libellé du ralenti en cours (« Dribble puis frappe »…), nil hors ralenti.
    var replayLabel: String?
    /// Nom du club du joueur (affiché sous l'animation de but).
    var teamName = "Ton équipe"
    /// Animation de but en cours (équipe + buteur), nil sinon.
    struct GoalCelebration: Equatable { let id = UUID(); let team: String; let scorer: String; let minute: Int; let isHome: Bool }
    var celebration: GoalCelebration?
    private var pendingCelebration: GoalCelebration?
    private var celebrationDelay = 0.0
    private var phaseClock = 0.0
    private static let homeScorers = ["Diallo", "Bensaïd", "Kanté", "Moreau", "Lefèvre", "Traoré", "Marchand", "Okafor"]
    private static let awayScorers = ["Petit", "Garnier", "Mendy", "Rossi", "Benali", "Dubois", "Haddad", "Silva", "Perrin"]
    private func queueCelebration(isHome: Bool, scorer: String? = nil, minute: Int? = nil, delay: Double) {
        let name = scorer ?? (isHome ? MatchSim.homeScorers.randomElement()! : MatchSim.awayScorers.randomElement()!)
        pendingCelebration = GoalCelebration(team: isHome ? teamName : opponent, scorer: name, minute: minute ?? Int(minute_()), isHome: isHome)
        celebrationDelay = delay
        phaseClock = 0
    }
    private func minute_() -> Double { minute }

    /// Vrai quand le ballon franchit la ligne pendant le ralenti : affiche « BUT ! ».
    var replayGoalShown = false
    private var keyKind = 0 // type du moment clé en pause (mise en scène)
    private let fixedMomentKind: Int?
    private var script: [ScriptEvent] = []
    // Discipline et animations d'événements
    var aggression = 1.0
    var yellowCards = 0
    var sentOff = false
    var sentOffMinute: Int? = nil
    private var foulClock = Double.random(in: 6...14)
    private var eventClock = Double.random(in: 3...6)
    private var subsHome = 0
    private var subsAway = 0
    private var penaltySaveShown = false
    var popup: TrackerPopup?
    private var popupTimer = 0.0
    func showPopup(_ symbol: String, _ title: String, _ detail: String, home: Bool?, tone: PopupTone = .neutral) {
        popup = TrackerPopup(symbol: symbol, title: title, detail: detail, home: home, tone: tone)
        popupTimer = tone == .yellow || tone == .red ? 2.6 : 2.0
    }
    private var scriptIndex = 0
    private var ballTarget = CGPoint(x: 0.5, y: 0.5)
    private var phaseTimer = 0.0
    private var possessionHome = true
    // Remplaçant : temps de jeu déduit de la relation avec le coach (voir GameStore).
    let coachPct: Int
    private var enteredAsSub = false
    var coachPlannedMinutes: Int { Int((Double(min(100, max(0, coachPct))) * 90 / 100).rounded()) }
    var coachIsSubstitute: Bool { coachPct < 50 }
    var coachEntryMinute: Int { coachIsSubstitute ? max(45, 90 - coachPlannedMinutes) : 0 }
    var coachExitMinute: Int { !coachIsSubstitute ? coachPlannedMinutes : 90 }
    private var pendingMoments: [KeyMoment] = []
    private var wander = 0.0

    private let homeBase: [CGPoint]
    private let awayBase: [CGPoint]
    static let playerIndex = 8 // milieu offensif, ton joueur

    /// 90 minutes jouées en ~80 s à vitesse x1.
    static let minutesPerSecond = 1.12

    init(playerName: String, attrs: Attributes, energyFactor: Double, opponent: String, teamStrength: Int, oppStrength: Int, playStyle: PlayStyle = .possession, fixedMomentKind: Int? = nil, coachPct: Int = 100) {
        self.coachPct = coachPct
        self.playerOnPitch = coachPct >= 50
        self.playerName = playerName
        self.attrs = attrs
        self.energyFactor = energyFactor
        self.opponent = opponent
        self.teamStrength = teamStrength
        self.oppStrength = oppStrength
        self.playStyle = playStyle
        self.fixedMomentKind = fixedMomentKind
        self.feed = ["Style de jeu : \(playStyle.label) — \(playStyle.blockLabel.lowercased())."]

        // Notre équipe attaque vers le haut (y = 0)
        homeBase = [
            CGPoint(x: 0.5, y: 0.93),
            CGPoint(x: 0.15, y: 0.78), CGPoint(x: 0.38, y: 0.80), CGPoint(x: 0.62, y: 0.80), CGPoint(x: 0.85, y: 0.78),
            CGPoint(x: 0.30, y: 0.62), CGPoint(x: 0.70, y: 0.62), CGPoint(x: 0.50, y: 0.66),
            CGPoint(x: 0.50, y: 0.48),
            CGPoint(x: 0.20, y: 0.36), CGPoint(x: 0.80, y: 0.36),
        ]
        awayBase = homeBase.map { CGPoint(x: 1 - $0.x, y: 1 - $0.y) }
        home = homeBase.enumerated().map { Dot(id: $0.offset, pos: $0.element) }
        away = awayBase.enumerated().map { Dot(id: $0.offset, pos: $0.element) }
        ball = homeBase[7]
        dribbleTarget = CGPoint(x: 0.5, y: 0.35)
        buildScript()
    }

    // MARK: Script

    private func buildScript() {
        var events: [ScriptEvent] = []
        var used = Set<Int>()
        func freeMinute(_ range: ClosedRange<Int>) -> Int {
            for _ in 0..<40 {
                let m = Int.random(in: range)
                if !used.contains(where: { abs($0 - m) < 6 }) {
                    used.insert(m)
                    return m
                }
            }
            return Int.random(in: range)
        }
        // 4 moments clés
        for _ in 0..<4 { events.append(ScriptEvent(minute: freeMinute(8...86), kind: .key)) }
        // buts d'ambiance : volontairement réduits pour que le score vienne
        // surtout de tes choix aux moments clés (~70 % de but sur un choix décisif)
        let diff = Double(teamStrength - oppStrength)
        let homeGoals = poisson(0.75 + diff * 0.04)
        let awayGoals = poisson(0.65 - diff * 0.04)
        for _ in 0..<min(homeGoals, 2) { events.append(ScriptEvent(minute: freeMinute(5...88), kind: .ambientGoal(home: true))) }
        for _ in 0..<min(awayGoals, 2) { events.append(ScriptEvent(minute: freeMinute(5...88), kind: .ambientGoal(home: false))) }
        script = events.sorted { $0.minute < $1.minute }
    }

    private func poisson(_ lambda: Double) -> Int {
        let l = exp(-max(0.1, lambda))
        var k = 0
        var p = 1.0
        repeat { k += 1; p *= Double.random(in: 0...1) } while p > l
        return k - 1
    }

    // MARK: Moments

    private func clampP(_ p: Double) -> Double { min(0.9, max(0.1, p)) }

    private func makeMoment(minute: Int) -> KeyMoment {
        let e = energyFactor
        // Capture App Store : type forcé à la création (cf. prepareScreenshotMatch),
        // sinon le plan exigeant « Un ballon dans la surface… » échoue 3 fois sur 4 au hasard.
        let type = fixedMomentKind ?? Int.random(in: 0..<4)
        keyKind = type
        // Règle des moments clés : un choix décisif réussi se termine par un
        // but dans ~70 % des cas (chance × goalOnSuccess ≈ 0,70 pour des
        // attributs moyens, modulé par les stats et l'énergie). Les choix
        // « sûrs » restent volontaires : peu de réussite à convertir en but,
        // mais presque aucun risque d'encaisser derrière.
        switch type {
        case 0:
            return KeyMoment(minute: minute, title: "Face au gardien !", situation: "Un ballon dans la surface. Le but est à portée.", choices: [
                Choice(title: "Tirer", detail: "Frappe puissante", icon: "scope", chance: clampP((0.32 + Double(attrs.shot) / 180) * e), goalOnSuccess: 1, concedeOnFail: 0.12, ratingSuccess: 1.2, ratingFail: -0.3, playerScores: true, playerAssists: false, successText: "Quelle frappe ! Le ballon finit au fond !", failText: "Le gardien repousse ta frappe."),
                Choice(title: "Passer à Diallo", detail: "Passe décisive possible", icon: "arrow.triangle.branch", chance: clampP((0.35 + Double(attrs.pass) / 170) * e), goalOnSuccess: 0.9, concedeOnFail: 0.2, ratingSuccess: 0.9, ratingFail: -0.4, playerScores: false, playerAssists: true, successText: "Passe parfaite, Diallo marque !", failText: "La passe est interceptée."),
                Choice(title: "Dribbler", detail: "Risqué, très payant", icon: "figure.run", chance: clampP((0.28 + Double(attrs.speed) / 180) * e), goalOnSuccess: 1, concedeOnFail: 0.3, ratingSuccess: 1.4, ratingFail: -0.6, playerScores: true, playerAssists: false, successText: "Tu élimines le défenseur et tu marques !", failText: "Le défenseur te dépossède."),
            ])
        case 1:
            return KeyMoment(minute: minute, title: "Contre-attaque !", situation: "Tu récupères le ballon au milieu, la défense est ouverte.", choices: [
                Choice(title: "Passe en profondeur", detail: "Pour l'attaquant", icon: "arrow.up.forward", chance: clampP((0.32 + Double(attrs.pass) / 175) * e), goalOnSuccess: 0.95, concedeOnFail: 0.2, ratingSuccess: 0.9, ratingFail: -0.4, playerScores: false, playerAssists: true, successText: "Passe laser pour ton attaquant !", failText: "Passe trop longue, le gardien capte."),
                Choice(title: "Course balle au pied", detail: "Utilise ta vitesse", icon: "bolt.fill", chance: clampP((0.30 + Double(attrs.speed) / 185) * e), goalOnSuccess: 1, concedeOnFail: 0.25, ratingSuccess: 1.1, ratingFail: -0.5, playerScores: true, playerAssists: false, successText: "Tu files au but, seul face au gardien !", failText: "Tu perds le ballon dans la course."),
                Choice(title: "Temporiser", detail: "Sûr, peu payant", icon: "pause.circle", chance: 0.85, goalOnSuccess: 0.1, concedeOnFail: 0, ratingSuccess: 0.2, ratingFail: -0.1, playerScores: false, playerAssists: false, successText: "Tu gardes le ballon, l'équipe remonte.", failText: "L'occasion s'évanouit."),
            ])
        case 2:
            // Même logique en défense : ~70 % d'écarter le danger quand tu réussis.
            return KeyMoment(minute: minute, title: "Danger devant ta surface", situation: "L'attaquant adverse fonce vers vos buts.", choices: [
                Choice(title: "Tacler", detail: "Duel physique", icon: "figure.strengthtraining.traditional", chance: clampP((0.38 + Double(attrs.physical) / 200) * e), goalOnSuccess: 0, concedeOnFail: 0.65, ratingSuccess: 1.0, ratingFail: -0.8, playerScores: false, playerAssists: false, successText: "Tacle parfait, le danger est écarté !", failText: "Tu rates ton tacle, l'adversaire file."),
                Choice(title: "Presser", detail: "Mise sous pression", icon: "bolt.fill", chance: clampP((0.35 + Double(attrs.speed) / 200) * e), goalOnSuccess: 0.1, concedeOnFail: 0.5, ratingSuccess: 0.8, ratingFail: -0.5, playerScores: false, playerAssists: false, successText: "Ton pressing paie : ballon récupéré !", failText: "Il te dribble sans effort."),
                Choice(title: "Se replacer", detail: "Prudent", icon: "arrow.uturn.backward", chance: 0.7, goalOnSuccess: 0, concedeOnFail: 0.45, ratingSuccess: 0.2, ratingFail: -0.3, playerScores: false, playerAssists: false, successText: "Tu fermes l'espace, l'action avorte.", failText: "Trop tard, il se présente seul."),
            ])
        default:
            return KeyMoment(minute: minute, title: "Coup franc à 25 mètres", situation: "L'arbitre siffle. Tu t'approches du ballon.", choices: [
                Choice(title: "Tir direct", detail: "Par-dessus le mur", icon: "scope", chance: clampP((0.34 + Double(attrs.shot) / 190) * e), goalOnSuccess: 1, concedeOnFail: 0.05, ratingSuccess: 1.3, ratingFail: -0.2, playerScores: true, playerAssists: false, successText: "Lucarne ! Un coup franc magnifique !", failText: "Le tir passe au-dessus."),
                Choice(title: "Centre dans la surface", detail: "Pour la tête", icon: "arrow.up.right", chance: clampP((0.33 + Double(attrs.pass) / 190) * e), goalOnSuccess: 0.9, concedeOnFail: 0.1, ratingSuccess: 0.8, ratingFail: -0.2, playerScores: false, playerAssists: true, successText: "Centre précis dans la surface !", failText: "Le défenseur dégage."),
                Choice(title: "Jouer court", detail: "Conserver le ballon", icon: "arrow.left.arrow.right", chance: 0.85, goalOnSuccess: 0.08, concedeOnFail: 0, ratingSuccess: 0.1, ratingFail: -0.1, playerScores: false, playerAssists: false, successText: "Tu relances proprement.", failText: "Mauvaise relance."),
            ])
        }
    }

    // MARK: Tick

    func tick(_ dt: Double) {
        guard phase != .finished else { return }
        let dt = min(dt, 0.1)
        wander += dt

        switch phase {
        case .normal:
            if stagingTimer > 0 { stepStaging(dt); break }
            minute += dt * MatchSim.minutesPerSecond * speed
            updateSubstitution()
            movePlayers(dt)
            moveBallPlay(dt)
            checkScript()
            if minute >= 90 {
                minute = 90
                phase = .finished
                feed.insert("90' Coup de sifflet final.", at: 0)
            }
        case .goalAnim(let isHome):
            phaseTimer -= dt
            tickCelebration(dt)
            updateShotBall(dt)
            movePlayers(dt)
            if phaseTimer <= 0 {
                if isHome { homeScore += 1 } else { awayScore += 1 }
                celebration = nil; pendingCelebration = nil
                possessionHome = !isHome
                kickoff(toHome: !isHome)
                phase = .normal
            }
        case .resolution:
            phaseTimer -= dt
            tickCelebration(dt)
            if sceneIndex < scene.count {
                runScene(dt)
            } else if sceneGoalFollows {
                // Célébration : le ballon reste au fond des filets, on ne bouge plus.
            } else {
                updateShotBall(dt)
                movePlayers(dt)
            }
            if phaseTimer <= 0 {
                celebration = nil; pendingCelebration = nil
                if pendingHomeGoal { homeScore += 1; pendingHomeGoal = false }
                replayLabel = nil; replayGoalShown = false
                scene = []; sceneIndex = 0
                phase = .normal; moment = nil
                if sceneGoalFollows {
                    sceneGoalFollows = false
                    possessionHome = false
                    kickoff(toHome: false)
                } else if concedePending {
                    concedePending = false
                    possessionHome = true
                    kickoff(toHome: true)
                } else {
                    resumeNormalPlay()
                    if ballOwner == .loose { assignNearestOwner() } else { flightReceiver = nil; snapBallToCarrier(); newWaypoint(for: ballOwner) }
                }
            }
        case .paused, .finished:
            break
        }
        if popup != nil { popupTimer -= dt; if popupTimer <= 0 { popup = nil } }
        updateTracker(dt)
        playerHasBall = ballOwner == .home(MatchSim.playerIndex)
    }

    private func checkScript() {
        guard scriptIndex < script.count else { return }
        let ev = script[scriptIndex]
        guard Int(minute) >= ev.minute else { return }
        scriptIndex += 1
        switch ev.kind {
        case .ambientGoal(let isHome):
            // Mise en scène : un attaquant de l'équipe qui marque se retrouve
            // dans la surface adverse et frappe vers le bon but (domicile →
            // haut, extérieur → bas), au lieu d'un ballon qui part de n'importe où.
            stageShot(homeScores: isHome)
            phaseTimer = 5.0
            queueCelebration(isHome: isHome, minute: ev.minute, delay: 2.3)
            phase = .goalAnim(home: isHome)
            let who = isHome ? "But de ton équipe !" : "But de \(opponent)."
            feed.insert("\(ev.minute)' \(who)", at: 0)
            if Double.random(in: 0...1) < 0.15 {
                showPopup("soccerball", "BUT !", "Penalty transformé · \(isHome ? teamName : opponent)", home: isHome, tone: isHome ? .good : .bad)
            } else {
                showPopup("soccerball", isHome ? "BUT !" : "But adverse", isHome ? teamName : opponent, home: isHome, tone: isHome ? .good : .bad)
            }
        case .key:
            guard playerOnPitch else { return } // sur le banc : le moment attend ton entrée
            let m = makeMoment(minute: ev.minute)
            pendingMoment = m
            flightPoint = nil
            stageKeyMoment()
        }
    }

    /// Place un attaquant et le ballon dans la surface visée, prêt à frapper :
    /// domicile (en bas) marque en haut (y ≈ 0), extérieur (en haut) marque en bas (y ≈ 1).
    private func stageShot(homeScores: Bool, shooterHomeIndex: Int? = nil) {
        let idx = shooterHomeIndex ?? (9 + Int.random(in: 0...1))
        let x = 0.5 + CGFloat.random(in: -0.08...0.08)
        let spot = CGPoint(x: x, y: homeScores ? 0.17 : 0.83)
        let owner: BallOwner = homeScores ? .home(idx) : .away(idx)
        stageTeams(owner: owner, spot: spot, actorsH: [:], actorsA: [:])
        ballTarget = CGPoint(x: 0.5 + CGFloat.random(in: -0.06...0.06), y: homeScores ? 0.02 : 0.98)
        flightPoint = nil
        shotDelay = 1.7
        stageBoost = 1.6
    }

    /// Met les deux équipes en phase autour d'un porteur : l'équipe qui a le ballon
    /// attaque (lignes hautes, appels), l'autre se replie devant son but. Les
    /// joueurs COURENT vers ces places (aucune téléportation).
    private func stageTeams(owner: BallOwner, spot: CGPoint, actorsH: [Int: CGPoint], actorsA: [Int: CGPoint]) {
        let savedBall = ball, savedOwner = ballOwner
        ball = spot; ballOwner = owner; flightReceiver = nil; dribbleTarget = spot
        if case .home = owner { attackSideHome = true } else { attackSideHome = false }
        homeTargets = [:]; awayTargets = [:]
        var h: [Int: CGPoint] = [:], a: [Int: CGPoint] = [:]
        for i in home.indices { h[i] = targetFor(teamHome: true, i: i, base: homeBase[i], pos: home[i].pos).0 }
        for i in away.indices { a[i] = targetFor(teamHome: false, i: i, base: awayBase[i], pos: away[i].pos).0 }
        for (k, v) in actorsH { h[k] = v }
        for (k, v) in actorsA { a[k] = v }
        if case .home(let i) = owner { h[i] = spot }
        if case .away(let i) = owner { a[i] = spot }
        homeTargets = h; awayTargets = a
        ball = savedBall
        stagingOwner = owner
        if savedOwner == owner { ballOwner = owner } else { ballOwner = .loose; flightReceiver = owner }
        feetDir = CGPoint(x: 0, y: { if case .home = owner { return -1 } else { return 1 } }())
    }

    private func stepStaging(_ dt: Double) {
        stagingTimer -= dt
        movePlayers(dt)
        if ballOwner == .loose, let r = flightReceiver {
            let tgt = ownerPosition(r)
            moveBallLinear(toward: tgt, speed: 1.8, dt: dt)
            if hypot(ball.x - tgt.x, ball.y - tgt.y) < 0.03 { ballOwner = r; flightReceiver = nil }
        } else { snapBallToCarrier() }
        if stagingTimer <= 0 {
            ballOwner = stagingOwner; flightReceiver = nil
            snapBallToCarrier()
            stageBoost = 1
            moment = pendingMoment
            phase = .paused
        }
    }

    private func resumeNormalPlay() {
        homeTargets = [:]; awayTargets = [:]
        stageBoost = 1; shotDelay = 0
        homeVel = [CGPoint](repeating: .zero, count: 11)
        awayVel = [CGPoint](repeating: .zero, count: 11)
    }

    /// Frappe : le ballon reste aux pieds du tireur le temps qu'il se place, puis part en ligne droite.
    private func updateShotBall(_ dt: Double) {
        if ballOwner == .loose, let r = flightReceiver {
            let tgt = ownerPosition(r)
            moveBallLinear(toward: tgt, speed: 1.8, dt: dt)
            if hypot(ball.x - tgt.x, ball.y - tgt.y) < 0.03 { ballOwner = r; flightReceiver = nil }
            return
        }
        if shotDelay > 0 {
            shotDelay -= dt
            if ballOwner != .loose { snapBallToCarrier() }
            if shotDelay <= 0 { ballOwner = .loose; flightPoint = ballTarget }
            return
        }
        moveBallLinear(toward: ballTarget, speed: 1.5, dt: dt)
    }

    private func moveBallLinear(toward t: CGPoint, speed: Double, dt: Double) {
        let dx = t.x - ball.x, dy = t.y - ball.y
        let d = hypot(dx, dy)
        let step = CGFloat(speed * dt)
        if d <= step || d < 0.0001 { ball = t } else { ball.x += dx / d * step; ball.y += dy / d * step }
    }

    func choose(_ choice: Choice) {
        guard phase == .paused, let m = moment else { return }
        ballOwner = .loose; flightReceiver = nil; flightPoint = ballTarget
        shotDelay = 0; concedePending = false
        homeTargets = [:]; awayTargets = [:]; stageBoost = 1
        scene = []; sceneIndex = 0; sceneTimer = 0; sceneGoalFollows = false
        replayLabel = nil; replayGoalShown = false
        let success = Double.random(in: 0...1) < choice.chance
        var text: String
        if success {
            rating += choice.ratingSuccess
            text = choice.successText
            if Double.random(in: 0...1) < choice.goalOnSuccess {
                pendingHomeGoal = true
                if choice.playerScores { playerGoals += 1; highlights.append("\(m.minute)' But de \(playerName)") }
                else if choice.playerAssists { assists += 1; highlights.append("\(m.minute)' Passe décisive de \(playerName)") }
                feed.insert("\(m.minute)' BUT ! \(choice.successText)", at: 0)
                showPopup("soccerball", "BUT !", choice.playerScores ? playerName : "Ton équipe", home: true, tone: .good)
                buildGoalScene(for: choice)
                queueCelebration(isHome: true, scorer: choice.playerScores ? playerName : "Diallo", minute: m.minute, delay: 99)
                text += " ⚽️"
            } else {
                feed.insert("\(m.minute)' \(choice.successText)", at: 0)
                ballTarget = keyKind == 2 ? CGPoint(x: 0.5, y: 0.55) : CGPoint(x: 0.5, y: 0.2)
                flightPoint = nil; flightReceiver = .home(MatchSim.playerIndex)
            }
        } else {
            rating += choice.ratingFail
            text = choice.failText
            if Double.random(in: 0...1) < choice.concedeOnFail {
                awayScore += 1
                text += " \(opponent) en profite et marque."
                highlights.append("\(m.minute)' \(opponent) marque après ton erreur")
                stageShot(homeScores: false)
                concedePending = true
                queueCelebration(isHome: false, minute: m.minute, delay: 2.3)
            } else {
                ballTarget = keyKind == 2 ? CGPoint(x: 0.5, y: 0.78) : CGPoint(x: 0.5, y: 0.6)
                var nearest = 8, nd = Double.greatestFiniteMagnitude
                for d in away where d.id != 0 { let dist = hypot(Double(ball.x - d.pos.x), Double(ball.y - d.pos.y)); if dist < nd { nd = dist; nearest = d.id } }
                flightPoint = nil; flightReceiver = .away(nearest)
            }
            feed.insert("\(m.minute)' \(choice.failText)", at: 0)
        }
        rating = min(10, max(3, rating))
        resolutionText = text
        if pendingHomeGoal && scene.isEmpty { homeScore += 1; pendingHomeGoal = false }
        phaseTimer = scene.isEmpty ? (pendingCelebration != nil ? 5.0 : 2.4) : scene.reduce(0) { $0 + $1.dur } + 2.8
        phase = .resolution
    }

    private func tickCelebration(_ dt: Double) {
        guard pendingCelebration != nil else { return }
        phaseClock += dt
        if phaseClock >= celebrationDelay { celebration = pendingCelebration; pendingCelebration = nil }
    }

    private func runScene(_ dt: Double) {
        let step = scene[sceneIndex]
        if sceneTimer <= 0 {
            sceneTimer = step.dur
            sceneStart = (home.map(\.pos), away.map(\.pos), ball)
            // Dernière étape : la frappe part vers le filet.
            if sceneIndex == scene.count - 1 && sceneGoalFollows { replayGoalShown = false }
        }
        sceneTimer -= dt
        let t = CGFloat(min(1, max(0, 1 - sceneTimer / step.dur)))
        let e = t * t * (3 - 2 * t) // easing doux
        func lerp(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * e, y: a.y + (b.y - a.y) * e) }
        for i in home.indices where i < sceneStart.home.count {
            if let target = step.home[i] { home[i].pos = lerp(sceneStart.home[i], target) }
        }
        for i in away.indices where i < sceneStart.away.count {
            if let target = step.away[i] { away[i].pos = lerp(sceneStart.away[i], target) }
        }
        ball = lerp(sceneStart.ball, step.ball)
        if sceneIndex == scene.count - 1 && sceneGoalFollows && t >= 0.85 && !replayGoalShown {
            replayGoalShown = true
            celebrationDelay = 0; phaseClock = 0
            if pendingHomeGoal { homeScore += 1; pendingHomeGoal = false }
        }
        if sceneTimer <= 0 { sceneIndex += 1; sceneTimer = 0 }
    }

    /// Chaque action réussie suivie d'un but a sa propre séquence : dribble
    /// en slalom puis frappe, passe puis tir du coéquipier, centre, course…
    private func buildGoalScene(for choice: Choice) {
        let p = MatchSim.playerIndex
        let me = home[p].pos
        let mate = 9
        let shooter = choice.playerScores ? p : mate
        let kind = ActionKind.of(choice: choice)
        let goalX = 0.5 + CGFloat.random(in: -0.07...0.07)
        let net = CGPoint(x: goalX, y: 0.015)
        let keeperDive = CGPoint(x: min(0.7, max(0.3, 1 - goalX + (goalX - 0.5) * -0.2)), y: 0.06)
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: min(0.95, max(0.05, x)), y: y) }
        var steps: [SceneStep] = []
        let shotPos = at(0.5 + (shooter == p ? 0 : -0.04), 0.17)
        func shoot(from pos: CGPoint) {
            steps.append(SceneStep(dur: 0.25, home: [shooter: pos], ball: pos))
            steps.append(SceneStep(dur: 0.6, home: [shooter: pos], away: [0: keeperDive], ball: net))
        }
        let other = shooter == p ? mate : p
        switch kind {
        case .dribble:
            let a = at(me.x - 0.14, me.y - 0.07), b = at(me.x + 0.12, me.y - 0.13), c = at(0.5, 0.2)
            for pt in [a, b, c] {
                steps.append(SceneStep(dur: 0.45, home: [shooter: pt], away: [2: at(pt.x + 0.08, pt.y + 0.07), 3: at(pt.x - 0.1, pt.y + 0.09)], ball: at(pt.x, pt.y - 0.02)))
            }
            shoot(from: at(c.x, 0.17))
        case .passMate, .shortPass:
            let recv = at(shooter == p ? 0.45 : 0.34, 0.21)
            steps.append(SceneStep(dur: 0.55, home: [other: at(other == p ? me.x : 0.6, other == p ? me.y : 0.3)], ball: at(recv.x, recv.y)))
            steps.append(SceneStep(dur: 0.5, home: [shooter: shotPos], ball: shotPos))
            shoot(from: shotPos)
        case .throughBall:
            let run = at(shooter == p ? 0.55 : 0.4, 0.15)
            steps.append(SceneStep(dur: 0.8, home: [shooter: run], away: [2: at(0.42, 0.3)], ball: run))
            shoot(from: run)
        case .run:
            let mid = at(me.x, max(0.3, me.y - 0.2))
            steps.append(SceneStep(dur: 0.7, home: [shooter: mid], ball: mid))
            steps.append(SceneStep(dur: 0.6, home: [shooter: shotPos], ball: shotPos))
            shoot(from: shotPos)
        case .hold:
            var spread: [Int: CGPoint] = [10: at(0.68, 0.16)]
            spread[mate] = at(0.35, 0.18)
            steps.append(SceneStep(dur: 0.6, home: spread, ball: me))
            steps.append(SceneStep(dur: 0.5, home: [shooter: shotPos], ball: shotPos))
            shoot(from: shotPos)
        case .tackle, .press, .dropBack:
            let win = at(me.x, me.y)
            steps.append(SceneStep(dur: 0.4, ball: win))
            steps.append(SceneStep(dur: 0.8, home: [p: at(0.5, 0.45)], ball: at(0.5, 0.45)))
            var finish: [Int: CGPoint] = [mate: at(0.4, 0.2)]
            finish[shooter] = shotPos
            steps.append(SceneStep(dur: 0.6, home: finish, ball: shotPos))
            shoot(from: shotPos)
        case .cross:
            let wing = at(0.9, 0.22)
            steps.append(SceneStep(dur: 0.6, home: [10: wing], ball: wing))
            steps.append(SceneStep(dur: 0.6, home: [shooter: at(0.5, 0.15)], ball: at(0.5, 0.15)))
            shoot(from: at(0.5, 0.15))
        case .shot:
            let pos = at(me.x, max(0.18, me.y - 0.04))
            steps.append(SceneStep(dur: 0.45, home: [shooter: pos], ball: pos))
            shoot(from: pos)
        }
        // Ralenti lisible : chaque étape est allongée.
        scene = steps.map { var st = $0; st.dur *= 1.6; return st }
        replayLabel = {
            switch kind {
            case .dribble: return "Ralenti · dribble puis frappe"
            case .passMate, .shortPass: return shooter == p ? "Ralenti · une-deux puis frappe" : "Ralenti · passe décisive"
            case .throughBall: return "Ralenti · passe en profondeur"
            case .run: return "Ralenti · course balle au pied"
            case .hold: return "Ralenti · temporisation puis frappe"
            case .tackle: return "Ralenti · tacle et contre éclair"
            case .press: return "Ralenti · pressing et contre"
            case .dropBack: return "Ralenti · récupération et contre"
            case .cross: return "Ralenti · centre dans la surface"
            case .shot: return "Ralenti · frappe"
            }
        }()
        sceneIndex = 0
        sceneTimer = 0
        sceneGoalFollows = true
    }

    /// Valeur espérée d'un choix : il arbitre entre la récompense (note,
    /// but, passe décisive) et le risque (note, but encaissé) pour que la
    /// simulation complète choisisse comme un joueur raisonnable.
    private func expectedValue(_ c: Choice) -> Double {
        let upside = c.ratingSuccess + c.goalOnSuccess * 1.6 + (c.playerScores ? 0.8 : 0) + (c.playerAssists ? 0.5 : 0)
        let downside = c.ratingFail - c.concedeOnFail * 1.2
        return c.chance * upside + (1 - c.chance) * downside
    }

    /// Termine le match immédiatement : les minutes restantes défilent sans
    /// animation et chaque moment clé est résolu par le choix le plus
    /// prometteur, jusqu'au coup de sifflet final.
    func simulateToEnd() {
        guard phase != .finished else { return }
        var iterations = 0
        while phase != .finished && iterations < 30_000 {
            iterations += 1
            if phase == .paused {
                guard let m = moment, let best = m.choices.max(by: { expectedValue($0) < expectedValue($1) }) else { break }
                choose(best)
            } else {
                tick(0.1)
            }
        }
        if phase != .finished {
            minute = 90
            phase = .finished
            feed.insert("90' Coup de sifflet final.", at: 0)
        }
        playerHasBall = ballOwner == .home(MatchSim.playerIndex)
    }

    /// Minutes réellement passées sur le terrain dans ce match.
    var actualMinutesPlayed: Int {
        if sentOff, let m = sentOffMinute {
            return coachIsSubstitute ? max(0, m - coachEntryMinute) : m
        }
        if coachIsSubstitute {
            return enteredAsSub ? max(0, 90 - coachEntryMinute) : 0
        }
        return playerOnPitch ? 90 : coachExitMinute
    }

    /// Entrée du remplaçant / sortie du titulaire quand la minute du coach arrive.
    private func updateSubstitution() {
        if coachIsSubstitute && !playerOnPitch && !enteredAsSub && minute >= Double(coachEntryMinute) {
            playerOnPitch = true
            enteredAsSub = true
            feed.insert("\(Int(minute))' Le coach te fait entrer !", at: 0)
            return
        }
        if !coachIsSubstitute && playerOnPitch && coachExitMinute < 90 && minute >= Double(coachExitMinute) {
            playerOnPitch = false
            feed.insert("\(Int(minute))' Le coach te remplace.", at: 0)
            if ballOwner == .home(MatchSim.playerIndex) {
                // Le ballon était dans tes pieds : un coéquipier proche le récupère.
                var best = 7, bd = Double.greatestFiniteMagnitude
                let mp = home[MatchSim.playerIndex].pos
                for d in home where d.id != MatchSim.playerIndex && d.id != 0 {
                    let dist = hypot(Double(mp.x - d.pos.x), Double(mp.y - d.pos.y))
                    if dist < bd { bd = dist; best = d.id }
                }
                ballOwner = .home(best)
                snapBallToCarrier()
                newWaypoint(for: ballOwner)
            }
        }
    }

    private func handBallToTeammate() {
        guard ballOwner == .home(MatchSim.playerIndex) else { return }
        var best = 7, bd = Double.greatestFiniteMagnitude
        let mp = home[MatchSim.playerIndex].pos
        for d in home where d.id != MatchSim.playerIndex && d.id != 0 {
            let dist = hypot(Double(mp.x - d.pos.x), Double(mp.y - d.pos.y))
            if dist < bd { bd = dist; best = d.id }
        }
        ballOwner = .home(best)
        snapBallToCarrier()
        newWaypoint(for: ballOwner)
    }

    /// Faute éventuelle de ton joueur : jaune, double jaune ou rouge direct.
    private func checkDiscipline() {
        let m = Int(minute)
        guard playerOnPitch, !sentOff, Double.random(in: 0...1) < 0.2 else {
            if popup == nil {
                let isHome = Bool.random()
                let team = isHome ? teamName : opponent
                feed.insert("\(m)' Faute de \(team).", at: 0)
                showPopup("hand.raised.fill", "Faute", team, home: isHome)
            }
            return
        }
        let r = Double.random(in: 0...1)
        if r < 0.015 * aggression {
            giveRed(direct: true)
        } else if r < 0.015 * aggression + 0.22 * aggression {
            yellowCards += 1
            rating = max(3, rating - 0.3)
            highlights.append("\(m)' Carton jaune pour \(playerName)")
            feed.insert("\(m)' Carton jaune pour \(playerName).", at: 0)
            if yellowCards >= 2 { giveRed(direct: false) }
            else { showPopup("rectangle.portrait.fill", "Carton jaune", playerName, home: true, tone: .yellow) }
        } else {
            feed.insert("\(m)' Faute de \(playerName), sans carton.", at: 0)
            showPopup("hand.raised.fill", "Faute", playerName, home: true)
        }
    }

    private func giveRed(direct: Bool) {
        let m = Int(minute)
        sentOff = true
        sentOffMinute = m
        playerOnPitch = false
        rating = max(3, rating - 1.5)
        highlights.append("\(m)' \(direct ? "Carton rouge" : "Second jaune, expulsion") pour \(playerName)")
        feed.insert("\(m)' \(direct ? "Carton rouge direct" : "Deuxième jaune, expulsé") : \(playerName) quitte le terrain.", at: 0)
        showPopup("rectangle.portrait.fill", direct ? "Carton rouge" : "Expulsion", direct ? playerName : "\(playerName) · 2e jaune", home: true, tone: .red)
        handBallToTeammate()
        // En infériorité : moins de buts pour toi, un peu plus pour l'adversaire.
        var kept: [ScriptEvent] = []
        for (i, e) in script.enumerated() {
            if i >= scriptIndex, case .ambientGoal(let h) = e.kind, h, Double.random(in: 0...1) < 0.5 { continue }
            kept.append(e)
        }
        script = kept
        if Double.random(in: 0...1) < 0.35, m < 85 {
            script.append(ScriptEvent(minute: Int.random(in: (m + 3)...88), kind: .ambientGoal(home: false)))
            script.sort { $0.minute < $1.minute }
        }
    }

    private func cosmeticEvent() {
        let isHome = Bool.random()
        let team = isHome ? teamName : opponent
        let m = Int(minute)
        let r = Double.random(in: 0...1)
        if r < 0.03 && !penaltySaveShown && m > 10 {
            penaltySaveShown = true
            feed.insert("\(m)' Penalty arrêté par le gardien de \(isHome ? opponent : teamName) !", at: 0)
            showPopup("hand.raised.fill", "Penalty arrêté !", "Le gardien de \(isHome ? opponent : teamName) repousse", home: !isHome, tone: isHome ? .bad : .good)
        } else if r < 0.28 {
            feed.insert("\(m)' Touche pour \(team).", at: 0)
            showPopup("arrow.left.and.right", "Touche", team, home: isHome)
        } else if r < 0.48 {
            feed.insert("\(m)' Coup franc pour \(team).", at: 0)
            showPopup("scope", "Coup franc", team, home: isHome)
        } else if r < 0.62 {
            feed.insert("\(m)' Faute de \(isHome ? opponent : teamName).", at: 0)
            showPopup("hand.raised.fill", "Faute", isHome ? opponent : teamName, home: !isHome)
        } else if r < 0.76 {
            feed.insert("\(m)' Six mètres pour \(isHome ? opponent : teamName).", at: 0)
            showPopup("arrow.up.to.line", "Six mètres", isHome ? opponent : teamName, home: !isHome)
        } else if r < 0.88 {
            feed.insert("\(m)' Hors-jeu de \(team).", at: 0)
            showPopup("flag.fill", "Hors-jeu", team, home: isHome)
        } else if m > 55 && (isHome ? subsHome : subsAway) < 3 {
            if isHome { subsHome += 1 } else { subsAway += 1 }
            feed.insert("\(m)' Remplacement chez \(team).", at: 0)
            showPopup("arrow.left.arrow.right", "Remplacement", team, home: isHome)
        }
    }

    func finalResult(season: Int, matchday: Int) -> MatchResult {
        var r = rating
        r += Double(homeScore - awayScore) * 0.15
        r = min(10, max(3, r))
        return MatchResult(season: season, matchday: matchday, opponent: opponent, goalsFor: homeScore, goalsAgainst: awayScore, playerGoals: playerGoals, assists: assists, rating: (r * 10).rounded() / 10, interactive: true, highlights: highlights, minutesPlayed: actualMinutesPlayed, yellowCards: yellowCards, redCard: sentOff ? true : nil)
    }

    // MARK: Movement — le ballon vit dans les pieds du porteur

    private func ownerPosition(_ owner: BallOwner) -> CGPoint {
        switch owner {
        case .home(let i): return home[i].pos
        case .away(let i): return away[i].pos
        case .loose: return ball
        }
    }

    /// Position du ballon aux pieds du porteur : juste devant lui, dans le sens
    /// de l'attaque (ton équipe vers le haut, l'adversaire vers le bas), avec un
    /// léger balancement de dribble.
    private func feetPosition(of owner: BallOwner) -> CGPoint {
        let p = ownerPosition(owner)
        if owner == .loose { return p }
        let l = max(0.001, hypot(feetDir.x, feetDir.y))
        let bob = sin(wander * 6) * 0.003
        return CGPoint(x: clamp01(p.x + feetDir.x / l * 0.024 + bob, 0.03, 0.97), y: clamp01(p.y + feetDir.y / l * 0.024, 0.03, 0.97))
    }

    private func snapBallToCarrier() {
        switch ballOwner {
        case .home, .away: ball = feetPosition(of: ballOwner)
        case .loose: break
        }
    }

    /// Mise en scène du moment clé : les acteurs sont placés là où le texte
    /// le raconte (dans la surface, devant ta défense, devant le mur…), le
    /// reste de l'équipe reprend sa forme de base décalée vers l'action.
    private func stageKeyMoment() {
        let p = MatchSim.playerIndex
        var h: [Int: CGPoint] = [:], a: [Int: CGPoint] = [:]
        let owner: BallOwner
        let spot: CGPoint
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        switch keyKind {
        case 0: // Face au gardien : dans la surface, un partenaire de chaque côté
            spot = pt(0.52, 0.19)
            h[p] = spot; h[9] = pt(0.30, 0.25); h[10] = pt(0.72, 0.17)
            a[0] = pt(0.50, 0.06); a[1] = pt(0.16, 0.20); a[2] = pt(0.36, 0.24); a[3] = pt(0.66, 0.24); a[4] = pt(0.86, 0.20)
            owner = .home(p)
        case 1: // Contre-attaque : récupéré au milieu, défense adverse haute
            spot = pt(0.48, 0.58)
            h[p] = spot; h[9] = pt(0.53, 0.38); h[10] = pt(0.26, 0.44); h[5] = pt(0.30, 0.52); h[6] = pt(0.70, 0.50); h[7] = pt(0.50, 0.66)
            a[1] = pt(0.16, 0.30); a[2] = pt(0.38, 0.28); a[3] = pt(0.66, 0.28); a[4] = pt(0.86, 0.30)
            owner = .home(p)
        case 2: // Danger : l'attaquant adverse fonce, tu es en couverture
            spot = pt(0.48, 0.60)
            a[9] = spot; a[10] = pt(0.68, 0.52)
            h[p] = pt(0.50, 0.70); h[2] = pt(0.36, 0.80); h[3] = pt(0.64, 0.80)
            owner = .away(9)
        default: // Coup franc : toi sur le ballon, le mur en face
            spot = pt(0.56, 0.26)
            h[p] = spot; h[7] = pt(0.40, 0.31)
            a[5] = pt(0.43, 0.19); a[6] = pt(0.51, 0.18); a[7] = pt(0.59, 0.19)
            a[0] = pt(0.50, 0.06); a[2] = pt(0.26, 0.22); a[3] = pt(0.74, 0.22)
            owner = .home(p)
        }
        stageTeams(owner: owner, spot: spot, actorsH: h, actorsA: a)
        ballTarget = spot
        dribbleTarget = spot
        stagingTimer = 2.0
        stageBoost = 1.8
    }

    /// Le porteur progresse vers l'avant dans son couloir (changement d'aile
    /// occasionnel) — jamais un point aléatoire de l'autre côté du terrain.
    private func newWaypoint(for owner: BallOwner) {
        let pos = ownerPosition(owner)
        switch owner {
        case .home:
            let rawAdvance = pos.y < 0.32 ? Double.random(in: 0.08...0.20) : Double.random(in: 0.14...0.30)
            let advance = rawAdvance * playStyle.dribbleAdvance
            var x = pos.x + CGFloat(Double.random(in: -0.26...0.26))
            if pos.y < 0.32 { x = CGFloat(Double.random(in: 0.30...0.70)) }
            dribbleTarget = CGPoint(x: min(0.92, max(0.08, x)), y: min(0.95, max(0.30, pos.y - CGFloat(advance))))
        case .away:
            let advance = pos.y > 0.68 ? Double.random(in: 0.08...0.20) : Double.random(in: 0.14...0.30)
            var x = pos.x + CGFloat(Double.random(in: -0.26...0.26))
            if pos.y > 0.68 { x = CGFloat(Double.random(in: 0.30...0.70)) }
            dribbleTarget = CGPoint(x: min(0.92, max(0.08, x)), y: min(0.70, max(0.05, pos.y + CGFloat(advance))))
        case .loose: break
        }
        let isHomeOwner: Bool
        if case .home = ballOwner { isHomeOwner = true } else { isHomeOwner = false }
        let carryMultiplier = isHomeOwner ? playStyle.carryFactor : 1.0
        carryTimer = Double.random(in: 1.6...3.2) * carryMultiplier / max(1, speed * 0.6)
    }

    /// Remise en jeu : chacun reprend sa place de départ, le ballon au rond central.
    private func kickoff(toHome: Bool) {
        resumeNormalPlay()
        for i in home.indices { home[i].pos = homeBase[i] }
        for i in away.indices { away[i].pos = awayBase[i] }
        home[7].pos = CGPoint(x: 0.5, y: 0.53)
        away[7].pos = CGPoint(x: 0.5, y: 0.47)
        ballOwner = toHome ? .home(7) : .away(7)
        attackSideHome = toHome
        flightReceiver = nil; flightPoint = nil
        feetDir = CGPoint(x: 0, y: toHome ? -1 : 1)
        ball = ownerPosition(ballOwner)
        snapBallToCarrier()
        newWaypoint(for: ballOwner)
    }

    private func assignNearestOwner() {
        var best: BallOwner = ballOwner
        var bestDist = Double.greatestFiniteMagnitude
        for d in home { let dist = hypot(ball.x - d.pos.x, ball.y - d.pos.y); if dist < bestDist { bestDist = dist; best = .home(d.id) } }
        for d in away { let dist = hypot(ball.x - d.pos.x, ball.y - d.pos.y); if dist < bestDist { bestDist = dist; best = .away(d.id) } }
        ballOwner = best
        flightReceiver = nil; flightPoint = nil
        snapBallToCarrier()
        newWaypoint(for: best)
    }

    /// Après un temps de portage : passe à un coéquipier, perte de balle, ou on continue.
    private func endOfCarry() {
        var roll = Double.random(in: 0...1)
        let cp = ownerPosition(ballOwner)
        switch ballOwner {
        case .home: if cp.y < 0.38 { roll = Double.random(in: 0.2...0.6) }
        case .away: if cp.y > 0.62 { roll = Double.random(in: 0.2...0.6) }
        case .loose: break
        }
        switch ballOwner {
        case .home(let carrier):
            if roll < 0.15 {
                // Perte de balle : l'adversaire le plus proche récupère la passe ratée.
                var best = 0, bd = Double.greatestFiniteMagnitude
                for d in away { let dist = hypot(ball.x - d.pos.x, ball.y - d.pos.y); if dist < bd { bd = dist; best = d.id } }
                ballOwner = .loose; flightReceiver = .away(best); flightPoint = nil
            } else if roll < playStyle.passThreshold {
                ballOwner = .loose; flightReceiver = .home(bestPassTarget(from: carrier, isHome: true)); flightPoint = nil
            } else { newWaypoint(for: ballOwner) }
        case .away(let carrier):
            if roll < 0.15 {
                var best = 0, bd = Double.greatestFiniteMagnitude
                for d in home { let dist = hypot(ball.x - d.pos.x, ball.y - d.pos.y); if dist < bd { bd = dist; best = d.id } }
                ballOwner = .loose; flightReceiver = .home(best); flightPoint = nil
            } else if roll < 0.82 {
                ballOwner = .loose; flightReceiver = .away(bestPassTarget(from: carrier, isHome: false)); flightPoint = nil
            } else { newWaypoint(for: ballOwner) }
        case .loose: break
        }
    }

    /// La passe vise un coéquipier utile : bien placé vers l'avant et pas trop
    /// loin. Ton joueur reçoit un bonus pour rester impliqué dans le jeu.
    private func bestPassTarget(from carrier: Int, isHome: Bool) -> Int {
        let dots = isHome ? home : away
        let cp = dots[carrier].pos
        var best = carrier == 7 ? 6 : 7, bestScore = -Double.greatestFiniteMagnitude
        for d in dots where d.id != carrier && d.id != 0 {
            if isHome && !playerOnPitch && d.id == MatchSim.playerIndex { continue } // pas de passe vers le banc
            let progress = isHome ? Double(cp.y - d.pos.y) : Double(d.pos.y - cp.y)
            let dist = hypot(Double(cp.x - d.pos.x), Double(cp.y - d.pos.y))
            let fwdWeight = isHome ? playStyle.forwardWeight : 2.4
            let distPenalty = isHome ? playStyle.distancePenalty : 1.1
            var score = progress * fwdWeight - dist * distPenalty + Double.random(in: 0...0.4)
            if isHome && playStyle == .direct && d.id >= 9 { score += max(0, progress) * 1.2 } // longs ballons sur les attaquants
            if isHome && d.id == MatchSim.playerIndex { score += 0.35 }
            if score > bestScore { bestScore = score; best = d.id }
        }
        return best
    }

    private func moveBallPlay(_ dt: Double) {
        switch ballOwner {
        case .home, .away:
            snapBallToCarrier()
            carryTimer -= dt
            let carrierPos = ownerPosition(ballOwner)
            let reached = hypot(carrierPos.x - dribbleTarget.x, carrierPos.y - dribbleTarget.y) < 0.07
            if carryTimer <= 0 || reached { endOfCarry() }
        case .loose:
            if let receiver = flightReceiver {
                let target = ownerPosition(receiver)
                moveBallLinear(toward: target, speed: 0.95 * speed, dt: dt)
                if hypot(ball.x - target.x, ball.y - target.y) < 0.035 {
                    ballOwner = receiver; flightReceiver = nil
                    snapBallToCarrier(); newWaypoint(for: receiver)
                }
            } else if let point = flightPoint {
                moveBallLinear(toward: point, speed: 1.4 * speed, dt: dt)
            }
        }
    }

    private func moveBall(toward t: CGPoint, rate: Double, dt: Double) {
        let k = min(1, rate * dt)
        ball.x += (t.x - ball.x) * k
        ball.y += (t.y - ball.y) * k
    }

    // MARK: Style de jeu
    //
    // Chaque équipe garde sa forme : le bloc entier translate vers le ballon
    // (verticalement surtout), la largeur s'ouvre en attaque et se resserre
    // en défense, et chaque ligne ne bouge que dans son couloir. Sans le
    // ballon : pressing des deux joueurs les plus proches, les autres restent
    // entre le ballon et leur but. Avec le ballon : les coéquipiers offrent
    // des lignes de passe et des appels vers l'avant au lieu de suivre le porteur.

    private func roleFactor(_ i: Int) -> CGFloat {
        switch i {
        case 0: return 0.12          // gardien : presque fixe
        case 1...4: return 0.55      // défense
        case 5...7: return 0.85      // milieu
        case 8: return 1.0           // ton joueur, milieu offensif
        default: return 1.18         // attaquants
        }
    }

    private func clamp01(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(hi, max(lo, v)) }

    /// Position cible d'un joueur, raisonnée en « profondeur » d : 0 = son propre but,
    /// 1 = le but adverse. Ainsi les deux équipes obéissent aux mêmes règles, et chaque
    /// ligne reste dans sa zone (défenseurs derrière, attaquants devant, jamais mélangés).
    /// Retourne la cible et un facteur de vitesse.
    private func targetFor(teamHome: Bool, i: Int, base: CGPoint, pos: CGPoint) -> (CGPoint, Double) {
        if let o = (teamHome ? homeTargets : awayTargets)[i] { return (o, 1.0) }
        let isCarrier = teamHome ? ballOwner == .home(i) : ballOwner == .away(i)
        if isCarrier { return (dribbleTarget, 1.1) }
        if teamHome && i == MatchSim.playerIndex && !playerOnPitch {
            return (CGPoint(x: 0.07, y: 0.52), 0.8) // le banc, sur la ligne de touche
        }
        let receiver = teamHome ? flightReceiver == .home(i) : flightReceiver == .away(i)
        if receiver { return (ball, 1.2) }

        func depth(_ p: CGPoint) -> CGFloat { teamHome ? 1 - p.y : p.y }
        func toPt(_ x: CGFloat, _ d: CGFloat) -> CGPoint { CGPoint(x: clamp01(x, 0.04, 0.96), y: teamHome ? 1 - d : d) }

        let attacking: Bool
        switch ballOwner {
        case .home: attacking = teamHome
        case .away: attacking = !teamHome
        case .loose: attacking = attackSideHome == teamHome
        }
        let style = teamHome ? playStyle : nil
        let role = roleFactor(i)
        let baseD = depth(base)
        let bd = depth(ball)
        let cPos: CGPoint = ballOwner == .loose ? ball : ownerPosition(ballOwner)
        let cd = depth(cPos)

        if i == 0 { // gardien : sur sa ligne, suit le couloir du ballon
            return (toPt(0.5 + (ball.x - 0.5) * 0.35, bd < 0.22 ? 0.09 : 0.07), 1.0)
        }

        var shift = clamp01((bd - 0.5) * 0.30, -0.14, 0.16) * role
        shift += (attacking ? (style?.attackPush ?? 0.045) : (style?.defendPush ?? -0.035)) * role
        let width: CGFloat = attacking ? (style?.attackWidth ?? 1.14) : (style?.defendWidth ?? 0.88)
        var tx = 0.5 + ((base.x + (ball.x - 0.5) * 0.10) - 0.5) * width
        var td = baseD + shift
        var f = 0.85

        if attacking {
            let fullbackPush: CGFloat = teamHome ? (playStyle == .direct ? 0.14 : playStyle == .possession ? 0.05 : 0.07) : 0.09
            if i == 1 || i == 4 { td += fullbackPush; tx += (base.x < 0.5 ? -0.04 : 0.04) }
            let pivotGap: CGFloat = teamHome && playStyle == .possession ? 0.12 : 0.16
            if i == 5 || i == 6 { td = cd - pivotGap }
            if i == 7 { tx = cPos.x + (base.x - cPos.x) * 0.4 }
            if i >= 9 {
                td += style?.forwardStretch ?? 0.09
                let sameSide = (base.x - 0.5) * (cPos.x - 0.5) > 0
                tx += sameSide ? (base.x < 0.5 ? -0.03 : 0.03) : (0.5 - base.x) * 0.25
            }
            if teamHome && i == MatchSim.playerIndex {
                let lane = CGFloat(sin(wander * 0.22)) * 0.16
                tx = cPos.x + (base.x - cPos.x) * 0.3 + lane
                let ahead: CGFloat = playStyle == .counter ? 0.28 : playStyle == .direct ? 0.24 : 0.20
                td = clamp01(cd + ahead, 0.38, 0.78)
                f = 0.95
            }
        } else {
            let dots = teamHome ? home : away
            let sorted = dots.filter { $0.id != 0 }.sorted { hypot(Double($0.pos.x - cPos.x), Double($0.pos.y - cPos.y)) < hypot(Double($1.pos.x - cPos.x), Double($1.pos.y - cPos.y)) }
            var pressers = sorted.prefix(min(2, style?.pressCount ?? 2)).filter { hypot(Double($0.pos.x - cPos.x), Double($0.pos.y - cPos.y)) < 0.38 }.map(\.id)
            if teamHome && playStyle == .counter && cd >= 0.38 { pressers = [] } // bloc bas : pressing seulement près de ton but
            if pressers.contains(i) {
                tx = cPos.x; td = cd - 0.035
                f = 1.05
            } else {
                tx += (cPos.x - tx) * 0.16
                td -= 0.02
                if teamHome && i == MatchSim.playerIndex {
                    tx = base.x + (cPos.x - base.x) * 0.35
                    td = clamp01((baseD + shift) * 0.55 + (cd - 0.09) * 0.45, 0.15, 0.62)
                    f = 0.95
                }
            }
        }
        // Chaque ligne reste dans sa zone : défense derrière, attaque devant.
        switch i {
        case 1...4: td = clamp01(td, 0.12, min(0.50, bd + 0.06))
        case 5...7: td = clamp01(td, 0.30, 0.76)
        case 8: td = clamp01(td, 0.28, 0.78)
        default: td = clamp01(td, 0.34, 0.80)
        }
        let j = CGFloat(sin(wander * 0.9 + Double(i + (teamHome ? 0 : 40)))) * 0.004
        return (toPt(tx + j, td), f)
    }

    private func maxSpeed(_ i: Int) -> CGFloat {
        switch i { case 0: return 0.09; case 1...4: return 0.15; case 5...7: return 0.17; default: return 0.19 }
    }

    /// Chaque joueur accélère vers sa cible avec une vitesse maximale (aucun saut) et freine à l'arrivée.
    private func steer(_ dots: [Dot], _ vel: [CGPoint], teamHome: Bool, dt: Double) -> ([Dot], [CGPoint]) {
        var d = dots, v = vel
        let dtc = CGFloat(dt)
        for i in d.indices {
            let base = teamHome ? homeBase[i] : awayBase[i]
            let (t, f) = targetFor(teamHome: teamHome, i: i, base: base, pos: d[i].pos)
            let dx = t.x - d[i].pos.x, dy = t.y - d[i].pos.y
            let dist = hypot(dx, dy)
            let vmax = maxSpeed(i) * CGFloat(f) * stageBoost
            let ds = min(vmax, dist * 2.6)
            let desired = dist > 0.002 ? CGPoint(x: dx / dist * ds, y: dy / dist * ds) : .zero
            var dvx = desired.x - v[i].x, dvy = desired.y - v[i].y
            let dv = hypot(dvx, dvy), maxDv = 0.75 * stageBoost * dtc
            if dv > maxDv { dvx *= maxDv / dv; dvy *= maxDv / dv }
            v[i].x += dvx; v[i].y += dvy
            d[i].pos.x = clamp01(d[i].pos.x + v[i].x * dtc, 0.02, 0.98)
            d[i].pos.y = clamp01(d[i].pos.y + v[i].y * dtc, 0.02, 0.98)
        }
        return (d, v)
    }

    private func movePlayers(_ dt: Double) {
        switch ballOwner {
        case .home: attackSideHome = true
        case .away: attackSideHome = false
        case .loose:
            if case .home? = flightReceiver { attackSideHome = true }
            if case .away? = flightReceiver { attackSideHome = false }
        }
        let n = max(1, Int(speed.rounded()))
        for _ in 0..<n {
            let h = steer(home, homeVel, teamHome: true, dt: dt)
            let a = steer(away, awayVel, teamHome: false, dt: dt)
            home = h.0; homeVel = h.1; away = a.0; awayVel = a.1
            separatePlayers()
        }
        // Le ballon dribblé reste du côté où court le porteur (sans à-coup).
        var v = CGPoint.zero
        var fwd: CGFloat = -1
        switch ballOwner {
        case .home(let i): v = homeVel[i]
        case .away(let i): v = awayVel[i]; fwd = 1
        case .loose: return
        }
        let s = hypot(v.x, v.y)
        let tgt = s > 0.03 ? CGPoint(x: v.x / s, y: v.y / s) : CGPoint(x: 0, y: fwd)
        let k = CGFloat(min(1, 8 * dt))
        feetDir.x += (tgt.x - feetDir.x) * k
        feetDir.y += (tgt.y - feetDir.y) * k
    }

    /// Personne ne se marche dessus : écart minimal entre coéquipiers et avec les adversaires.
    private func separatePlayers() {
        var pts = home.map(\.pos) + away.map(\.pos)
        let n = home.count
        for a in pts.indices {
            for b in (a + 1)..<pts.count {
                let md: CGFloat = (a < n) == (b < n) ? 0.075 : 0.065
                let dx = pts[b].x - pts[a].x, dy = pts[b].y - pts[a].y
                let d = hypot(dx, dy)
                if d > 0.001 && d < md {
                    let push = (md - d) * 0.5, ux = dx / d, uy = dy / d
                    pts[a].x -= ux * push; pts[a].y -= uy * push
                    pts[b].x += ux * push; pts[b].y += uy * push
                }
            }
        }
        for i in home.indices { home[i].pos = pts[i] }
        for i in away.indices { away[i].pos = pts[n + i] }
    }
}

// MARK: - Simulation rapide (un match sur deux)

enum QuickMatch {
    static func play(attrs: Attributes, energyFactor: Double, opponent: String, teamStrength: Int, oppStrength: Int, season: Int, matchday: Int, name: String, playStyle: PlayStyle = .possession, coachPct: Int = 100, aggression: Double = 1) -> MatchResult {
        // Temps de jeu selon la relation avec le coach (même règle que le match 2D).
        let pct = min(100, max(0, coachPct))
        let planned = Int((Double(pct) * 90 / 100).rounded())
        let isSub = pct < 50
        let entry = isSub ? max(45, 90 - planned) : 0
        let exit = isSub ? 90 : planned
        let playFactor = planned == 0 ? 0.0 : max(0.25, Double(planned) / 90)
        let diff = Double(teamStrength - oppStrength)
        func poisson(_ lambda: Double) -> Int {
            let l = exp(-max(0.1, lambda))
            var k = 0
            var p = 1.0
            repeat { k += 1; p *= Double.random(in: 0...1) } while p > l
            return min(5, k - 1)
        }
        let gf = poisson((1.2 + diff * 0.05) * playStyle.quickAttackFactor)
        let ga = poisson((1.0 - diff * 0.05) * playStyle.quickDefendFactor)
        var playerGoals = 0
        var assists = 0
        var highlights: [String] = []
        var minutes: [Int] = (0..<gf).map { _ in Int.random(in: 3...89) }.sorted()
        var shotP = min(0.6, 0.1 + Double(attrs.shot) / 300) * energyFactor * playFactor
        var passP = min(0.5, 0.08 + Double(attrs.pass) / 350) * energyFactor * playFactor
        switch playStyle {
        case .possession: passP *= 1.3   // jeu de passes, plus de passes décisives
        case .counter: shotP *= 1.25; passP *= 1.15 // transitions nettes
        case .direct: shotP *= 1.2      // frappes sur les longs ballons
        }
        for m in minutes {
            let roll = Double.random(in: 0...1)
            let mm = isSub ? max(m, entry + 1) : min(m, max(1, exit))
            if roll < shotP { playerGoals += 1; highlights.append("\(mm)' But de \(name)") }
            else if roll < shotP + passP { assists += 1; highlights.append("\(mm)' Passe décisive de \(name)") }
            else { highlights.append("\(m)' But de ton équipe") }
        }
        minutes = (0..<ga).map { _ in Int.random(in: 3...89) }.sorted()
        for m in minutes { highlights.append("\(m)' But de \(opponent)") }
        highlights.sort { (Int($0.split(separator: "'").first ?? "0") ?? 0) < (Int($1.split(separator: "'").first ?? "0") ?? 0) }
        var rating = 5.8 + Double.random(in: -0.6...0.9) + Double(playerGoals) * 1.1 + Double(assists) * 0.8 + Double(gf - ga) * 0.15
        rating += (energyFactor - 0.92) * 2
        var yellows = 0
        var red = false
        var played = planned
        if planned > 0 {
            let cm = Int.random(in: 10...85)
            let r = Double.random(in: 0...1)
            let pf = playFactor
            if r < 0.012 * aggression * pf {
                red = true; played = max(1, min(planned, cm)); rating -= 1.5
                highlights.append("\(cm)' Carton rouge pour \(name)")
            } else if r < (0.012 + 0.2) * aggression * pf {
                yellows = 1; rating -= 0.3
                highlights.append("\(cm)' Carton jaune pour \(name)")
                if Double.random(in: 0...1) < 0.04 {
                    yellows = 2; red = true; played = max(1, min(planned, cm + 15)); rating -= 1.5
                    highlights.append("\(min(89, cm + 15))' Second jaune, expulsion pour \(name)")
                }
            }
        }
        rating = min(10, max(3, rating))
        var res = MatchResult(season: season, matchday: matchday, opponent: opponent, goalsFor: gf, goalsAgainst: ga, playerGoals: playerGoals, assists: assists, rating: (rating * 10).rounded() / 10, interactive: false, highlights: highlights, minutesPlayed: played)
        res.yellowCards = yellows
        res.redCard = red ? true : nil
        return res
    }
}
