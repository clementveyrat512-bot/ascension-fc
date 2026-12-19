import SwiftUI

struct EffectChip: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let positive: Bool
}

extension GameStore {
    // MARK: Calendrier de compétitions

    /// Journées (0-based) où le match est un match de coupe.
    private static let cupMatchdays: Set<Int> = [3, 8, 13, 17]

    var isCupWeek: Bool { Self.cupMatchdays.contains(state.matchday) }

    var competitionLabel: String {
        if isCupWeek { return state.clubTier >= 5 ? "Ligue des champions" : state.clubCountry.cupName }
        return "Championnat"
    }

    // MARK: Choix de la semaine

    var weekKey: Int { state.season * 100 + state.matchday }

    var pendingEventList: [WeekEvent] {
        guard state.eventsWeek == weekKey, !state.seasonFinished else { return [] }
        return (state.pendingEvents ?? []).compactMap { EventDeck.event($0) }
    }

    var weekEventTotal: Int { state.eventsTotal ?? 0 }

    /// Choix déjà faits cette semaine, pour le récapitulatif avant le match.
    var weekDecisionsList: [WeekDecisionRecord] {
        guard state.weekDecisionsKey == weekKey else { return [] }
        return state.weekDecisions ?? []
    }

    /// Un événement contextuel est-il pertinent maintenant ?
    private func isEligible(_ id: Int) -> Bool {
        let s = state
        let lastPlayed = s.results.first { $0.absence == nil }
        switch id {
        case 101, 102, 103: return s.injury != nil
        case 104: return s.injury != nil || s.isSuspended
        case 105: return s.injury == nil && !s.isSuspended && s.coachRelation < 50
        case 106: return s.clubCountry != s.homeCountry
        case 107: return s.clubCountry != s.homeCountry && s.adaptationValue < 100
        case 108, 109: return s.adaptationValue < 100
        case 110: return (lastPlayed?.rating ?? 10) <= 5.6
        case 111: return s.coachRelation < 65 && !s.isAcademy
        case 112: return (9...11).contains(s.matchday)
        case 113: return (s.clubInterest ?? [:]).values.max() ?? 0 >= 65
        case 114: return (s.results.first?.yellowCards ?? 0) > 0 || s.results.first?.redCard == true
        case 117: return (lastPlayed?.rating ?? 0) >= 7.5
        case 121, 127: return s.age <= 18
        case 125: return s.energy < 50
        default: return false
        }
    }

    /// 3 choix en semaine de championnat, 2 en semaine de coupe. Un choix contextuel
    /// (blessure, suspension, nouveau club…) est privilégié, les catégories varient.
    func prepareWeek() {
        guard hasPlayer, !state.seasonFinished, state.eventsWeek != weekKey else { return }
        var seen = state.seenEvents ?? []
        var picks: [Int] = []
        var cats: [String] = []
        func cat(_ id: Int) -> String { EventDeck.event(id)?.category ?? "" }
        if isCupWeek, let cup = EventDeck.cupIDs.filter({ !seen.contains($0) }).randomElement() ?? EventDeck.cupIDs.randomElement() {
            picks.append(cup); cats.append(cat(cup))
        }
        let target = isCupWeek ? 2 : 3
        let forced = state.injury != nil || state.isSuspended || state.adaptationValue < 100
        let ctx = EventDeckNew.contextIDs.filter { isEligible($0) && !seen.contains($0) }
        if let c = ctx.randomElement(), forced || Double.random(in: 0...1) < 0.75, picks.count < target {
            picks.append(c); cats.append(cat(c))
        }
        var recent = state.recentCategories ?? []
        var pool = EventDeck.regularIDs.filter { !seen.contains($0) && !picks.contains($0) && !recent.contains(cat($0)) && !cats.contains(cat($0)) }
        while picks.count < target {
            if pool.isEmpty {
                pool = EventDeck.regularIDs.filter { !picks.contains($0) && !cats.contains(cat($0)) && !seen.suffix(10).contains($0) }
            }
            if pool.isEmpty { pool = EventDeck.regularIDs.filter { !picks.contains($0) } }
            guard let id = pool.randomElement() else { break }
            picks.append(id); cats.append(cat(id))
            pool.removeAll { $0 == id || cat($0) == cat(id) }
        }
        seen.append(contentsOf: picks)
        if seen.count > 40 { seen.removeFirst(seen.count - 40) }
        recent.append(contentsOf: cats)
        if recent.count > 4 { recent.removeFirst(recent.count - 4) }
        state.recentCategories = recent
        state.eventsWeek = weekKey
        state.pendingEvents = picks
        state.eventsTotal = picks.count
        state.seenEvents = seen
        state.weekDecisionsKey = weekKey
        state.weekDecisions = []
        save()
    }

    /// Applique un choix, le mémorise pour le récapitulatif avant match et renvoie le texte de résultat + les effets à afficher.
    func choose(_ event: WeekEvent, right: Bool) -> (text: String, chips: [EffectChip]) {
        let opt = right ? event.right : event.left
        let fx = opt.fx
        // Popularité : les jauges ne bougent que sur les choix exposés au public
        // (médias, réseaux, supporters) — shooting, visite à l'hôpital, dédicaces…
        var chips: [EffectChip] = []
        var records: [WeekEffectRecord] = []

        func record(_ kind: String, _ text: String, _ hex: UInt32, _ positive: Bool, _ amount: Int) {
            chips.append(EffectChip(text: text, color: Color(hex: hex), positive: positive))
            records.append(WeekEffectRecord(kind: kind, text: text, colorHex: hex, positive: positive, amount: amount))
        }

        func attr(_ a: Attr, _ amount: Double, _ hex: UInt32) {
            guard amount > 0 else { return }
            let before = state.attributes[a]
            _ = addProgress(a, amount)
            let gained = state.attributes[a] - before
            record(a.rawValue, gained > 0 ? "+\(gained) \(a.label)" : "\(a.label) en progrès", hex, true, gained)
        }
        attr(.speed, fx.speed, 0x3DDC84)
        attr(.shot, fx.shot, 0xFF5FA2)
        attr(.pass, fx.pass, 0xFF9F3A)
        attr(.physical, fx.physical, 0xA55CFF)

        if fx.energy != 0 {
            let cap = state.injury?.energyCap ?? 100
            let before = state.energy
            state.energy = max(0, min(cap, state.energy + fx.energy))
            let delta = state.energy - before
            record("energy", "\(delta > 0 ? "+" : "")\(delta) % énergie", 0x4DA3FF, delta > 0, delta)
        }
        if fx.media != 0 {
            let before = state.popularity.media
            state.popularity.media = clamp(state.popularity.media + fx.media)
            let delta = state.popularity.media - before
            record("media", "\(delta > 0 ? "+" : "")\(delta) Médias", 0x4DA3FF, delta > 0, delta)
        }
        if fx.social != 0 {
            let before = state.popularity.social
            state.popularity.social = clamp(state.popularity.social + fx.social)
            let delta = state.popularity.social - before
            record("social", "\(delta > 0 ? "+" : "")\(delta) Réseaux", 0xFF5FA2, delta > 0, delta)
        }
        if fx.fans != 0 {
            let before = state.popularity.fans
            state.popularity.fans = clamp(state.popularity.fans + fx.fans)
            let delta = state.popularity.fans - before
            record("fans", "\(delta > 0 ? "+" : "")\(delta) Supporters", 0xFF9F3A, delta > 0, delta)
        }
        if fx.coach != 0 {
            let before = state.coachRelation
            state.coachRelation = clamp(state.coachRelation + fx.coach)
            let delta = state.coachRelation - before
            if delta != 0 {
                record("coach", "\(delta > 0 ? "+" : "")\(delta)% Coach", delta > 0 ? 0x1ED6C8 : 0xFF5C6C, delta > 0, delta)
                state.coachHistory.insert(CoachNote(text: "\(event.title) · \(opt.label)", delta: delta, matchday: state.matchday, season: state.season), at: 0)
                if state.coachHistory.count > 15 { state.coachHistory.removeLast(state.coachHistory.count - 15) }
            }
        }
        if fx.morale != 0 {
            let before = state.moraleValue
            state.morale = clamp(before + fx.morale)
            let delta = state.moraleValue - before
            record("morale", "\(delta > 0 ? "+" : "")\(delta) Moral", delta > 0 ? 0x1ED6C8 : 0xFF5C6C, delta > 0, delta)
        }
        if fx.rep != 0 {
            let before = state.reputationValue
            state.reputation = clamp(before + fx.rep)
            let delta = state.reputationValue - before
            record("rep", "\(delta > 0 ? "+" : "")\(delta) Réputation", delta > 0 ? 0xFFC933 : 0xFF5C6C, delta > 0, delta)
        }
        if fx.cash != 0 {
            let mult = max(1, Int(state.club.priceMultiplier))
            let amount = fx.cash * mult
            state.cash += amount
            record("cash", "+\(euros(amount))", 0x3DDC84, true, amount)
        }
        if fx.media + fx.social + fx.fans >= 4 || fx.media >= 4 {
            addBuzz(event.title, max(1, fx.media + fx.social))
        }
        // Mémorise le choix pour le récapitulatif lu juste avant le match.
        let decision = WeekDecisionRecord(eventID: event.id, title: event.title, category: event.category,
                                          choiceLabel: opt.label, choiceSymbol: opt.symbol,
                                          result: opt.result, effects: records)
        if state.weekDecisionsKey == weekKey {
            state.weekDecisions?.append(decision)
        } else {
            state.weekDecisionsKey = weekKey
            state.weekDecisions = [decision]
        }
        state.pendingEvents?.removeAll { $0 == event.id }
        save()
        return (opt.result, chips)
    }
}
