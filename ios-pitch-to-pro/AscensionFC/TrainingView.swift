import SwiftUI

struct TrainingView: View {
    @Environment(GameStore.self) private var store
    @State private var focus: Attr = .shot
    @State private var feedback: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        if let inj = store.state.injury {
                            HStack(spacing: 12) {
                                Image(systemName: "cross.case.fill").foregroundStyle(Theme.danger)
                                Text("\(inj.name) (\(inj.severity.lowercased())) : séances bloquées pendant encore \(inj.matchdaysRemaining) journée\(inj.matchdaysRemaining > 1 ? "s" : "").")
                                    .font(.subheadline).foregroundStyle(Theme.text)
                            }
                            .card()
                            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.danger.opacity(0.7)))
                        }
                        energyCard

                        SectionTitle("Choisis ton axe de travail")
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(Attr.allCases, id: \.self) { a in
                                focusTile(a)
                            }
                        }

                        if let feedback {
                            Label(feedback, systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(maxWidth: .infinity)
                                .card()
                                .transition(.scale.combined(with: .opacity))
                        }

                        Button {
                            let gain = store.train(focus)
                            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                            withAnimation(.spring(duration: 0.35)) {
                                feedback = store.state.injury != nil ? (store.lastMessage ?? "Tu t'es blessé à l'entraînement.") : (store.lastMessage ?? "Séance terminée : +\(Int((gain * 100).rounded()))% de progression en \(focus.label)")
                            }
                            store.lastMessage = nil
                        } label: {
                            Label("Lancer la séance", systemImage: "figure.run")
                        }
                        .buttonStyle(PrimaryButtonStyle(enabled: store.canTrain))
                        .disabled(!store.canTrain)

                        Text(hint).font(.footnote).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Entraînement")
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private var hint: String {
        if let inj = store.state.injury { return "Blessure \(inj.cause) : repos jusqu'à la \(inj.matchdaysRemaining > 1 ? "fin" : "prochaine") journée. Joue tes matchs pour avancer dans la convalescence." }
        if store.state.seasonFinished { return "Saison terminée. Passe à la nouvelle saison depuis Carrière." }
        if store.state.sessionsThisMatchday >= GameStore.maxSessions { return "Maximum de séances atteint avant le prochain match." }
        if store.state.energy < GameStore.trainingCost { return "Pas assez d'énergie. Joue un match pour récupérer." }
        return "Une séance coûte \(GameStore.trainingCost) % d'énergie. Max \(GameStore.maxSessions) séances par journée."
    }

    private var energyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Énergie").font(.headline).foregroundStyle(Theme.text)
                Spacer()
                Text("\(store.state.energy)%").font(.title3.weight(.heavy)).foregroundStyle(energyColor(store.state.energy))
            }
            ProgressView(value: Double(store.state.energy), total: 100).tint(energyColor(store.state.energy))
            Text("Séances cette journée : \(store.state.sessionsThisMatchday)/\(GameStore.maxSessions)")
                .font(.caption).foregroundStyle(Theme.secondary)
        }
        .card()
    }

    private func focusTile(_ a: Attr) -> some View {
        let selected = focus == a
        return Button {
            withAnimation(.spring(duration: 0.25)) { focus = a }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: a.icon).font(.title3).foregroundStyle(selected ? Color(hex: 0x0B1410) : a.color)
                    Spacer()
                    Text("\(store.state.attributes[a])").font(.title2.weight(.heavy))
                }
                Text(a.label).font(.headline)
                ProgressView(value: store.progress(a)).tint(selected ? Color(hex: 0x0B1410) : a.color)
            }
            .foregroundStyle(selected ? Color(hex: 0x0B1410) : Theme.text)
            .padding(16)
            .background(selected ? AnyShapeStyle(LinearGradient(colors: [a.color.opacity(0.95), a.color.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(LinearGradient(colors: [a.color.opacity(0.22), Theme.surface], startPoint: .topLeading, endPoint: .bottomTrailing)), in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(a.color.opacity(selected ? 0.9 : 0.4), lineWidth: selected ? 2 : 1))
        }
    }
}
