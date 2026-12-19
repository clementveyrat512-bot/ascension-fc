import Foundation

extension GameStore {
    /// Données de démonstration pour les captures App Store (scénario "app-store" seulement).
    func seedScreenshotDemo() {
        guard RorkScreenshotMode.scenario == "app-store" else { return }
        if RorkScreenshotMode.target == "onboarding" {
            resetCareer()
            return
        }
        startCareer(name: "Lucas Moreau")
        for _ in 0..<6 {
            _ = train(.shot)
            _ = train(.pass)
            let s = state
            let r = QuickMatch.play(attrs: s.attributes, energyFactor: 1, opponent: s.nextOpponent,
                                    teamStrength: s.club.opponentStrength + 6, oppStrength: s.club.opponentStrength,
                                    season: s.season, matchday: s.matchday, name: s.name, playStyle: .possession)
            apply(r)
        }
        state.injury = nil
        state.energy = 88
        state.sessionsThisMatchday = 0
        save()
    }
}
