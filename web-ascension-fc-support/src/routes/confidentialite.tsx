import { createFileRoute, Link } from "@tanstack/react-router";
import { seo } from "@/lib/seo";

export const Route = createFileRoute("/confidentialite")({
  head: (ctx) => seo(ctx, { title: "Ascension FC — Confidentialité", description: "Politique de confidentialité d'Ascension FC : aucune donnée personnelle collectée." }),
  component: Privacy,
});

function Privacy() {
  return (
    <main className="mx-auto min-h-screen max-w-3xl px-5 py-12 text-foreground">
      <p className="text-sm font-bold tracking-widest text-amber-500">ASCENSION FC</p>
      <h1 className="mt-2 text-4xl font-black">Politique de confidentialité</h1>
      <p className="mt-4 text-lg leading-relaxed">
        Ascension FC ne collecte aucune donnée personnelle. Le jeu fonctionne entièrement sur ton appareil :
        aucun compte, aucun suivi publicitaire, aucune analyse distante.
      </p>
      <h2 className="mt-10 text-2xl font-bold">Données stockées sur l'appareil</h2>
      <p className="mt-3 leading-relaxed">
        Ta partie (nom du joueur créé dans le jeu, statistiques, progression) est enregistrée localement sur
        ton appareil dans le dossier de données de l'application. Ces informations ne sont ni envoyées ni
        partagées.
      </p>
      <h2 className="mt-8 text-2xl font-bold">Cookies et suivi</h2>
      <p className="mt-3 leading-relaxed">
        L'application n'utilise ni cookies ni traceurs et ne suit pas ton activité dans d'autres applications
        ou sites.
      </p>
      <h2 className="mt-8 text-2xl font-bold">Partage</h2>
      <p className="mt-3 leading-relaxed">Aucune donnée n'est vendue ni partagée.</p>
      <h2 className="mt-8 text-2xl font-bold">Contact</h2>
      <p className="mt-3 leading-relaxed">
        Pour toute question : 
        <a className="font-semibold underline" href="mailto:clementveyrat512@gmail.com">clementveyrat512@gmail.com</a>
      </p>
      <p className="mt-10">
        <Link className="font-semibold underline" to="/">Assistance</Link>
      </p>
      <p className="mt-8 text-sm text-muted-foreground">Dernière mise à jour : 17 décembre 2026</p>
    </main>
  );
}
