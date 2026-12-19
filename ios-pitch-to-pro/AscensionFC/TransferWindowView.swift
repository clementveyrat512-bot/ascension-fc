import SwiftUI

/// Carte d'une offre (transfert, prêt ou promotion), partagée entre le mercato et la fin de saison.
struct OfferCard: View {
    let offer: TransferOffer
    let onAccept: () -> Void
    @Environment(GameStore.self) private var store

    private var kindLabel: String {
        switch offer.kind {
        case "loan": return "Offre de prêt"
        case "promotion": return "Contrat professionnel"
        default: return "Offre de transfert"
        }
    }

    var body: some View {
        let club = World.club(offer.clubID)
        let salaryText = euros(offer.salary)
        VStack(alignment: .leading, spacing: 10) {
            Label(kindLabel, systemImage: offer.isLoan ? "arrow.triangle.2.circlepath" : "arrow.left.arrow.right.circle.fill")
                .font(.headline).foregroundStyle(offer.isLoan ? Theme.turquoise : Theme.accent)
            Text(offer.clubID).font(.title3.weight(.bold)).foregroundStyle(Theme.text)
            if let club {
                Text("\(club.division.name) · \(club.country.name)")
                    .font(.subheadline).foregroundStyle(Theme.secondary)
            }
            Text(offer.note).font(.footnote).foregroundStyle(Theme.secondary)
            HStack {
                Text(offer.isLoan ? "Salaire conservé : \(salaryText)/mois" : "Salaire : \(salaryText)/mois")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.text)
                Spacer()
                Text("Intérêt \(GameStore.interestLabel(offer.interest))")
                    .font(.caption.weight(.bold)).foregroundStyle(Theme.turquoise)
            }
            Button(offer.isLoan ? "Accepter le prêt" : "Accepter") {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                onAccept()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).strokeBorder(Theme.accent.opacity(0.6)))
    }
}

/// Mercato de mi-saison : plusieurs offres de transfert ou de prêt.
struct TransferWindowView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.canvas.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 6) {
                            Image(systemName: "arrow.left.arrow.right.circle.fill").font(.system(size: 40)).foregroundStyle(Theme.accent)
                            Text("Mercato d'hiver").font(.title2.weight(.bold)).foregroundStyle(Theme.text)
                            Text("Des clubs te veulent maintenant. Changer de club demande une période d'adaptation, surtout à l'étranger.")
                                .font(.subheadline).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
                        }
                        .padding(.top, 8)
                        ForEach(store.state.windowOffers ?? []) { o in
                            OfferCard(offer: o) {
                                store.acceptOffer(o)
                                dismiss()
                            }
                        }
                        Button("Rester dans mon club") {
                            store.declineWindow()
                            dismiss()
                        }
                        .font(.subheadline.weight(.bold)).foregroundStyle(Theme.secondary)
                        .padding(.vertical, 10)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 30)
                }
            }
            .navigationTitle("Mercato")
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }
}
