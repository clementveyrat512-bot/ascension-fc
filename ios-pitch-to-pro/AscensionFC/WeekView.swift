import SwiftUI

struct WeekView: View {
    @Environment(GameStore.self) private var store
    /// Appelé quand tous les choix de la semaine sont faits : l'écran Match peut alors afficher la préparation du match.
    var onComplete: () -> Void

    @State private var drag: CGSize = .zero
    @State private var outcome: (event: WeekEvent, text: String, chips: [EffectChip], right: Bool)?

    /// Vrai quand tous les choix sont faits : le récapitulatif s'affiche alors,
    /// juste avant la préparation du match.
    private var isRecap: Bool {
        outcome == nil && !store.state.seasonFinished
            && store.pendingEventList.isEmpty && !store.weekDecisionsList.isEmpty
    }

    var body: some View {
        let events = store.pendingEventList
        if isRecap {
            recapScreen
        } else {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0E1A4D), Theme.canvas], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                header
                statsRow
                Text("\(store.matchdayLabel) · \(store.competitionLabel)")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(store.isCupWeek ? Theme.accent : Theme.blue)
                if store.state.seasonFinished {
                    infoCard(symbol: "flag.checkered", title: "Saison terminée", text: "Rendez-vous dans le bilan de fin de saison depuis l'onglet Carrière.")
                } else if let o = outcome {
                    outcomeCard(o)
                } else if let ev = events.first {
                    eventCard(ev)
                    actionButtons(ev)
                } else {
                    doneCard
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .onAppear { store.prepareWeek() }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.blueGlow)
                Text(String(store.state.name.prefix(1)).uppercased())
                    .font(.title2.weight(.heavy)).foregroundStyle(.white)
            }
            .frame(width: 54, height: 54)
            .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.state.name) · \(store.state.age) ans")
                    .font(.headline.weight(.heavy)).foregroundStyle(Theme.text)
                Text("Attaquant · \(store.state.club.name)")
                    .font(.footnote).foregroundStyle(Theme.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("SEMAINE").font(.caption2.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                Text("\(max(0, store.weekEventTotal - events.count))/\(store.weekEventTotal)")
                    .font(.title3.weight(.heavy).monospacedDigit()).foregroundStyle(Theme.accent)
            }
        }
    }

    private var events: [WeekEvent] { store.pendingEventList }

    private var statsRow: some View {
        let a = store.state.attributes
        return HStack(spacing: 0) {
            stat("bolt.fill", a.speed, Theme.green)
            stat("scope", a.shot, Theme.pink)
            stat("arrow.triangle.branch", a.pass, Theme.orange)
            stat("figure.strengthtraining.traditional", a.physical, Theme.purple)
            stat("heart.fill", store.state.energy, Theme.blue)
            stat("star.fill", store.state.popularity.total, Theme.accent)
        }
    }

    private func stat(_ symbol: String, _ value: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                Image(systemName: symbol).font(.caption.weight(.bold)).foregroundStyle(color)
                Text("\(value)").font(.subheadline.weight(.heavy).monospacedDigit()).foregroundStyle(Theme.text)
            }
            HStack(spacing: 1.5) {
                ForEach(0..<8, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Double(i) < Double(value) / 12.5 ? color : Color.white.opacity(0.12))
                        .frame(width: 4, height: 4)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Carte d'événement

    private func eventCard(_ ev: WeekEvent) -> some View {
        let w = drag.width
        return ZStack {
            cardBody(ev)
            // Teinte de swipe
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(w < 0 ? Theme.turquoise : Theme.green)
                .opacity(min(0.55, abs(w) / 260))
            if abs(w) > 30 {
                VStack {
                    Text(w < 0 ? ev.left.label.uppercased() : ev.right.label.uppercased())
                        .font(.title3.weight(.heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(.black.opacity(0.4), in: Capsule())
                    Spacer()
                }.padding(.top, 70)
            }
        }
        .frame(maxHeight: .infinity)
        .offset(x: w)
        .rotationEffect(.degrees(Double(w) / 18))
        .gesture(
            DragGesture()
                .onChanged { drag = $0.translation }
                .onEnded { g in
                    if g.translation.width < -110 { pick(ev, right: false) }
                    else if g.translation.width > 110 { pick(ev, right: true) }
                    else { withAnimation(.spring(duration: 0.3)) { drag = .zero } }
                }
        )
        .id(ev.id)
        .transition(.asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity), removal: .opacity))
    }

    private func cardBody(_ ev: WeekEvent) -> some View {
        let base = Color(hex: ev.colors[0])
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [base, Color(hex: ev.colors[1])], startPoint: .top, endPoint: .bottom))
            // Illustration dédiée à l'événement
            GeometryReader { geo in
                Image(ev.imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                    .clipped()
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            LinearGradient(stops: [.init(color: .clear, location: 0.42), .init(color: Color(hex: 0x0A1233).opacity(0.78), location: 0.7), .init(color: Color(hex: 0x0A1233).opacity(0.97), location: 1)], startPoint: .top, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            VStack(spacing: 8) {
                Text(ev.title.uppercased())
                    .font(.system(size: 28, weight: .heavy)).tracking(0.5)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7).lineLimit(2)
                    .foregroundStyle(.white)
                Text(ev.text)
                    .font(.callout).multilineTextAlignment(.center)
                    .foregroundStyle(Color.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 20).padding(.bottom, 22)
            VStack {
                HStack {
                    pill(ev.category, fill: Color(hex: 0x0A1233).opacity(0.85), fg: .white)
                    Spacer()
                    pill(ev.rarity, fill: ev.isCup ? AnyShapeStyle(Theme.gold) : AnyShapeStyle(Color.white.opacity(0.85)), fg: Color(hex: 0x0A1233))
                }
                Spacer()
            }.padding(14)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.9), Theme.blue.opacity(0.4), .white.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 3)
        )
        .shadow(color: base.opacity(0.45), radius: 20, y: 8)
    }

    private func pill(_ text: String, fill: some ShapeStyle, fg: Color) -> some View {
        Text(text).font(.caption.weight(.heavy)).tracking(0.8).foregroundStyle(fg)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Capsule().fill(fill))
            .overlay(Capsule().strokeBorder(.white.opacity(0.5), lineWidth: 1))
    }

    // MARK: Boutons

    private func actionButtons(_ ev: WeekEvent) -> some View {
        HStack(alignment: .top, spacing: 0) {
            bigButton(ev.left, colors: [Color(hex: 0x5CE8DC), Color(hex: 0x0FA3A8)], glow: Theme.turquoise) { pick(ev, right: false) }
            bigButton(ev.right, colors: [Color(hex: 0x6BEA9D), Color(hex: 0x1FA95A)], glow: Theme.green) { pick(ev, right: true) }
        }
        .padding(.top, 4)
    }

    private func bigButton(_ opt: EventOption, colors: [Color], glow: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    Circle().strokeBorder(.white.opacity(0.55), lineWidth: 3)
                    Image(systemName: opt.symbol).font(.system(size: 30, weight: .heavy)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.25), radius: 2, y: 2)
                }
                .frame(width: 84, height: 84)
                .shadow(color: glow.opacity(0.7), radius: 14)
                Text(opt.label)
                    .font(.subheadline.weight(.heavy)).foregroundStyle(.white)
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    .frame(maxWidth: 150)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func pick(_ ev: WeekEvent, right: Bool) {
        let r = store.choose(ev, right: right)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(duration: 0.35)) {
            drag = .zero
            outcome = (ev, r.text, r.chips, right)
        }
    }

    // MARK: Résultat

    private func outcomeCard(_ o: (event: WeekEvent, text: String, chips: [EffectChip], right: Bool)) -> some View {
        let opt = o.right ? o.event.right : o.event.left
        return VStack(spacing: 16) {
            Spacer()
            ZStack {
                Circle().fill(RadialGradient(colors: [(o.right ? Theme.green : Theme.turquoise).opacity(0.6), .clear], center: .center, startRadius: 0, endRadius: 90))
                    .frame(width: 180, height: 180)
                Image(systemName: opt.symbol).font(.system(size: 70, weight: .heavy)).foregroundStyle(.white)
            }
            Text(opt.label.uppercased()).font(.title2.weight(.heavy)).foregroundStyle(Theme.accent)
            Text(o.text).font(.body).multilineTextAlignment(.center).foregroundStyle(Theme.text)
                .padding(.horizontal, 8)
            FlowChips(chips: o.chips)
            Spacer()
            Button(store.pendingEventList.isEmpty ? "Voir le récapitulatif de ma semaine" : "Choix suivant") {
                // Si c'était le dernier choix, outcome=nil laisse isRecap afficher
                // le récapitulatif ; c'est son bouton qui appellera onComplete().
                withAnimation(.spring(duration: 0.35)) { outcome = nil }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxHeight: .infinity)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Theme.surfaceHigh, Theme.surface], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white.opacity(0.4), lineWidth: 2))
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }

    private var doneCard: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.seal.fill").font(.system(size: 84)).foregroundStyle(Theme.gold)
                .shadow(color: Theme.accent.opacity(0.6), radius: 18)
            Text("SEMAINE BOUCLÉE").font(.title.weight(.heavy)).foregroundStyle(.white)
            Text("Tes choix ont fait avancer ta carrière. Place au \(store.isCupWeek ? "match de coupe" : "match") contre \(store.state.nextOpponent).")
                .multilineTextAlignment(.center).foregroundStyle(Theme.secondary)
            Spacer()
            Button("Aller au match") { onComplete() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxHeight: .infinity)
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(LinearGradient(colors: [Theme.surfaceHigh, Theme.surface], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(Theme.accent.opacity(0.7), lineWidth: 2))
    }

    // MARK: Récapitulatif de la semaine (juste avant le match)

    private var recapScreen: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0E1A4D), Theme.canvas], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 56)).foregroundStyle(Theme.gold)
                            .shadow(color: Theme.accent.opacity(0.55), radius: 14)
                        Text("TA SEMAINE EN UN COUP D'ŒIL")
                            .font(.title2.weight(.heavy)).multilineTextAlignment(.center).foregroundStyle(.white)
                        Text("\(store.matchdayLabel) · \(store.competitionLabel) — vs \(store.state.nextOpponent)")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(store.isCupWeek ? Theme.accent : Theme.blue)
                        Text("Voici ce que tes décisions ont changé avant le coup d'envoi.")
                            .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(Theme.secondary)
                    }
                    .padding(.top, 10)

                    recapTotalsCard

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tes choix, un par un")
                            .font(.headline).foregroundStyle(Theme.text)
                        ForEach(store.weekDecisionsList) { d in
                            decisionRow(d)
                        }
                    }

                    Button("Aller à la préparation du match") { onComplete() }
                        .buttonStyle(PrimaryButtonStyle())
                    Text("Il ne restera qu'à choisir ton style de jeu avant le match.")
                        .font(.caption).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 100)
            }
        }
        .onAppear { store.prepareWeek() }
        .transition(.opacity)
    }

    /// Totaux réels de la semaine, par stat ou ressource touchée.
    private var recapTotalsCard: some View {
        let lines: [(kind: String, label: String, symbol: String, color: Color, suffix: String)] = [
            ("speed", "Vitesse", "bolt.fill", Theme.green, ""),
            ("shot", "Tir", "scope", Theme.pink, ""),
            ("pass", "Passe", "arrow.triangle.branch", Theme.orange, ""),
            ("physical", "Physique", "figure.strengthtraining.traditional", Theme.purple, ""),
            ("energy", "Énergie", "heart.fill", Theme.blue, " %"),
            ("media", "Médias", "mic.fill", Theme.blue, ""),
            ("social", "Réseaux", "at", Theme.pink, ""),
            ("fans", "Supporters", "person.3.fill", Theme.orange, ""),
            ("cash", "Argent gagné", "eurosign.circle.fill", Theme.green, ""),
        ]
        let totals = Dictionary(grouping: store.weekDecisionsList.flatMap { $0.effects }, by: \.kind)
            .mapValues { $0.reduce(0) { $0 + $1.amount } }
        let touched = lines.filter { totals[$0.kind] != nil }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.doc.horizontal").foregroundStyle(Theme.accent)
                Text("Impact total de ta semaine")
                    .font(.headline).foregroundStyle(Theme.text)
            }
            if touched.isEmpty {
                Text("Aucun effet chiffré cette semaine.")
                    .font(.subheadline).foregroundStyle(Theme.secondary)
            } else {
                ForEach(touched, id: \.kind) { line in
                    let total = totals[line.kind] ?? 0
                    HStack(spacing: 10) {
                        Image(systemName: line.symbol).font(.subheadline.weight(.bold))
                            .foregroundStyle(line.color).frame(width: 22)
                        Text(line.label).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                        Spacer()
                        if line.kind == "cash" {
                            Text("\(total > 0 ? "+" : "")\(euros(total))")
                                .font(.subheadline.weight(.heavy).monospacedDigit())
                                .foregroundStyle(total > 0 ? line.color : Theme.danger)
                        } else if total == 0 {
                            Text("en progrès")
                                .font(.caption.weight(.bold)).foregroundStyle(Theme.secondary)
                        } else {
                            Text("\(total > 0 ? "+" : "")\(total)\(line.suffix)")
                                .font(.subheadline.weight(.heavy).monospacedDigit())
                                .foregroundStyle(total > 0 ? line.color : Theme.danger)
                        }
                    }
                }
            }
            Divider().opacity(0.4)
            HStack(spacing: 12) {
                recapNowTile("Note", "\(store.state.overall)", Theme.accent)
                recapNowTile("Énergie", "\(store.state.energy)%", energyColor(store.state.energy))
                recapNowTile("Popularité", "\(store.state.popularity.total)", Theme.accent)
            }
        }
        .card(padding: 16)
    }

    private func recapNowTile(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2.weight(.bold)).foregroundStyle(Theme.secondary)
            Text(value).font(.system(size: 24, weight: .heavy)).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private func decisionRow(_ d: WeekDecisionRecord) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image("event_\(d.eventID)")
                .resizable().scaledToFill()
                .frame(width: 62, height: 62)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.18)))
            VStack(alignment: .leading, spacing: 5) {
                Text(d.category).font(.caption2.weight(.heavy)).tracking(0.8).foregroundStyle(Theme.blue)
                Text(d.title).font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                HStack(spacing: 6) {
                    Image(systemName: d.choiceSymbol).font(.caption.weight(.bold))
                    Text(d.choiceLabel).font(.caption.weight(.heavy))
                }
                .foregroundStyle(Theme.accent)
                Text(d.result).font(.caption).foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(d.effects) { e in
                        effectPill(e)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .card(padding: 12)
    }

    private func effectPill(_ e: WeekEffectRecord) -> some View {
        let color = e.positive ? Color(hex: e.colorHex) : Theme.danger
        return HStack(spacing: 5) {
            Image(systemName: e.positive ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
            Text(e.text).font(.caption.weight(.heavy))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(Capsule().fill(color.opacity(0.16)))
    }

    private func infoCard(symbol: String, title: String, text: String) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: symbol).font(.system(size: 70)).foregroundStyle(Theme.gold)
            Text(title.uppercased()).font(.title2.weight(.heavy)).foregroundStyle(.white)
            Text(text).multilineTextAlignment(.center).foregroundStyle(Theme.secondary)
            Spacer()
        }
        .frame(maxHeight: .infinity).padding(20)
        .card()
    }
}

struct FlowChips: View {
    let chips: [EffectChip]
    var body: some View {
        VStack(spacing: 8) {
            ForEach(chips) { c in
                HStack(spacing: 6) {
                    Image(systemName: c.positive ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                    Text(c.text).font(.subheadline.weight(.heavy))
                }
                .foregroundStyle(c.positive ? c.color : Theme.danger)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill((c.positive ? c.color : Theme.danger).opacity(0.16)))
            }
        }
    }
}
