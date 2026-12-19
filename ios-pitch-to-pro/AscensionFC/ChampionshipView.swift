import SwiftUI

/// Rubrique Championnat : classement, calendrier, meilleurs buteurs et passeurs.
struct ChampionshipView: View {
    @Environment(GameStore.self) private var store
    @State private var section: Section = .classement

    enum Section: String, CaseIterable {
        case classement = "Classement"
        case calendrier = "Calendrier"
        case buteurs = "Buteurs"
        case passeurs = "Passeurs"
    }

    var body: some View {
        ZStack {
            Theme.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    sectionPicker
                    switch section {
                    case .classement: classement
                    case .calendrier: calendrier
                    case .buteurs: scorers(goals: true)
                    case .passeurs: scorers(goals: false)
                    }
                }
                .padding(20)
            }
        }
        .onAppear { store.ensureLeague() }
    }

    /// Sélecteur de rubrique en boutons explicites (aucune ambiguïté de mapping).
    private var sectionPicker: some View {
        HStack(spacing: 4) {
            ForEach(Section.allCases, id: \.self) { s in
                Button(s.rawValue) { section = s }
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .font(.subheadline.weight(section == s ? .bold : .semibold))
                    .foregroundStyle(section == s ? Color(hex: 0x0B1410) : Theme.secondary)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(section == s ? Theme.accent.opacity(0.85) : Theme.surfaceHigh.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(4)
        .background(Theme.surface.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: En-tête

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CHAMPIONNAT").font(.caption.weight(.heavy)).tracking(2.5).foregroundStyle(Theme.accent)
            Text(store.leagueName)
                .font(.title.weight(.heavy)).foregroundStyle(Theme.text)
                .lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 8) {
                pill("Saison \(store.seasonLabel)", icon: "calendar")
                if let pos = store.userLeaguePosition {
                    pill("Tu es \(ordinal(pos)) avec \(store.state.club.name)", icon: "trophy.fill", gold: true)
                } else {
                    pill(store.state.club.name, icon: "shield.fill")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func pill(_ text: String, icon: String, gold: Bool = false) -> some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.bold))
            .foregroundStyle(gold ? Theme.accent : Theme.secondary)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background((gold ? Theme.accent : Theme.surfaceHigh).opacity(gold ? 0.18 : 0.9), in: Capsule())
    }

    private func ordinal(_ n: Int) -> String { n == 1 ? "1er" : "\(n)e" }

    // MARK: Classement

    private var classement: some View {
        let table = store.leagueTableSorted
        return VStack(alignment: .leading, spacing: 0) {
            if table.isEmpty {
                emptyText("Le classement se remplira dès ton premier match de championnat.")
            } else {
                HStack(spacing: 0) {
                    Text("#").frame(width: 28, alignment: .leading)
                    Text("Équipe").frame(maxWidth: .infinity, alignment: .leading)
                    headerCol("J"); headerCol("V"); headerCol("N"); headerCol("D")
                    headerCol("Diff"); headerCol("Pts")
                }
                .font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
                .padding(.bottom, 8)
                ForEach(Array(table.enumerated()), id: \.element.team) { idx, row in
                    standingsRow(pos: idx + 1, row: row, isLast: idx == table.count - 1)
                }
                HStack(spacing: 6) {
                    legendDot(Theme.accent, "Championnat")
                    legendDot(Theme.danger, "Relégation")
                }
                .padding(.top, 10)
            }
        }
        .card()
    }

    private func headerCol(_ t: String) -> some View {
        Text(t).frame(width: 26, alignment: .trailing)
    }

    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(c).frame(width: 8, height: 8)
            Text(t).font(.caption2).foregroundStyle(Theme.secondary)
        }
    }

    private func standingsRow(pos: Int, row: LeagueTeamRecord, isLast: Bool) -> some View {
        let isUser = row.team == store.state.club.name
        let zoneColor: Color = pos == 1 ? Theme.accent : (pos > store.leagueTableSorted.count - 2 && store.leagueTableSorted.count > 3 ? Theme.danger : Theme.surfaceHigh)
        return HStack(spacing: 0) {
            ZStack {
                Circle().fill(zoneColor.opacity(pos == 1 ? 1 : (zoneColor == Theme.danger ? 0.25 : 0.55)))
                    .frame(width: 22, height: 22)
                Text("\(pos)").font(.caption2.weight(.heavy))
                    .foregroundStyle(pos == 1 ? Color(hex: 0x0B1410) : Theme.text)
            }
            .frame(width: 28, alignment: .leading)
            HStack(spacing: 4) {
                Text(row.team).font(.subheadline.weight(isUser ? .bold : .semibold))
                    .foregroundStyle(isUser ? Theme.accent : Theme.text)
                    .lineLimit(1).minimumScaleFactor(0.62).allowsTightening(true)
                if isUser {
                    Text("TOI").font(.caption2.weight(.heavy)).foregroundStyle(Color(hex: 0x0B1410))
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Theme.accent, in: Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            col("\(row.played)"); col("\(row.won)"); col("\(row.drawn)"); col("\(row.lost)")
            col(row.goalDifference > 0 ? "+\(row.goalDifference)" : "\(row.goalDifference)")
            Text("\(row.points)").font(.subheadline.weight(.heavy).monospacedDigit())
                .foregroundStyle(Theme.text).frame(width: 26, alignment: .trailing)
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 8)
        .background(isUser ? Theme.accent.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(isUser ? Theme.accent.opacity(0.55) : Color.clear, lineWidth: 1))
        .overlay(alignment: .bottom) {
            if !isLast { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1).padding(.leading, 36) }
        }
    }

    private func col(_ t: String) -> some View {
        Text(t).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.secondary)
            .frame(width: 26, alignment: .trailing)
    }

    // MARK: Calendrier

    private var calendrier: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(0..<matchesPerSeason, id: \.self) { m in
                matchdayCard(m)
            }
        }
    }

    private func matchdayCard(_ m: Int) -> some View {
        let month = monthNames[min(m / 2, monthNames.count - 1)]
        let result = store.state.results.first { $0.season == store.state.season && $0.matchday == m }
        let opponent = store.leagueOpponent(forMatchday: m) ?? "—"
        let others = (store.state.leagueOtherResults ?? []).filter { $0.matchday == m }
        let isCurrent = m == store.state.matchday && !store.state.seasonFinished
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Journée \(m + 1) · \(month)").font(.headline).foregroundStyle(Theme.text)
                Spacer()
                if isCurrent {
                    Text("À jouer").font(.caption2.weight(.heavy)).foregroundStyle(Color(hex: 0x0B1410))
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Theme.accent, in: Capsule())
                } else if result != nil {
                    Text("Terminé").font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
                }
            }
            // Ton match, en évidence
            HStack(spacing: 8) {
                Text(store.state.club.name).font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, alignment: .trailing).lineLimit(1).minimumScaleFactor(0.6).allowsTightening(true)
                scoreCenter(result.map { "\($0.goalsFor) – \($0.goalsAgainst)" } ?? "vs", gold: true)
                Text(opponent).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading).lineLimit(1).minimumScaleFactor(0.6).allowsTightening(true)
            }
            .padding(.vertical, 6).padding(.horizontal, 8)
            .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            // Les autres matchs
            if !others.isEmpty {
                ForEach(others) { o in matchRow(home: o.home, away: o.away, score: "\(o.homeGoals) – \(o.awayGoals)") }
            } else if result == nil {
                ForEach(Array(store.leagueOtherPairings(matchday: m).enumerated()), id: \.offset) { _, p in
                    matchRow(home: p.home, away: p.away, score: "–")
                }
            }
        }
        .card()
    }

    private func matchRow(home: String, away: String, score: String) -> some View {
        HStack(spacing: 8) {
            Text(home).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing).lineLimit(1).minimumScaleFactor(0.6).allowsTightening(true)
            scoreCenter(score, gold: false)
            Text(away).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).lineLimit(1).minimumScaleFactor(0.6).allowsTightening(true)
        }
        .padding(.horizontal, 8)
    }

    private func scoreCenter(_ s: String, gold: Bool) -> some View {
        Text(s).font(.caption.weight(.heavy).monospacedDigit())
            .foregroundStyle(gold ? Theme.accent : Theme.text)
            .frame(width: 52)
            .padding(.vertical, 3)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    // MARK: Buteurs & passeurs

    private func scorers(goals: Bool) -> some View {
        let all = goals ? store.leagueScorersSorted : store.leagueAssistersSorted
        let list = Array(all.filter { goals ? $0.goals > 0 : $0.assists > 0 }.prefix(15))
        return VStack(alignment: .leading, spacing: 0) {
            Text(goals ? "Meilleurs buteurs" : "Meilleurs passeurs")
                .font(.headline).foregroundStyle(Theme.text)
            Text(goals ? "Le gros chiffre = les buts marqués." : "Le gros chiffre = les passes décisives.")
                .font(.caption).foregroundStyle(Theme.secondary)
                .padding(.bottom, 10)
            if list.isEmpty {
                emptyText(goals ? "Aucun but pour l'instant. Marque ton premier but pour ouvrir le compteur !" : "Aucune passe décisive pour l'instant. Fais briller un coéquipier !")
            } else {
                ForEach(Array(list.enumerated()), id: \.element.id) { idx, s in
                    scorerRow(rank: idx + 1, stat: s, goalsMode: goals, isLast: idx == list.count - 1)
                }
            }
        }
        .card()
    }

    private func scorerRow(rank: Int, stat: LeaguePlayerStat, goalsMode: Bool, isLast: Bool) -> some View {
        let isUser = stat.name == store.state.name && stat.team == store.state.club.name
        let medal: Color = rank == 1 ? Theme.accent : (rank == 2 ? Color(hex: 0xC7CFEA) : (rank == 3 ? Theme.orange : Theme.surfaceHigh))
        return HStack(spacing: 10) {
            ZStack {
                Circle().fill(medal).frame(width: 24, height: 24)
                Text("\(rank)").font(.caption.weight(.heavy))
                    .foregroundStyle(rank <= 3 ? Color(hex: 0x0B1410) : Theme.text)
            }
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(stat.name).font(.subheadline.weight(isUser ? .bold : .semibold))
                        .foregroundStyle(isUser ? Theme.accent : Theme.text).lineLimit(1)
                    if isUser {
                        Text("TOI").font(.caption2.weight(.heavy)).foregroundStyle(Color(hex: 0x0B1410))
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Theme.accent, in: Capsule())
                    }
                }
                Text(stat.team).font(.caption).foregroundStyle(Theme.secondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(goalsMode ? stat.goals : stat.assists)")
                        .font(.title3.weight(.heavy).monospacedDigit())
                        .foregroundStyle(goalsMode ? Theme.pink : Theme.orange)
                    Text(goalsMode ? (stat.goals > 1 ? "buts" : "but") : (stat.assists > 1 ? "passes déc." : "passe déc."))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(goalsMode ? Theme.pink : Theme.orange)
                }
                Text(goalsMode ? "\(stat.assists) passe déc.\(stat.assists > 1 ? "s" : "")" : "\(stat.goals) but\(stat.goals > 1 ? "s" : "")")
                    .font(.caption2).foregroundStyle(Theme.secondary)
            }
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 8)
        .background(isUser ? Theme.accent.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(isUser ? Theme.accent.opacity(0.55) : Color.clear, lineWidth: 1))
        .overlay(alignment: .bottom) {
            if !isLast { Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1).padding(.leading, 42) }
        }
    }

    private func emptyText(_ t: String) -> some View {
        Text(t).font(.subheadline).foregroundStyle(Theme.secondary)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6)
    }
}
