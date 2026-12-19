import Foundation

/// 30 événements illustrés (ids 101–130). Les 1–14, 17, 21, 25 et 27 de cette série sont contextuels
/// (blessure, suspension, nouveau club, forme…) ; les autres rejoignent le tirage normal.
enum EventDeckNew {
    static let contextIDs: Set<Int> = Set(101...114).union([117, 121, 125, 127])

    static let all: [WeekEvent] = {
        var out: [WeekEvent] = []
        var id = 101
        for raw in table.split(separator: "\n") {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            let blocks = line.components(separatedBy: "||")
            guard blocks.count == 3 else { continue }
            let h = blocks[0].components(separatedBy: "|")
            let l = blocks[1].components(separatedBy: "|")
            let r = blocks[2].components(separatedBy: "|")
            guard h.count == 6, l.count == 4, r.count == 4 else { continue }
            out.append(WeekEvent(
                id: id, category: h[0], rarity: h[1], title: h[2], text: h[3], symbol: h[4],
                colors: [UInt32(h[5], radix: 16) ?? 0x2F6FE0, 0x0A1233],
                left: EventOption(label: l[0], symbol: l[1], result: l[2], fx: EventDeckExtra.parseFX(l[3])),
                right: EventOption(label: r[0], symbol: r[1], result: r[2], fx: EventDeckExtra.parseFX(r[3])),
                isCup: false, artID: id))
            id += 1
        }
        return out
    }()

    static let table = """
SANTÉ|COMMUNE|Séance de rééducation|Le kiné t'attend pour la séance du jour. Tu te sens presque prêt.|cross.case.fill|1ED6C8||Respecter le protocole|checkmark.shield.fill|Tu suis chaque exercice. Le genou te remercie.|en:8 ph:0.2 co:2 mo:2||Forcer le rythme|flame.fill|Tu accélères la reprise, mais ça tire un peu.|en:-6 ph:0.4 mo:3 co:-3
SANTÉ|COMMUNE|Le point avec le médecin|Le médecin du club fait le bilan de ta blessure.|stethoscope|2F6FE0||Suivre ses conseils|hand.thumbsup.fill|Plan clair, confiance totale.|en:10 co:3||Demander un second avis|person.2.fill|Un autre spécialiste confirme et te rassure.|me:1 en:4 mo:2
SANTÉ|COMMUNE|Le soutien des coéquipiers|Tes coéquipiers passent te voir à l'infirmerie.|person.3.fill|FFC933||Profiter de leur visite|heart.fill|Les rires font du bien au moral.|mo:6 fa:1 co:2||Rester au calme|moon.fill|Tu préfères te reposer.|en:5 mo:-2
SANTÉ|COMMUNE|Dans les tribunes|Tu regardes le match depuis les tribunes, loin du terrain.|person.fill.questionmark|A3B0E0||Encourager l'équipe|hands.clap.fill|Les supporters te remarquent et chantent ton nom.|fa:3 so:2 mo:3 co:3||Analyser le jeu|eye.fill|Tu notes chaque détail pour la suite.|pa:0.5 sh:0.3 mo:1
CARRIÈRE|COMMUNE|Retour du banc|Tu as manqué du temps de jeu ces derniers temps. Le coach te l'a fait comprendre.|chair.lounge.fill|FF9F3A||Rester prêt|figure.run|Tu bosses en silence, le coach le voit.|co:5 en:-3 mo:1||Montrer ta frustration|exclamationmark.bubble.fill|Ça se voit. Le coach n'apprécie pas.|mo:-3 co:-5 so:1
VIE PERSO|COMMUNE|Appel de la famille|Tes parents t'appellent. Ils te manquent depuis ton arrivée.|phone.fill|FF5FA2||Appeler longtemps|heart.fill|Une heure au téléphone, le cœur léger.|mo:7 en:-2||Écourter l'appel|clock.fill|Tu dois te concentrer, mais ça pince un peu.|sh:0.3 mo:-3
VIE PERSO|COMMUNE|Cours de langue|Pour mieux comprendre le vestiaire, un professeur te propose des cours.|character.book.closed.fill|2F6FE0||Prendre des cours|book.fill|Tu comprends les consignes bien plus vite.|pa:0.5 co:3 mo:2 en:-5||Te débrouiller|bubble.left.fill|Tu t'en sors avec les mains et le sourire.|en:3 co:-2
VESTIAIRE|COMMUNE|Premier jour au vestiaire|Nouveau maillot, nouvelles têtes. Tout le monde te regarde.|tshirt.fill|FFC933||Faire le tour de chacun|hand.wave.fill|Tu te présentes à tous. L'ambiance se détend.|co:4 mo:4 fa:1||Rester discret|person.fill|Tu observes avant de parler.|en:2 mo:-1
VIE PERSO|COMMUNE|Visite de la ville|Un coéquipier te propose de découvrir ta nouvelle ville.|building.2.fill|23B6C9||Visiter avec lui|map.fill|Café, stade, vieux quartier : tu te sens chez toi.|mo:5 en:-3 so:2||Rester à l'hôtel|bed.double.fill|Tu te reposes, tout simplement.|en:6
MÉDIAS|COMMUNE|Les critiques|Après ton dernier match, la presse n'a pas été tendre avec toi.|newspaper.fill|E0405A||Répondre sur les réseaux|bubble.left.fill|Tu réponds du tac au tac. Le buzz s'enflamme.|so:3 mo:-3 co:-3||Te remettre au travail|figure.run|Tu laisses parler tes jambes.|sh:0.5 pa:0.4 en:-6 mo:2 co:3
COACH|COMMUNE|Le brassard de capitaine|Le capitaine du club te prend à part pour parler de leadership.|star.fill|FFC933||Demander conseil|ear.fill|Il te livre ses secrets de vestiaire.|pa:0.6 co:4 mo:2||Dire tes ambitions|megaphone.fill|Tu affiches ton envie. Certains grincent des dents.|me:2 co:-2 sh:0.4
COACH|RARE|Bilan de mi-saison|Le coach te convoque pour faire le point à mi-parcours.|chart.bar.fill|2F6FE0||Fixer un objectif ambitieux|target|Tu vises haut. Le club prend note.|sh:0.6 en:-4 mo:2 re:1||Rester prudent|shield.fill|Tu préfères progresser pas à pas.|en:3 co:2
MÉDIAS|RARE|Rumeurs de transfert|Les journaux parlent d'un grand club intéressé par ton profil.|arrow.left.arrow.right|FF9F3A||Démentir calmement|hand.raised.fill|Tu restes focus sur ton club. Les supporters apprécient.|fa:3 co:3||Entretenir le flou|questionmark.bubble.fill|Tu laisses planer le mystère. Ta cote monte.|me:4 re:2 co:-3
MENTAL|COMMUNE|La vidéo de la faute|Une vidéo de ton tacle d'hier tourne en boucle.|video.fill|E0405A||Reconnaître la faute|hand.thumbsup.fill|Tu présentes tes excuses. Respect.|co:4 ph:0.3 mo:-1||Contester|exclamationmark.bubble.fill|Tu défends ta version. Le débat fait rage.|me:1 co:-4 mo:2
VESTIAIRE|COMMUNE|Chambrage entre amis|Un coéquipier te lance une vanne devant tout le monde.|face.smiling.fill|1FA971||Sourire|face.smiling|Tu encaisses avec le sourire. Le groupe adore.|mo:4 fa:1||Chambrer à ton tour|flame.fill|Tu renvoies une pique mémorable.|so:3 mo:3 co:-2
VIE PERSO|COMMUNE|Anniversaire surprise|Tes coéquipiers t'ont préparé un gâteau géant dans le vestiaire.|birthday.cake.fill|FF5FA2||Souffler les bougies|party.popper.fill|Chants, photos, éclats de rire.|mo:6 en:-3 fa:1||Écourter la fête|clock.fill|Tu pars te reposer tôt.|en:4 mo:-1
MÉDIAS|COMMUNE|Interview d'après-match|Un journaliste te tend le micro après ta performance.|mic.fill|4DA3FF||Parler du collectif|person.3.fill|Tu rends hommage à tes partenaires.|fa:2 co:3 me:2||Parler de toi|star.fill|Tu es fier de ton match, et ça se voit.|me:4 so:2 co:-3
FANS|COMMUNE|Le jonglage viral|Un fan te lance un défi de jonglage filmé.|sportscourt.fill|FF5FA2||Relever le défi|play.rectangle.fill|La vidéo cartonne sur les réseaux.|so:6 en:-4 pa:0.3 re:1||Passer|hand.raised.fill|Tu gardes ton énergie pour le terrain.|en:3
VIE PERSO|COMMUNE|Soirée jeux vidéo|Les copains te proposent une soirée console.|gamecontroller.fill|7B5CFF||Jouer deux heures|gamecontroller.fill|Fou rire garanti, mais la nuit sera courte.|mo:5 en:-6||Aller dormir|moon.zzz.fill|Tu choisis le sommeil.|en:10
FANS|RARE|Match de charité|Le club organise un match pour une bonne cause.|heart.circle.fill|FF5C6C||Jouer le match|soccerball|Tu te donnes à fond pour les enfants.|fa:4 me:2 en:-8 re:2||Envoyer un message|message.fill|Un geste simple et sincère.|so:2 fa:1
VIE PERSO|COMMUNE|L'école ou le centre|Tes devoirs s'accumulent à côté des entraînements.|graduationcap.fill|2F6FE0||Réviser sérieusement|book.fill|Tu prends de l'avance et l'esprit léger.|mo:2 en:-5 co:2||Rester au centre|figure.run|Tu bosses ton physique en plus.|ph:0.5 en:-6
ENTRAÎNEMENT|COMMUNE|Nouvelles chaussures|Un équipementier te propose de tester un nouveau modèle.|shoe.fill|FFC933||Les essayer|shoe.fill|La sensation de ballon est différente, tu t'adaptes.|sp:0.4 sh:0.4 en:-3||Garder les anciennes|checkmark.circle.fill|Tu restes fidèle à tes vieilles chaussures.|mo:1 en:2
FANS|COMMUNE|Pique-nique avec les supporters|Un groupe de supporters t'invite à déjeuner avant l'entraînement.|basket.fill|FF9F3A||Y aller|person.3.fill|Photos, sourires, chants : superbe moment.|fa:5 so:2 en:-5 mo:3||Décliner poliment|hand.raised.fill|Tu préfères te préparer au calme.|en:4
ENTRAÎNEMENT|COMMUNE|Footing au lever du jour|Il fait frais, le parc est vide. Une belle occasion de courir.|figure.run|1FA971||Courir dix kilomètres|figure.run|Souffle long, jambes solides.|ph:0.8 en:-8||Marcher tranquillement|figure.walk|Tu respires, tu réfléchis.|en:5 mo:2
SANTÉ|COMMUNE|Fatigue accumulée|Tes jambes sont lourdes depuis plusieurs jours.|battery.25|FF5C6C||Repos total|bed.double.fill|Tu dors, tu manges, tu récupères.|en:18 mo:2||Serrer les dents|flame.fill|Tu continues malgré tout.|ph:0.4 en:-8 co:2
VESTIAIRE|COMMUNE|Dîner d'équipe|Le capitaine organise un dîner avec tout le groupe.|fork.knife|FF9F3A||Participer|person.3.fill|L'ambiance est géniale, le groupe se resserre.|pa:0.5 co:3 mo:4 en:-3||Rentrer tôt|moon.fill|Tu veux être frais pour demain.|en:8
VIE PERSO|COMMUNE|Cours à distance|Ton lycée t'envoie le programme de la semaine.|laptopcomputer|2F6FE0||Suivre les cours|book.fill|Tu restes à jour sur tes devoirs.|mo:2 en:-4 co:2||Reporter à plus tard|clock.fill|Tu prends du repos.|en:4 mo:-1
SANTÉ|COMMUNE|Séance de yoga|Le préparateur propose une séance de souplesse.|figure.yoga|23B6C9||Séance complète|figure.yoga|Tu sors plus souple et plus léger.|ph:0.6 en:6||Étirements rapides|figure.flexibility|Un quart d'heure suffit.|en:3 ph:0.2
ENTRAÎNEMENT|COMMUNE|Concours de penalties|Les attaquants lancent un concours de penalties.|target|FFC933||Tirer cinquante penalties|scope|Ton geste devient automatique.|sh:0.9 en:-8||Travailler avec le gardien|hand.raised.fill|Tu lis les mouvements du gardien.|sh:0.5 pa:0.3 en:-4
MENTAL|COMMUNE|La provocation|Un adversaire te provoque après un duel musclé.|exclamationmark.triangle.fill|E0405A||Garder ton calme|hand.raised.fill|Tu respires, tu souris. Le coach est fier.|co:4 mo:2 fa:2||Répondre|flame.fill|Tu réponds du regard et des mots.|mo:3 so:3 co:-4 ph:0.2
"""
}
