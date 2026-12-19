import SwiftUI

/// Événements supplémentaires, décrits sous forme de table compacte.
/// Ligne : catégorie|rareté|titre|texte|symbole|couleur||libellé G|symbole G|résultat G|effets G||libellé D|symbole D|résultat D|effets D
/// Effets : sp vitesse, sh tir, pa passe, ph physique, en énergie, me médias, so réseaux, fa supporters, ca argent, co relation coach.
enum EventDeckExtra {
    static func parseFX(_ s: String) -> EventEffects {
        var f = EventEffects()
        for part in s.split(separator: " ") {
            let kv = part.split(separator: ":")
            guard kv.count == 2, let v = Double(kv[1]) else { continue }
            switch kv[0] {
            case "sp": f.speed = v
            case "sh": f.shot = v
            case "pa": f.pass = v
            case "ph": f.physical = v
            case "en": f.energy = Int(v)
            case "me": f.media = Int(v)
            case "so": f.social = Int(v)
            case "fa": f.fans = Int(v)
            case "ca": f.cash = Int(v)
            case "co": f.coach = Int(v)
            case "mo": f.morale = Int(v)
            case "re": f.rep = Int(v)
            default: break
            }
        }
        return f
    }

    /// Illustrations existantes réutilisées par catégorie.
    static let art: [String: [Int]] = [
        "CARRIÈRE": [1, 12, 19], "ENTRAÎNEMENT": [2, 17, 22, 26], "MÉDIAS": [3, 20, 12],
        "VESTIAIRE": [4, 27, 1], "SANTÉ": [14, 21], "VIE PERSO": [13, 18, 30],
        "ARGENT": [19, 25], "FANS": [23, 29], "MENTAL": [24, 28], "COACH": [28, 17],
        "COUPE": [15, 16, 31, 32]
    ]

    static let all: [WeekEvent] = {
        var out: [WeekEvent] = []
        var id = 33
        for raw in table.split(separator: "\n") {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            let blocks = line.components(separatedBy: "||")
            guard blocks.count == 3 else { continue }
            let h = blocks[0].components(separatedBy: "|")
            let l = blocks[1].components(separatedBy: "|")
            let r = blocks[2].components(separatedBy: "|")
            guard h.count == 6, l.count == 4, r.count == 4 else { continue }
            let cup = h[0] == "COUPE"
            let pool = art[h[0]] ?? [1]
            out.append(WeekEvent(
                id: id, category: h[0], rarity: h[1], title: h[2], text: h[3], symbol: h[4],
                colors: [UInt32(h[5], radix: 16) ?? 0x2F6FE0, cup ? 0x7B2CBF : 0x0A1233],
                left: EventOption(label: l[0], symbol: l[1], result: l[2], fx: parseFX(l[3])),
                right: EventOption(label: r[0], symbol: r[1], result: r[2], fx: parseFX(r[3])),
                isCup: cup, artID: pool[id % pool.count]))
            id += 1
        }
        return out
    }()

    static let table = """
ENTRAÎNEMENT|COMMUNE|Footing matinal|Le soleil se lève. Tu peux courir avant l'entraînement collectif.|sun.max.fill|1FA971||Faire la grasse mat'|bed.double.fill|Tu dors tout ton soûl.|en:12||Courir|figure.run|Tes jambes tournent bien.|sp:0.7 ph:0.4 en:-8
ENTRAÎNEMENT|COMMUNE|Atelier de dribbles|Des plots, un ballon, et personne pour te regarder.|figure.soccer|1FA971||Dribbles courts|arrow.left.arrow.right|Tes appuis deviennent vifs.|sp:0.8 en:-6||Frappes enchaînées|scope|Tu règles ta mire.|sh:0.9 en:-6
ENTRAÎNEMENT|COMMUNE|Séance de musculation|La salle est libre. Quel travail veux-tu faire ?|dumbbell.fill|7B5CFF||Gainage|figure.core.training|Ton axe est solide.|ph:0.7 en:-6||Charges lourdes|dumbbell.fill|Tu t'épuises mais tu te renforces.|ph:1.2 en:-14
ENTRAÎNEMENT|COMMUNE|Jeu à effectif réduit|Le coach lance un petit jeu à cinq contre cinq.|person.3.fill|1FA971||Jouer en retrait|shield.fill|Tu organises le jeu.|pa:0.8 en:-5||Chercher le but|flame.fill|Tu tires à chaque occasion.|sh:0.8 en:-8 co:-2
ENTRAÎNEMENT|COMMUNE|Travail de la vitesse|Le préparateur dresse des haies sur le terrain.|bolt.fill|FFB81F||Départs arrêtés|bolt.fill|Tu es explosif sur les premiers mètres.|sp:1.0 en:-10||Relâchement|wind|Tu gardes de la fraîcheur.|en:8
ENTRAÎNEMENT|COMMUNE|Séance de vidéo|Le staff te montre tes dernières actions à l'écran.|tv.fill|2F6FE0||Étudier tes passes|eye.fill|Tu repères tes erreurs de timing.|pa:0.8 en:-3||Étudier tes tirs|scope|Tu comprends où viser.|sh:0.8 en:-3
ENTRAÎNEMENT|COMMUNE|Joueurs de la réserve|Le coach te propose de jouer avec la réserve pour du rythme.|person.2.fill|2F6FE0||Rester avec le groupe|house.fill|Tu restes dans ta zone de confort.|en:6||Descendre jouer|figure.run|Du temps de jeu en plus.|sp:0.5 pa:0.4 en:-10 co:3
ENTRAÎNEMENT|COMMUNE|Stage de printemps|Une semaine de travail au soleil avec toute l'équipe.|sun.max.fill|FF9F3A||Profiter du climat|sun.max.fill|Tu te ressources.|en:12 fa:1||Charger les séances|flame.fill|Le volume est énorme.|ph:0.8 sp:0.4 en:-14
ENTRAÎNEMENT|COMMUNE|Séance de tirs|Un gardien de la réserve reste après l'entraînement.|scope|E0405A||Placer tes frappes|scope|Tu touches les poteaux, puis la lucarne.|sh:1.0 en:-6||Frapper fort|bolt.fill|Quelques frappes énormes.|sh:0.6 ph:0.4 en:-8
ENTRAÎNEMENT|COMMUNE|Travail aérien|Le coach veut te voir gagner les duels de la tête.|arrow.up.right|2F6FE0||Tête devant le but|scope|Tes têtes se précisent.|sh:0.8 en:-6||Sauts et appuis|figure.jumprope|Tu sautes plus haut.|ph:0.9 en:-8
ENTRAÎNEMENT|COMMUNE|Touche et jeu long|Un atelier de relances avec le gardien.|arrow.up.right|1FA971||Passes longues|arrow.up.right|Tes ouvertures sont tranchantes.|pa:1.0 en:-6||Jeu court|arrow.left.arrow.right|Tu fluidifies le jeu.|pa:0.6 en:-3
ENTRAÎNEMENT|COMMUNE|Séance de récupération active|La veille de match, la séance est légère.|leaf.fill|23B6C9||Marcher|figure.walk|Tu te détends.|en:10||Rester sur le terrain|soccerball|Tu touches un peu le ballon.|pa:0.4 en:2
ENTRAÎNEMENT|COMMUNE|Intensité maximale|Le coach décrète un jour très dur.|flame.fill|E0405A||Donner tout|flame.fill|Tu finis les jambes lourdes, mais plus fort.|sp:0.6 ph:0.6 en:-16 co:5||Gérer ton effort|battery.50|Tu économises pour le match.|en:6 co:-3
ENTRAÎNEMENT|COMMUNE|Gardien en échauffement|Un gardien te demande de l'aider à s'échauffer.|hand.raised.fill|1FA971||Lui tirer dessus|scope|Tu frappes des dizaines de ballons.|sh:0.7 en:-6||Lui envoyer des centres|arrow.up.right|Tes centres gagnent en précision.|pa:0.7 en:-6
ENTRAÎNEMENT|COMMUNE|Piquet sur terrain gelé|Le terrain est dur et gelé ce matin.|snowflake|4DA3FF||Annuler|house.fill|Tu restes au chaud.|en:8||S'entraîner quand même|figure.run|Tu adaptes ton jeu.|sp:0.5 ph:0.7 en:-12
ENTRAÎNEMENT|COMMUNE|Le défi du coach|Le coach lance un défi : dix penaltys d'affilée.|target|FFB81F||Relever le défi|flame.fill|Tu gardes la tête froide.|sh:0.9 en:-4 co:5||Laisser un coéquipier|hand.raised.fill|Tu l'encourages.|pa:0.5 fa:1 co:-2
VESTIAIRE|COMMUNE|Chambrage au vestiaire|Un coéquipier se moque de ta coupe de cheveux.|person.3.fill|1FA971||Rire avec eux|hands.clap.fill|L'ambiance est excellente.|pa:0.5 en:3||Ignorer|hand.raised.fill|Tu restes sérieux.|en:4 sh:0.3
VESTIAIRE|COMMUNE|Capitaine en retard|Le capitaine n'est pas là pour l'échauffement.|clock.fill|2F6FE0||Le couvrir|hand.thumbsup.fill|Tu gagnes sa confiance.|pa:0.6 fa:1||Le dire au coach|exclamationmark.bubble.fill|Le coach apprécie ta franchise.|me:1 fa:2 en:-2 co:3
VESTIAIRE|COMMUNE|Playlist du vestiaire|Tu peux choisir la musique avant le match.|music.note|A55CFF||Rap énergique|music.note|L'équipe monte en puissance.|sp:0.5 en:2||Musique calme|headphones|Tout le monde se concentre.|pa:0.5 en:4
VESTIAIRE|COMMUNE|Maillot oublié|Un coéquipier a oublié son maillot de rechange.|tshirt.fill|2F6FE0||Lui prêter le tien|tshirt.fill|Il te doit une fière chandelle.|pa:0.5 fa:1||Rire de lui|face.smiling.fill|Tout le vestiaire s'amuse.|en:3 so:1
VESTIAIRE|COMMUNE|Discours de mi-saison|Le capitaine te demande de dire quelques mots à l'équipe.|megaphone.fill|1FA971||Décliner|xmark|Tu restes en retrait.|en:4||Prendre la parole|megaphone.fill|Ton discours touche tout le monde.|pa:0.7 en:-4 fa:1
VESTIAIRE|COMMUNE|Repas d'équipe|Un buffet attend les joueurs après la séance.|fork.knife|FF9F3A||Repas équilibré|leaf.fill|Tu fais le plein de bons nutriments.|ph:0.5 en:8||Plaisir gourmand|fork.knife|Un régal, mais lourd.|en:12 so:1
VESTIAIRE|COMMUNE|Nouveau coéquipier|Un attaquant vient d'arriver et cherche sa place.|person.badge.plus|2F6FE0||Lui montrer la ville|map.fill|Vous devenez amis.|pa:0.6 en:-4 fa:1||Garder tes distances|hand.raised.fill|Tu protèges ta place.|sh:0.5 en:2
VESTIAIRE|COMMUNE|Vestiaire bruyant|Des chants sont lancés avant le match.|music.mic|FFB81F||Chanter avec eux|music.mic|L'ambiance est en fusion.|en:-2 fa:1 pa:0.3||Te concentrer|scope|Tu bloques le bruit.|sh:0.5 en:2
VESTIAIRE|COMMUNE|Désaccord tactique|Deux anciens se disputent sur le plan de jeu.|bubble.left.and.bubble.right.fill|E0405A||Calmer le jeu|hand.raised.fill|Tu apaises les tensions.|pa:0.8 en:-3||Choisir un camp|flag.fill|Tu t'attires des amis et des rivaux.|so:1 fa:1 en:-2
VESTIAIRE|COMMUNE|Anniversaire d'un joueur|Un coéquipier fête ses 30 ans.|birthday.cake.fill|FF5FA2||Participer à la fête|party.popper.fill|Belle soirée, belle ambiance.|pa:0.4 en:-6 fa:1||Offrir un cadeau|gift.fill|Petit geste, grand effet.|pa:0.6 ca:-80
VESTIAIRE|COMMUNE|Surnom du vestiaire|Le groupe te trouve un surnom drôle.|face.smiling.fill|2F6FE0||L'adopter|hand.thumbsup.fill|Tu es plus proche de tous.|pa:0.5 so:2||Le refuser|xmark|Tu veux être pris au sérieux.|sh:0.4 en:2
VESTIAIRE|COMMUNE|Pause jeux vidéo|Les joueurs lancent un tournoi sur console.|gamecontroller.fill|A55CFF||Jouer|gamecontroller.fill|Fous rires et cohésion.|pa:0.5 en:5||Faire une sieste|bed.double.fill|Tu recharges les batteries.|en:12
SANTÉ|COMMUNE|Nuit agitée|Tu as mal dormi et le réveil est dur.|moon.zzz.fill|23B6C9||Sieste réparatrice|bed.double.fill|Tu reprends des forces.|en:14||Forcer sur l'entraînement|flame.fill|Tu serres les dents.|sp:0.4 ph:0.4 en:-12
SANTÉ|COMMUNE|Bilan médical|Le médecin du club passe te voir.|cross.case.fill|23B6C9||Tout faire|checkmark|Rien à signaler, tu es serein.|en:8||Faire l'impasse|xmark|Tu perds du temps mais gagnes du repos.|en:4
SANTÉ|COMMUNE|Hydratation|Le nutritionniste insiste sur l'eau et les repas.|drop.fill|4DA3FF||Suivre le plan|drop.fill|Ton énergie reste stable.|en:10 ph:0.3||Improviser|fork.knife|Tu manges ce qui te passe par la tête.|en:-3
SANTÉ|COMMUNE|Séance d'étirements|Le kiné propose un cours d'étirements en groupe.|figure.flexibility|23B6C9||Étirements doux|figure.flexibility|Ton corps se relâche.|ph:0.4 en:8||Yoga intense|figure.mind.and.body|Tu bouges comme jamais.|ph:0.8 sp:0.3 en:3
SANTÉ|COMMUNE|Petit rhume|Tu as un nez qui coule avant l'entraînement.|thermometer.medium|23B6C9||Rester au chaud|house.fill|Tu guéris vite.|en:12||Prendre sur toi|figure.run|Tu t'entraînes malgré tout.|sh:0.4 en:-10
SANTÉ|COMMUNE|Massage récupérateur|Un masseur propose ses services.|hands.sparkles.fill|23B6C9||Massage détente|hands.sparkles.fill|Tes muscles s'assouplissent.|ph:0.3 en:14||Massage profond|hands.sparkles.fill|Douloureux mais efficace.|ph:0.7 en:8
SANTÉ|COMMUNE|Sommeil et écrans|Le staff te conseille de couper les écrans le soir.|iphone.slash|2F6FE0||Suivre le conseil|moon.zzz.fill|Tu dors mieux.|en:14||Scroller encore|iphone|Tu gagnes en followers, perds en énergie.|en:-6 so:2
SANTÉ|COMMUNE|Cure de vitamines|Le médecin te propose une cure de vitamines.|pills.fill|1FA971||Accepter|checkmark|Tu retrouves du tonus.|en:12 ph:0.3||Refuser|xmark|Tu préfères manger naturel.|en:4
SANTÉ|COMMUNE|Visite chez le dentiste|Un contrôle est prévu pendant ton jour de repos.|cross.fill|23B6C9||Y aller|checkmark|Tout va bien.|en:2||Reporter|clock.fill|Tu te reposes à la maison.|en:8
SANTÉ|COMMUNE|Cryothérapie|Le club investit dans une chambre froide.|snowflake|4DA3FF||Essayer|snowflake|Choc glacé et récupération flash.|ph:0.5 en:14||Passer|xmark|Tu préfères le chaud.|en:3
SANTÉ|COMMUNE|Douleur au mollet|Une petite gêne apparaît à l'entraînement.|bandage.fill|E0405A||Arrêter la séance|hand.raised.fill|Tu préviens le soigneur.|en:10||Serrer les dents|flame.fill|Ça passe, mais tu forces.|sp:0.4 en:-12
MÉDIAS|COMMUNE|Interview pour une radio|Une radio locale te tend le micro.|mic.fill|A55CFF||Répondre simplement|mic.fill|Ton interview est sobre et appréciée.|me:2 fa:1 en:-3||Faire le show|sparkles|Tu amuses les auditeurs.|me:3 so:2 en:-5
MÉDIAS|COMMUNE|Vidéo pour les réseaux|Le club veut une vidéo de toi en train de jongler.|video.fill|A55CFF||Jongler à fond|soccerball|La vidéo cartonne.|so:4 en:-5||Dire non|xmark|Tu protèges ton image.|en:4
MÉDIAS|COMMUNE|Photo avec un supporter|Un jeune supporter veut un cliché avec toi.|camera.fill|FF5FA2||Poser|camera.fill|Un sourire qui tourne vite sur la toile.|so:2 fa:3 en:-2||Signer et partir|pencil|Tu gagnes du temps.|fa:1 en:2
MÉDIAS|COMMUNE|Question piège|Un journaliste te pose une question sur ton coach.|questionmark.bubble.fill|2F6FE0||Esquiver|hand.raised.fill|Tu restes diplomate.|me:1 fa:1||Répondre franchement|megaphone.fill|Ça crée un petit scandale.|me:4 fa:-2
MÉDIAS|COMMUNE|Collaboration avec une marque|Une marque de boissons veut ton visage.|banknote.fill|FFB81F||Signer|signature|Revenu bienvenu, image en vue.|me:2 so:2 ca:350||Refuser|xmark|Tu gardes ton indépendance.|fa:2 en:3
MÉDIAS|COMMUNE|Live sur les réseaux|Tu peux répondre en direct aux questions des fans.|video.fill|FF5FA2||Lancer le live|video.fill|Les fans adorent.|so:4 fa:2 en:-6||Rester discret|moon.zzz.fill|Tu te reposes.|en:6
MÉDIAS|COMMUNE|Documentaire sur le club|Une équipe de tournage suit le groupe.|film.fill|A55CFF||Te mettre en avant|film.fill|Tu es à l'écran.|me:4 so:1 en:-5||Laisser les anciens|person.2.fill|Tu te fonds dans le groupe.|pa:0.5 fa:1
MÉDIAS|COMMUNE|Rumeur de transfert|Un site annonce ton départ pour un autre club.|newspaper.fill|2F6FE0||Démentir|checkmark.seal.fill|Tu rassures les supporters.|fa:3 me:1||Entretenir le flou|questionmark|Le buzz monte.|me:5 fa:-2
MÉDIAS|COMMUNE|Jeu vidéo officiel|Un jeu vidéo veut t'ajouter parmi ses joueurs.|gamecontroller.fill|A55CFF||Accepter|gamecontroller.fill|Ta note numérique fait parler.|me:3 so:3 ca:250||Décliner|xmark|Tu préfères le terrain.|sh:0.4 en:3
MÉDIAS|COMMUNE|Message d'un ancien|Une légende du club t'envoie un message.|message.fill|FFB81F||Répondre longuement|message.fill|Tu échanges des conseils précieux.|pa:0.7 me:1||Remercier|hand.thumbsup.fill|Court et poli.|fa:1
MÉDIAS|COMMUNE|Critique d'un consultant|Un consultant télé trouve que tu joues trop perso.|tv.fill|E0405A||Lui répondre sur le terrain|scope|Ton prochain match sera ta réponse.|sh:0.6 en:-4||Lui répondre sur les réseaux|iphone|Les débats enflamment la toile.|so:4 fa:-1
MÉDIAS|COMMUNE|Podcast des supporters|Un podcast de fans te propose une visite.|headphones|A55CFF||Accepter|mic.fill|Les fans sont ravis.|fa:4 so:1 en:-4||Refuser|xmark|Pas le temps.|en:4
VIE PERSO|COMMUNE|Soirée cinéma|Une nouvelle sortie te tente.|popcorn.fill|A55CFF||Aller au ciné|popcorn.fill|Une bonne soirée loin du foot.|en:8 so:1||Rester étudier|book.fill|Tu t'améliores en tactique.|pa:0.5 en:-3
VIE PERSO|COMMUNE|Dîner chez ta famille|Tes parents t'invitent pour un repas du dimanche.|fork.knife|FF9F3A||Y aller|house.fill|Réconfort et cuisine maison.|en:14 fa:1||S'entraîner|figure.run|Tu travailles ton jeu.|sh:0.6 en:-6
VIE PERSO|COMMUNE|Déménagement|Tu peux changer d'appartement.|house.fill|2F6FE0||Rester|house.fill|Tu gardes tes repères.|en:5||Déménager|shippingbox.fill|Nouveau décor, nouvelle énergie.|en:8 ca:-150 so:1
VIE PERSO|COMMUNE|Permis de conduire|Tu as ton examen de conduite cette semaine.|car.fill|FF9F3A||Réviser|book.fill|Tu le décroches avec brio.|en:2 fa:1||Reporter|clock.fill|Tu te concentres sur le foot.|sh:0.4 en:-3
VIE PERSO|COMMUNE|Week-end à la mer|Tes amis t'invitent à la plage.|sun.max.fill|23B6C9||Y aller|sun.max.fill|Tu reviens reposé.|en:16||Rester|house.fill|Tu t'entraînes seul.|ph:0.6 en:-6
VIE PERSO|COMMUNE|Chien adopté|Tu hésites à adopter un chiot.|pawprint.fill|FF9F3A||L'adopter|pawprint.fill|Il te redonne le sourire.|en:8 so:2||Attendre|clock.fill|Ce n'est pas le bon moment.|en:3
VIE PERSO|COMMUNE|Concert|Ton groupe préféré joue en ville.|music.note|A55CFF||Y aller|music.note|Tu t'éclates, la voix cassée.|en:10 so:1||Dormir|bed.double.fill|Soirée tranquille.|en:12
VIE PERSO|COMMUNE|Bénévolat dans le quartier|Un club de jeunes cherche des intervenants.|hands.sparkles.fill|1FA971||Y aller|heart.fill|Les petits sont ravis.|pa:0.5 fa:3 en:-6||Décliner poliment|hand.raised.fill|Tu te ménages.|en:5
VIE PERSO|COMMUNE|Nouvelle coupe|Tu changes de look.|scissors|FF5FA2||Tenter l'audace|sparkles|Tout le monde en parle.|so:3 fa:1||Rester classique|hand.thumbsup.fill|Tu gardes le style.|en:3
VIE PERSO|COMMUNE|Vacances anticipées|Une semaine calme s'annonce, tu peux t'évader.|airplane|23B6C9||Partir un peu|airplane|Un bol d'air frais.|en:16||Rester à l'entraînement|figure.run|Tu bosses pendant que les autres dorment.|sp:0.5 sh:0.5 en:-10
VIE PERSO|COMMUNE|Cours du soir|Tu peux suivre un cours de langue.|book.fill|2F6FE0||Y aller|graduationcap.fill|Tu communiques mieux dans le vestiaire.|pa:0.5 en:-3||Passer|xmark|Une soirée tranquille.|en:6
VIE PERSO|COMMUNE|Panne de voiture|Ton véhicule te lâche avant l'entraînement.|car.fill|E0405A||Faire du stop|figure.walk|Tu arrives essoufflé.|sp:0.3 en:-6||Appeler un taxi|phone.fill|Tu perds un peu d'argent.|ca:-60 en:2
ARGENT|COMMUNE|Épargne ou dépense|Ta prime tombe.|banknote.fill|FFB81F||Épargner|banknote.fill|Tu mets de côté.|ca:250 en:2||Te faire plaisir|cart.fill|Un petit cadeau pour toi.|ca:-120 en:6
ARGENT|COMMUNE|Prime de match|Le club offre une prime à ceux qui gagnent.|banknote.fill|FFB81F||La partager|hands.clap.fill|Tu soudes le groupe.|pa:0.5 fa:2 ca:100||La garder|banknote.fill|Un joli bonus.|ca:350
ARGENT|COMMUNE|Conseiller financier|Un conseiller te propose de gérer ton argent.|chart.bar.fill|FFB81F||Accepter|checkmark|Tu places des économies.|ca:300 en:-2||Refuser|xmark|Tu gères seul.|en:3
ARGENT|COMMUNE|Cadeau à ta famille|Tu peux gâter ta famille.|gift.fill|FF5FA2||Offrir un beau cadeau|gift.fill|Ils sont émus.|ca:-200 en:8 fa:1||Un petit geste|heart.fill|Simple et sincère.|ca:-50 en:4
ARGENT|COMMUNE|Équipement de luxe|Un équipementier t'offre une nouvelle paire.|shoeprints.fill|2F6FE0||L'essayer|figure.run|Tes appuis sont plus nets.|sp:0.6 en:-3||La refuser|xmark|Tu gardes tes habitudes.|en:3
ARGENT|COMMUNE|Investir dans un resto|Un ami te propose de miser sur son restaurant.|fork.knife|FF9F3A||Miser|banknote.fill|Les clients affluent.|ca:400 so:1||Passer|xmark|Trop risqué.|en:3
ARGENT|COMMUNE|Don à ton ancien club|Ton club formateur manque de ballons.|gift.fill|1FA971||Faire un don|heart.fill|Les petits te remercient.|ca:-150 fa:3 me:1||Garder l'argent|banknote.fill|Tu restes prudent.|ca:100
ARGENT|COMMUNE|Prime de fin de mois|Le club te verse une petite prime.|creditcard.fill|FFB81F||L'encaisser|banknote.fill|Un petit coup de pouce.|ca:300||La partager|hands.clap.fill|Les staffs t'adorent.|ca:100 fa:2 pa:0.4
ARGENT|COMMUNE|Bijou tape-à-l'œil|Un joaillier propose une montre voyante.|sparkles|FFB81F||Acheter|creditcard.fill|Tout le monde la remarque.|ca:-300 so:3||Résister|hand.thumbsup.fill|Image de sobriété.|fa:2
ARGENT|COMMUNE|Contrat de sponsor local|Un garage du coin veut ton nom.|briefcase.fill|FFB81F||Accepter|signature|Un petit complément.|ca:300 me:1||Refuser|xmark|Tu gardes ta liberté.|en:3
FANS|COMMUNE|Séance de dédicaces|Les supporters font la queue.|pencil|FF5FA2||Rester longtemps|pencil|Tu signes tout, jusqu'au dernier.|fa:5 so:2 en:-8||Rester un peu|clock.fill|Tu signes quelques maillots.|fa:2 en:-2
FANS|COMMUNE|Jeune fan malade|Un petit fan rêve de te rencontrer.|heart.fill|FF5FA2||Lui rendre visite|heart.fill|Un moment fort.|fa:5 me:2 en:-6||Lui envoyer un maillot|gift.fill|Un geste touchant.|fa:3 en:-1
FANS|COMMUNE|Banderole à ton nom|Une banderole apparaît dans le virage.|flag.fill|E0405A||La saluer|hand.wave.fill|Le stade explose.|fa:4 so:2||Rester concentré|scope|Tu gardes les yeux sur le terrain.|sh:0.5 en:2
FANS|COMMUNE|Critique des supporters|Quelques sifflets ont été entendus.|hand.thumbsdown.fill|E0405A||Les ignorer|wind|Tu te concentres sur le jeu.|sh:0.4 en:3||Leur répondre|megaphone.fill|Tu apaises un peu.|me:2 fa:1 en:-4
FANS|COMMUNE|Association de supporters|Un groupe de fans t'invite à leur soirée.|person.3.fill|E0405A||Y aller|party.popper.fill|Une ambiance de folie.|fa:5 en:-6||Envoyer un message|message.fill|Un petit mot qui fait plaisir.|fa:2
FANS|COMMUNE|Trophée de mi-saison|Les fans élisent le joueur du mois.|trophy.fill|FFB81F||Remercier|hands.clap.fill|Tu rends hommage au groupe.|fa:3 pa:0.4||Savourer|star.fill|Tu profites du moment.|fa:2 so:2
FANS|COMMUNE|Concours de jonglage|Le club organise un concours avec les enfants.|soccerball|FF9F3A||Participer|soccerball|Éclats de rire garantis.|fa:4 sp:0.3 en:-5||Juger|eye.fill|Tu t'amuses de loin.|fa:2 en:1
FANS|COMMUNE|Visite du centre de formation|Tu retournes voir les jeunes du centre.|person.3.fill|1FA971||Parler à tous|hand.raised.fill|Tu inspires les petits.|fa:3 pa:0.5 en:-5||Faire une photo|camera.fill|Un moment simple.|fa:2 so:1
FANS|COMMUNE|Chant dédié à ton équipe|Les supporters veulent chanter pour toute l'équipe.|music.mic|E0405A||Chanter avec eux|music.mic|Le virage vibre.|fa:4 pa:0.3 en:-3||Applaudir|hands.clap.fill|Tu remercies tout le monde.|fa:2
FANS|COMMUNE|Boutique du club|Ton maillot est le plus vendu.|cart.fill|FFB81F||Faire un tour|cart.fill|Les fans te croisent.|fa:3 so:1||Rester à l'entraînement|figure.run|Pas le temps.|sh:0.4 en:-3
MENTAL|COMMUNE|Pression du public|Tu sens le poids des attentes.|brain.head.profile|8A5CFF||Respirer|wind|Tu retrouves ton calme.|en:8||Visualiser|eye.fill|Tu imagines tes gestes.|sh:0.5 pa:0.4 en:-3
MENTAL|COMMUNE|Rituel d'avant-match|Tu peux te créer un rituel.|sparkles|8A5CFF||Musique|headphones|Tu entres dans ta bulle.|sh:0.4 en:5||Silence|moon.zzz.fill|Tu te vides l'esprit.|pa:0.4 en:5
MENTAL|COMMUNE|Mauvais match|Tu as raté plein d'occasions.|cloud.rain.fill|8A5CFF||Passer à autre chose|wind|Tu relativises.|en:8||Refaire les gestes|scope|Tu t'acharnes.|sh:0.8 en:-6
MENTAL|COMMUNE|Rendez-vous avec le psy|Le club propose un préparateur mental.|brain.head.profile|8A5CFF||Y aller|checkmark|Il te donne des outils.|sh:0.5 pa:0.5 en:2||Le remettre|clock.fill|Tu gères seul.|en:3
MENTAL|COMMUNE|Objectif de la saison|Tu fixes ton objectif.|flag.fill|FFB81F||Buts|scope|Tu veux être décisif.|sh:0.8 en:-3||Passes|arrow.triangle.branch|Tu veux être le chef d'orchestre.|pa:0.8 en:-3
MENTAL|COMMUNE|Confiance en soi|Une série de bons matchs te donne des ailes.|star.fill|8A5CFF||Rester humble|hand.raised.fill|Tu gardes les pieds sur terre.|pa:0.5 fa:2||Y croire|flame.fill|Tu te sens invincible.|sh:0.7 so:1 en:-3
MENTAL|COMMUNE|Comparaison|Tu te compares à un joueur de ton âge.|person.2.fill|8A5CFF||Le féliciter|hands.clap.fill|Tu apprends de lui.|pa:0.5 fa:1||Le dépasser|flame.fill|Tu veux faire mieux.|sp:0.4 sh:0.4 en:-6
MENTAL|COMMUNE|Journée sans ballon|Tu peux couper totalement du foot.|leaf.fill|23B6C9||Couper|leaf.fill|Tu recharges les batteries.|en:16||Visionner un match|tv.fill|Tu ne décroches jamais.|pa:0.5 en:2
CARRIÈRE|COMMUNE|Convocation en sélection|Le sélectionneur t'observe.|flag.fill|2F6FE0||Viser la sélection|flag.fill|Tu veux briller.|sh:0.5 pa:0.5 en:-8 me:2||Rester discret|hand.raised.fill|Tu laisses faire.|en:4
CARRIÈRE|RARE|Offre d'un autre club|Un autre club te tente avec un meilleur salaire.|envelope.fill|FFB81F||Refuser|xmark|Tu restes fidèle.|fa:4 en:3||Négocier|briefcase.fill|Tu obtiens une augmentation.|ca:500 me:2 fa:-2
CARRIÈRE|COMMUNE|Match amical|Un match amical est prévu cette semaine.|soccerball|1FA971||Jouer à fond|flame.fill|Tu cherches à briller.|sp:0.5 sh:0.5 en:-10||Jouer tranquille|figure.walk|Tu te fais plaisir.|pa:0.5 en:4
CARRIÈRE|COMMUNE|Détecteur de talents|Un recruteur est dans les tribunes.|eye.fill|2F6FE0||Essayer de l'impressionner|flame.fill|Tu fais le show.|sh:0.5 me:2 en:-8||Jouer ton jeu|soccerball|Tu restes naturel.|pa:0.6 en:-2
CARRIÈRE|COMMUNE|Poste inhabituel|Le coach veut te tester à un autre poste.|arrow.triangle.swap|2F6FE0||Accepter|checkmark|Tu apprends un nouveau rôle.|sp:0.5 pa:0.5 en:-6 co:5||Refuser|xmark|Tu préfères ton poste.|sh:0.5 en:3 co:-5
CARRIÈRE|COMMUNE|Trophée jeune espoir|Tu es nominé pour un trophée.|trophy.fill|FFB81F||Y aller|party.popper.fill|Tu brilles sur le tapis rouge.|me:4 so:2 en:-6||Rester s'entraîner|figure.run|Tu laisses les photographes.|sh:0.6 en:-4
CARRIÈRE|COMMUNE|Mentor|Un ancien du club veut te conseiller.|person.badge.shield.checkmark.fill|FFB81F||Écouter|hand.raised.fill|Il te livre ses secrets.|pa:0.8 sh:0.4 en:-3||Faire à ta manière|scope|Tu gardes ton style.|sh:0.6 en:1
CARRIÈRE|COMMUNE|Visite du président|Le président passe voir l'équipe.|crown.fill|FFB81F||Lui parler|megaphone.fill|Il note ton ambition.|me:2 fa:2||Le saluer|hand.wave.fill|Un poli bonjour.|fa:1 en:2
CARRIÈRE|COMMUNE|Bilan de mi-saison|Le staff fait le point sur tes statistiques.|chart.bar.fill|2F6FE0||Viser plus de buts|scope|Tu veux marquer plus.|sh:0.8 en:-4||Viser plus de passes|arrow.triangle.branch|Tu veux créer plus.|pa:0.8 en:-4
CARRIÈRE|COMMUNE|Capitanat|Le coach te parle du brassard.|crown.fill|FFB81F||Le viser|crown.fill|Tu montres l'exemple.|pa:0.7 fa:2 en:-5 co:3||Rester dans le rang|hand.raised.fill|Tu apprends encore.|en:3
COACH|COMMUNE|Nouveau schéma tactique|Le coach change son système de jeu.|lightbulb.fill|2F6FE0||T'adapter|lightbulb.fill|Tu comprends vite.|pa:0.7 en:-4 co:4||Réclamer l'ancien|xmark|Tu trouves ça plus simple.|en:3 co:-4
COACH|COMMUNE|Remplaçant|Tu commences sur le banc cette semaine.|chair.lounge.fill|2F6FE0||Soutenir tes coéquipiers|hands.clap.fill|Tu es un bon coéquipier.|pa:0.5 fa:2 co:4||Grogner|flame.fill|Tu veux ta place.|sh:0.5 en:-6 co:-6
COACH|COMMUNE|Consigne spéciale|Le coach te donne une tâche défensive.|shield.fill|2F6FE0||Bien l'appliquer|checkmark|Tu gagnes la confiance du coach.|ph:0.7 pa:0.4 en:-5 co:6||Jouer ton jeu|flame.fill|Tu prends des risques.|sh:0.6 en:-3 co:-4
COACH|COMMUNE|Entraîneur adjoint|L'adjoint te propose un travail individuel.|person.badge.plus|2F6FE0||Accepter|checkmark|Tu progresses vite.|sp:0.5 sh:0.5 en:-8 co:4||Se reposer|bed.double.fill|Tu récupères.|en:10 co:-2
COACH|COMMUNE|Critique constructive|Le coach te reproche tes pertes de balle.|exclamationmark.bubble.fill|E0405A||L'écouter|hand.raised.fill|Tu t'améliores.|pa:0.8 en:-2 co:5||Te justifier|bubble.left.fill|Tu argumentes.|me:1 en:-2 co:-5
COUPE|COUPE|Veille de coupe|Dernier entraînement avant le choc.|trophy.fill|FFB81F||Séance légère|battery.100|Tu arrives frais.|en:12||Dernier travail tactique|lightbulb.fill|Tu connais ton rôle.|pa:0.6 sh:0.4 en:-5
COUPE|COUPE|Tifo en l'honneur|Les supporters préparent un tifo géant.|flag.fill|E0405A||Les remercier|hands.clap.fill|Ça te donne la chair de poule.|fa:4 en:-2||Te concentrer|scope|Tu restes dans ta bulle.|sh:0.6 en:2
COUPE|COUPE|Adversaire redouté|Le prochain adversaire est un favori.|shield.fill|7B5CFF||Le craindre|eye.fill|Tu l'étudies en détail.|pa:0.6 sh:0.3 en:-3||Le provoquer|flame.fill|Tu montes la pression.|me:4 sh:0.5 en:-5
COUPE|COUPE|Mise au vert|Une nuit à l'hôtel avec tout le groupe.|bed.double.fill|1FA971||Sortir marcher|figure.walk|Tu aères ta tête.|en:8||Rester en chambre|tv.fill|Tu visionnes des vidéos.|pa:0.5 en:5
COUPE|COUPE|Penalty à l'entraînement|Le coach veut un tireur désigné.|scope|FFB81F||Te proposer|hand.raised.fill|Tu prends tes responsabilités.|sh:0.9 en:-5 co:2||Laisser faire|hands.clap.fill|Tu soutiens le tireur.|pa:0.4 en:3 co:1
COUPE|COUPE|Blessure d'un titulaire|Un cadre est blessé juste avant la coupe.|bandage.fill|E0405A||Prendre sa place|flame.fill|Tu veux saisir ta chance.|sp:0.5 sh:0.5 en:-8||Le soutenir|hands.clap.fill|Tu restes solidaire.|pa:0.5 fa:2
COUPE|COUPE|Pression médiatique|Les journalistes te réclament avant le grand soir.|mic.fill|A55CFF||Parler|mic.fill|Tu assures le spectacle.|me:4 so:2 en:-5||Rester muet|hand.raised.fill|Tu protèges ta bulle.|en:5
COUPE|COUPE|Pelouse mouillée|La pelouse est détrempée avant le match.|cloud.rain.fill|4DA3FF||Adapter ton jeu|figure.run|Tu prends tes repères.|sp:0.4 ph:0.5 en:-6||Ne rien changer|soccerball|Tu gardes ton style.|pa:0.4 en:2
COUPE|COUPE|Prime de qualification|Le club promet une prime en cas de qualification.|banknote.fill|FFB81F||Y penser|banknote.fill|Ça motive.|sh:0.5 ca:150 en:-3||T'en moquer|hand.raised.fill|Tu joues pour la gloire.|pa:0.5 fa:2
COUPE|COUPE|Message d'un ancien|Un ancien vainqueur de la coupe t'écrit.|message.fill|FFB81F||Le lire en équipe|person.3.fill|Il transmet l'esprit coupe.|pa:0.6 fa:2 en:-2||Le garder pour toi|hand.raised.fill|Tu t'en inspires seul.|sh:0.5 en:2
COUPE|COUPE|Hymne et frissons|Tu entends l'hymne dans le tunnel.|music.note|FFB81F||Chanter fort|music.mic|Tu te sens porté.|fa:3 en:-2||Fermer les yeux|eye.slash.fill|Tu te concentres.|sh:0.5 en:3
COUPE|COUPE|Rituel de victoire|L'équipe décide d'un rituel avant le match.|sparkles|7B5CFF||Cercle d'équipe|person.3.fill|Tout le monde s'unit.|pa:0.6 fa:1||Chacun le sien|person.fill|Chacun reste dans sa bulle.|sh:0.5 en:3
"""
}
