import SwiftUI

struct SeasonEndView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let s = store.state
        let rec = store.seasonRecord
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        VStack(spacing: 6) {
                            Text("FIN DE SAISON \(store.seasonLabel)")
                                .font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.secondary)
                            Text("\(rec.w)V · \(rec.d)N · \(rec.l)D")
                                .font(.system(size: 36, weight: .heavy)).foregroundStyle(Theme.text)
                            Text(String(format: "Note moyenne %.1f · %d buts · %d passes déc.", store.averageRating, store.seasonResults.map(\.playerGoals).reduce(0, +), store.seasonResults.map(\.assists).reduce(0, +)))
                                .font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                        .card(padding: 20)

                        if let offers = s.seasonOffers, !offers.isEmpty {
                            SectionTitle("Offres de clubs")
                            ForEach(offers) { o in
                                OfferCard(offer: o) { withAnimation { store.acceptOffer(o) } }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Solde disponible").font(.caption).foregroundStyle(Theme.secondary)
                            Text(euros(s.cash)).font(.system(size: 36, weight: .heavy)).foregroundStyle(Theme.green)
                        }
                        .card()

                        SectionTitle("Investis dans ta carrière")
                        ForEach(Investment.catalog) { inv in
                            investmentRow(inv)
                        }

                        Button {
                            store.startNextSeason()
                            dismiss()
                        } label: {
                            Label("Commencer la saison \(s.season + 1)", systemImage: "arrow.right")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Bilan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Plus tard") { dismiss() }.foregroundStyle(Theme.secondary)
                }
            }
        }
    }

    private func investmentRow(_ inv: Investment) -> some View {
        let bought = store.state.purchasedThisSeason.contains(inv.id)
        let price = store.price(inv)
        let affordable = store.canBuy(inv)
        return HStack(spacing: 14) {
            Image(systemName: inv.icon).font(.title3).foregroundStyle(Theme.blue).frame(width: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(inv.name).font(.headline).foregroundStyle(Theme.text)
                Text(inv.detail).font(.caption).foregroundStyle(Theme.secondary)
                Text(inv.effectText).font(.caption.weight(.bold)).foregroundStyle(Theme.accent)
            }
            Spacer()
            Button {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation { store.buy(inv) }
            } label: {
                Text(bought ? "Acheté" : euros(price))
                    .font(.footnote.weight(.bold).monospacedDigit())
                    .foregroundStyle(bought ? Theme.secondary : (affordable ? Color(hex: 0x0B1410) : Theme.secondary))
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(bought ? Theme.surfaceHigh : (affordable ? Theme.accent : Theme.surfaceHigh), in: Capsule())
            }
            .disabled(bought || !affordable)
        }
        .card()
    }
}
