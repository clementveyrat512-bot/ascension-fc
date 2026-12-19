import SwiftUI

/// Effets d'un choix de semaine sur le joueur.
struct EventEffects {
    var speed = 0.0
    var shot = 0.0
    var pass = 0.0
    var physical = 0.0
    var energy = 0
    var media = 0
    var social = 0
    var fans = 0
    var cash = 0      // base, multipliée selon le niveau du club
    var coach = 0     // points de relation avec le coach (peut être négatif)
    var morale = 0
    var rep = 0       // réputation
}

struct EventOption {
    let label: String
    let symbol: String
    let result: String
    let fx: EventEffects
}

struct WeekEvent: Identifiable {
    let id: Int
    let category: String
    let rarity: String
    let title: String
    let text: String
    let symbol: String
    let colors: [UInt32]
    let left: EventOption
    let right: EventOption
    var isCup = false
    var artID: Int? = nil
    var imageName: String { "event_\(artID ?? id)" }
}

enum EventDeck {
    static func event(_ id: Int) -> WeekEvent? { all.first { $0.id == id } }

    /// Événements réservés aux semaines de coupe.
    static var cupIDs: [Int] { all.filter { $0.isCup }.map { $0.id } }
    static var regularIDs: [Int] { all.filter { !$0.isCup && !EventDeckNew.contextIDs.contains($0.id) }.map { $0.id } }

    static let all: [WeekEvent] = base + EventDeckExtra.all + EventDeckNew.all

    static let base: [WeekEvent] = [
        WeekEvent(id: 1, category: "CARRIÈRE", rarity: "COMMUNE", title: "Accueillir les nouveaux",
                  text: "De nouveaux jeunes arrivent au centre. Le coach te laisse choisir : les guider ou garder ton temps pour ton jeu.",
                  symbol: "person.3.fill", colors: [0x2F6FE0, 0x0A1233],
                  left: EventOption(label: "Guider les jeunes", symbol: "hand.raised.fill", result: "Tu les aides à s'intégrer. Le vestiaire t'adore.", fx: EventEffects(pass: 0.9, energy: -5, fans: 2, coach: 3)),
                  right: EventOption(label: "Bosser ton jeu", symbol: "scope", result: "Tu enchaînes des frappes en solo. Ça paie.", fx: EventEffects(shot: 1.0, energy: -5))),
        WeekEvent(id: 2, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Séance bonus du coach",
                  text: "Le coach propose une heure de travail en plus après l'entraînement collectif.",
                  symbol: "figure.run", colors: [0x1FA971, 0x0A1233],
                  left: EventOption(label: "Rentrer chez toi", symbol: "bed.double.fill", result: "Tu récupères tranquillement.", fx: EventEffects(energy: 12, coach: -3)),
                  right: EventOption(label: "Rester une heure", symbol: "flame.fill", result: "Tu t'épuises mais tes finitions progressent.", fx: EventEffects(shot: 1.2, energy: -15, coach: 5))),
        WeekEvent(id: 3, category: "MÉDIAS", rarity: "COMMUNE", title: "Invitation à un podcast",
                  text: "Un podcast foot très suivi veut t'avoir en invité. Ça te prendrait la soirée.",
                  symbol: "mic.fill", colors: [0xA55CFF, 0x0A1233],
                  left: EventOption(label: "Refuser", symbol: "xmark", result: "Tu restes concentré sur le terrain.", fx: EventEffects(energy: 6)),
                  right: EventOption(label: "Accepter", symbol: "mic.fill", result: "Ta prestation fait le tour des réseaux.", fx: EventEffects(energy: -5, media: 4, social: 2))),
        WeekEvent(id: 4, category: "VESTIAIRE", rarity: "COMMUNE", title: "Soirée d'équipe",
                  text: "Les joueurs organisent un dîner. Bonne ambiance garantie, mais la nuit sera courte.",
                  symbol: "fork.knife", colors: [0xFF9F3A, 0x0A1233],
                  left: EventOption(label: "Dormir tôt", symbol: "moon.zzz.fill", result: "Tu te réveilles en pleine forme.", fx: EventEffects(energy: 12)),
                  right: EventOption(label: "Y aller", symbol: "party.popper.fill", result: "Cohésion renforcée, passes plus fluides.", fx: EventEffects(pass: 0.8, energy: -10, social: 2))),
        WeekEvent(id: 5, category: "ARGENT", rarity: "RARE", title: "Un sponsor te contacte",
                  text: "Une marque de crampons veut faire de toi son visage. Un chèque à la clé, mais ton image est engagée.",
                  symbol: "eurosign.circle.fill", colors: [0xFFB81F, 0x0A1233],
                  left: EventOption(label: "Décliner", symbol: "hand.thumbsdown.fill", result: "Tu gardes ta liberté et le respect des fans.", fx: EventEffects(media: 2, fans: 2)),
                  right: EventOption(label: "Signer", symbol: "signature", result: "Le contrat tombe, la pub t'expose.", fx: EventEffects(media: 3, social: 3, cash: 1200))),
        WeekEvent(id: 6, category: "RÉSEAUX", rarity: "COMMUNE", title: "Ton geste devient viral",
                  text: "Un dribble de ton dernier match tourne en boucle. Tu peux surfer dessus ou rester discret.",
                  symbol: "play.rectangle.fill", colors: [0xFF5FA2, 0x0A1233],
                  left: EventOption(label: "Rester discret", symbol: "eye.slash.fill", result: "Tu restes dans ta bulle et tu récupères.", fx: EventEffects(physical: 0.5, energy: 6)),
                  right: EventOption(label: "Poster", symbol: "square.and.arrow.up.fill", result: "Les likes explosent !", fx: EventEffects(energy: -3, social: 6, fans: 1))),
        WeekEvent(id: 7, category: "SANTÉ", rarity: "COMMUNE", title: "Menu de la semaine",
                  text: "Le nutritionniste te propose un plan strict. Tes copains t'invitent au fast-food.",
                  symbol: "leaf.fill", colors: [0x3DDC84, 0x0A1233],
                  left: EventOption(label: "Fast-food", symbol: "takeoutbag.and.cup.and.straw.fill", result: "Plaisir immédiat, jambes lourdes.", fx: EventEffects(energy: -8, social: 1)),
                  right: EventOption(label: "Suivre le plan", symbol: "heart.fill", result: "Tu te sens plus costaud.", fx: EventEffects(physical: 1.0, energy: 8))),
        WeekEvent(id: 8, category: "VESTIAIRE", rarity: "RARE", title: "Face au capitaine",
                  text: "Le capitaine te reproche de trop jouer perso. Tu peux répondre ou baisser la tête.",
                  symbol: "person.2.fill", colors: [0xE0405A, 0x0A1233],
                  left: EventOption(label: "Tenir tête", symbol: "flame.fill", result: "Tu t'imposes. Le coach apprécie ton caractère.", fx: EventEffects(shot: 0.6, media: 2, fans: 1, coach: 2)),
                  right: EventOption(label: "Écouter", symbol: "ear.fill", result: "Tu comprends mieux le collectif.", fx: EventEffects(pass: 0.9))),
        WeekEvent(id: 9, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Étude vidéo",
                  text: "Le staff te prépare un montage. Tu choisis ce que tu veux travailler.",
                  symbol: "tv.fill", colors: [0x4DA3FF, 0x0A1233],
                  left: EventOption(label: "Tes courses", symbol: "figure.run", result: "Tu repères tes appels manqués.", fx: EventEffects(speed: 0.9, pass: 0.3, energy: -3)),
                  right: EventOption(label: "Les défenses", symbol: "shield.lefthalf.filled", result: "Tu lis mieux les failles adverses.", fx: EventEffects(shot: 0.8, pass: 0.4, energy: -5))),
        WeekEvent(id: 10, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Atelier de vitesse",
                  text: "Un ancien sprinteur passe au centre. Séance intense ou footing tranquille ?",
                  symbol: "bolt.fill", colors: [0xFFC933, 0x0A1233],
                  left: EventOption(label: "Footing", symbol: "figure.walk", result: "Tu travailles ton souffle sans forcer.", fx: EventEffects(physical: 0.6, energy: -3)),
                  right: EventOption(label: "Sprints", symbol: "bolt.fill", result: "Tes jambes crépitent.", fx: EventEffects(speed: 1.2, energy: -15))),
        WeekEvent(id: 11, category: "FANS", rarity: "COMMUNE", title: "Fans à la sortie",
                  text: "Une centaine de supporters t'attendent après l'entraînement.",
                  symbol: "star.fill", colors: [0x8A5CFF, 0x0A1233],
                  left: EventOption(label: "Filer", symbol: "arrow.right", result: "Tu rentres te reposer.", fx: EventEffects(energy: 5, fans: -1)),
                  right: EventOption(label: "Signer", symbol: "pencil.line", result: "Les photos circulent, tu gagnes des fans.", fx: EventEffects(energy: -5, social: 2, fans: 5))),
        WeekEvent(id: 12, category: "MÉDIAS", rarity: "RARE", title: "Rumeurs de transfert",
                  text: "Un journal annonce qu'un grand club te suit. Tout le monde te demande de réagir.",
                  symbol: "newspaper.fill", colors: [0x2F6FE0, 0x0A1233],
                  left: EventOption(label: "Laisser planer", symbol: "questionmark", result: "Le mystère entretient le buzz, mais les fans doutent.", fx: EventEffects(media: 5, fans: -2)),
                  right: EventOption(label: "Démentir", symbol: "checkmark.seal.fill", result: "Ta loyauté est saluée.", fx: EventEffects(media: 2, fans: 3))),
        WeekEvent(id: 13, category: "VIE PERSO", rarity: "COMMUNE", title: "Un ami d'enfance",
                  text: "Ton meilleur ami débarque en ville pour la soirée.",
                  symbol: "figure.2.and.child.holdinghands", colors: [0x1FA971, 0x0A1233],
                  left: EventOption(label: "Rester focus", symbol: "scope", result: "Tu travailles ton jeu devant le but.", fx: EventEffects(shot: 0.8, energy: -5)),
                  right: EventOption(label: "Sortir", symbol: "popcorn.fill", result: "Le moral remonte, la tête est vide.", fx: EventEffects(energy: 10, social: 1))),
        WeekEvent(id: 14, category: "SANTÉ", rarity: "COMMUNE", title: "Le kiné te propose un soin",
                  text: "Séance de récupération complète ou travail de mobilité plus léger.",
                  symbol: "cross.case.fill", colors: [0x23B6C9, 0x0A1233],
                  left: EventOption(label: "Mobilité", symbol: "figure.flexibility", result: "Tes articulations te remercient.", fx: EventEffects(physical: 0.8, energy: 5)),
                  right: EventOption(label: "Soin complet", symbol: "bed.double.fill", result: "Tu es comme neuf.", fx: EventEffects(energy: 18))),
        WeekEvent(id: 15, category: "COUPE", rarity: "COUPE", title: "Interview avant la coupe",
                  text: "Les caméras sont là pour ton match de coupe. Quel discours tiens-tu ?",
                  symbol: "trophy.fill", colors: [0xFFB81F, 0x7B2CBF],
                  left: EventOption(label: "Rester humble", symbol: "hands.clap.fill", result: "Les supporters adorent ton état d'esprit.", fx: EventEffects(pass: 0.5, media: 1, fans: 4)),
                  right: EventOption(label: "Viser le titre", symbol: "flame.fill", result: "Tes mots font le buzz, la pression monte.", fx: EventEffects(shot: 0.6, media: 5, social: 2)),
                  isCup: true),
        WeekEvent(id: 16, category: "COUPE", rarity: "COUPE", title: "Préparer le match de coupe",
                  text: "Un match à élimination directe approche. Comment gères-tu la semaine ?",
                  symbol: "shield.fill", colors: [0xE0405A, 0x7B2CBF],
                  left: EventOption(label: "Économiser", symbol: "battery.100", result: "Tu arrives frais et lucide.", fx: EventEffects(energy: 15)),
                  right: EventOption(label: "Tout donner", symbol: "bolt.heart.fill", result: "Intensité maximale à l'entraînement.", fx: EventEffects(speed: 0.7, shot: 0.7, energy: -12)),
                  isCup: true),
        WeekEvent(id: 17, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Duel avec le titulaire",
                  text: "Le titulaire de ton poste te chambre à l'entraînement. Tu réponds comment ?",
                  symbol: "figure.soccer", colors: [0xE0405A, 0x0A1233],
                  left: EventOption(label: "Le respecter", symbol: "hand.raised.fill", result: "Tu apprends en l'observant.", fx: EventEffects(pass: 0.7, energy: -3)),
                  right: EventOption(label: "Le défier", symbol: "flame.fill", result: "Un duel acharné qui te fait progresser.", fx: EventEffects(speed: 0.8, shot: 0.5, energy: -12))),
        WeekEvent(id: 18, category: "VIE PERSO", rarity: "COMMUNE", title: "Examen au lycée",
                  text: "Un contrôle important arrive. Tu peux réviser ou aller t'entraîner.",
                  symbol: "book.fill", colors: [0x2F6FE0, 0x0A1233],
                  left: EventOption(label: "Réviser", symbol: "book.fill", result: "Bonne note, l'esprit tranquille.", fx: EventEffects(pass: 0.4, energy: 5, fans: 1)),
                  right: EventOption(label: "T'entraîner", symbol: "figure.run", result: "Tu travailles dur, au détriment des cours.", fx: EventEffects(shot: 0.8, energy: -8))),
        WeekEvent(id: 19, category: "ARGENT", rarity: "RARE", title: "Un agent te démarche",
                  text: "Un agent veut te représenter. Ses promesses sont belles, mais tu ne le connais pas.",
                  symbol: "briefcase.fill", colors: [0xFFB81F, 0x0A1233],
                  left: EventOption(label: "Attendre", symbol: "clock.fill", result: "Tu préfères prendre ton temps.", fx: EventEffects(energy: 3, fans: 1)),
                  right: EventOption(label: "Le rencontrer", symbol: "person.2.fill", result: "Il te présente à des contacts et te verse une avance.", fx: EventEffects(media: 3, cash: 600))),
        WeekEvent(id: 20, category: "MÉDIAS", rarity: "RARE", title: "Shooting pour un magazine",
                  text: "Un magazine veut te mettre en couverture. Une journée entière de photos.",
                  symbol: "camera.fill", colors: [0xA55CFF, 0x0A1233],
                  left: EventOption(label: "Refuser", symbol: "xmark", result: "Tu restes concentré sur ton jeu.", fx: EventEffects(shot: 0.4, energy: 4)),
                  right: EventOption(label: "Accepter", symbol: "camera.fill", result: "Ta photo fait le tour des kiosques.", fx: EventEffects(energy: -6, media: 4, social: 2, cash: 500))),
        WeekEvent(id: 21, category: "SANTÉ", rarity: "COMMUNE", title: "Bain glacé",
                  text: "Le préparateur propose un bain froid pour récupérer. Ou une séance de piscine.",
                  symbol: "snowflake", colors: [0x23B6C9, 0x0A1233],
                  left: EventOption(label: "Piscine détente", symbol: "figure.pool.swim", result: "Tes jambes se relâchent.", fx: EventEffects(physical: 0.3, energy: 10)),
                  right: EventOption(label: "Bain glacé", symbol: "snowflake", result: "Choc thermique, récupération express.", fx: EventEffects(physical: 0.6, energy: 14))),
        WeekEvent(id: 22, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Après la séance",
                  text: "Le terrain est vide. Tu peux rester travailler un geste précis.",
                  symbol: "soccerball", colors: [0x1FA971, 0x0A1233],
                  left: EventOption(label: "Les passes", symbol: "arrow.triangle.branch", result: "Des dizaines de passes millimétrées.", fx: EventEffects(pass: 1.0, energy: -5)),
                  right: EventOption(label: "Coups francs", symbol: "scope", result: "Tu en mets plusieurs dans la lucarne.", fx: EventEffects(shot: 1.1, energy: -5))),
        WeekEvent(id: 23, category: "FANS", rarity: "COMMUNE", title: "Visite à l'hôpital",
                  text: "Le club t'invite à rendre visite à des enfants malades.",
                  symbol: "heart.fill", colors: [0xFF5FA2, 0x0A1233],
                  left: EventOption(label: "Te reposer", symbol: "bed.double.fill", result: "Tu gardes tes forces.", fx: EventEffects(energy: 8)),
                  right: EventOption(label: "Y aller", symbol: "heart.fill", result: "Un beau moment, l'image du club te remercie.", fx: EventEffects(energy: -5, media: 2, fans: 5))),
        WeekEvent(id: 24, category: "MENTAL", rarity: "COMMUNE", title: "Le doute",
                  text: "Après un match difficile, des questions te traversent la tête.",
                  symbol: "brain.head.profile", colors: [0x8A5CFF, 0x0A1233],
                  left: EventOption(label: "Tout oublier", symbol: "wind", result: "Tu te changes les idées.", fx: EventEffects(energy: 8)),
                  right: EventOption(label: "Analyser", symbol: "chart.bar.fill", result: "Tu comprends tes erreurs.", fx: EventEffects(shot: 0.6, pass: 0.6, energy: -3))),
        WeekEvent(id: 25, category: "ARGENT", rarity: "COMMUNE", title: "Tentation de luxe",
                  text: "Un ami te montre une voiture de sport. Tu peux la poster sur les réseaux.",
                  symbol: "car.fill", colors: [0xFF9F3A, 0x0A1233],
                  left: EventOption(label: "Rester sobre", symbol: "hand.thumbsup.fill", result: "Le public apprécie ta modestie.", fx: EventEffects(media: 1, fans: 3)),
                  right: EventOption(label: "Poster", symbol: "square.and.arrow.up.fill", result: "Le buzz est énorme, certains te jugent.", fx: EventEffects(social: 5, fans: -2))),
        WeekEvent(id: 26, category: "ENTRAÎNEMENT", rarity: "COMMUNE", title: "Séance sous la pluie",
                  text: "Il pleut des cordes. Le coach te laisse le choix.",
                  symbol: "cloud.rain.fill", colors: [0x4DA3FF, 0x0A1233],
                  left: EventOption(label: "Rentrer au sec", symbol: "house.fill", result: "Tu te reposes au chaud.", fx: EventEffects(energy: 8, coach: -3)),
                  right: EventOption(label: "Continuer", symbol: "figure.run", result: "Terrain lourd, jambes en feu.", fx: EventEffects(speed: 0.4, physical: 1.0, energy: -12, coach: 4))),
        WeekEvent(id: 27, category: "VESTIAIRE", rarity: "COMMUNE", title: "Un coéquipier en difficulté",
                  text: "Un jeune du groupe traverse une mauvaise passe. Il évite tout le monde.",
                  symbol: "person.fill.questionmark", colors: [0x1FA971, 0x0A1233],
                  left: EventOption(label: "Le laisser", symbol: "hand.raised.fill", result: "Chacun gère ses problèmes.", fx: EventEffects(energy: 3)),
                  right: EventOption(label: "L'épauler", symbol: "hands.clap.fill", result: "L'esprit d'équipe en sort grandi.", fx: EventEffects(pass: 0.8, energy: -3, fans: 2))),
        WeekEvent(id: 28, category: "COACH", rarity: "RARE", title: "Discussion avec le coach",
                  text: "Le coach te convoque dans son bureau pour parler de ton temps de jeu.",
                  symbol: "person.badge.shield.checkmark.fill", colors: [0x2F6FE0, 0x0A1233],
                  left: EventOption(label: "Réclamer", symbol: "flame.fill", result: "Tu affiches ton ambition.", fx: EventEffects(shot: 0.6, media: 1, coach: -5)),
                  right: EventOption(label: "Accepter ton rôle", symbol: "checkmark", result: "Le coach apprécie ta maturité.", fx: EventEffects(pass: 0.6, energy: 5, coach: 6))),
        WeekEvent(id: 29, category: "FANS", rarity: "COMMUNE", title: "Le virage chante ton nom",
                  text: "Les supporters entonnent un chant pour toi avant l'entraînement.",
                  symbol: "megaphone.fill", colors: [0xE0405A, 0x0A1233],
                  left: EventOption(label: "Rester concentré", symbol: "scope", result: "Tu gardes les yeux sur l'objectif.", fx: EventEffects(shot: 0.5, energy: 2)),
                  right: EventOption(label: "Les saluer", symbol: "hand.wave.fill", result: "Le virage s'enflamme.", fx: EventEffects(energy: -2, social: 2, fans: 4))),
        WeekEvent(id: 30, category: "VIE PERSO", rarity: "COMMUNE", title: "Foot de quartier",
                  text: "Tes amis d'enfance jouent un match sur le city-stade.",
                  symbol: "figure.soccer", colors: [0xFF9F3A, 0x0A1233],
                  left: EventOption(label: "Jouer avec eux", symbol: "figure.run", result: "Du plaisir pur, tu retrouves ton jeu de rue.", fx: EventEffects(speed: 0.8, energy: -8, fans: 2)),
                  right: EventOption(label: "Passer ton tour", symbol: "moon.zzz.fill", result: "Tu te ménages avant la suite.", fx: EventEffects(energy: 10))),
        WeekEvent(id: 31, category: "COUPE", rarity: "COUPE", title: "Tirage au sort",
                  text: "Le tirage de la coupe tombe. Tu peux rêver grand ou rester prudent.",
                  symbol: "dice.fill", colors: [0xFFB81F, 0x7B2CBF],
                  left: EventOption(label: "Rêver d'un grand", symbol: "sparkles", result: "Tu déclares vouloir affronter les meilleurs.", fx: EventEffects(media: 3, fans: 2)),
                  right: EventOption(label: "Rester prudent", symbol: "shield.fill", result: "Tu prépares sereinement le match.", fx: EventEffects(pass: 0.4, energy: 8)),
                  isCup: true),
        WeekEvent(id: 32, category: "COUPE", rarity: "COUPE", title: "Mise au vert",
                  text: "L'équipe est au vert la veille du match de coupe. Comment occupes-tu ta soirée ?",
                  symbol: "building.2.fill", colors: [0x1FA971, 0x7B2CBF],
                  left: EventOption(label: "Étudier l'adversaire", symbol: "tv.fill", result: "Tu repères ses faiblesses.", fx: EventEffects(shot: 0.7, pass: 0.4, energy: -3)),
                  right: EventOption(label: "Jeux avec l'équipe", symbol: "gamecontroller.fill", result: "La cohésion est au top.", fx: EventEffects(pass: 0.5, energy: 8)),
                  isCup: true)
    ]
}
