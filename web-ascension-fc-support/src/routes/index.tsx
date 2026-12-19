import { createFileRoute, Link } from "@tanstack/react-router";
import { seo } from "@/lib/seo";

export const Route = createFileRoute("/")({
  head: (ctx) => seo(ctx, { title: "Ascension FC — Assistance", description: "Assistance et contact pour le jeu Ascension FC." }),
  component: Support,
});

function Support() {
  return (
    <main className="mx-auto min-h-screen max-w-3xl px-5 py-12 text-foreground">
      <p className="text-sm font-bold tracking-widest text-amber-500">ASCENSION FC</p>
      <h1 className="mt-2 text-4xl font-black">Assistance</h1>
      <p className="mt-4 text-lg leading-relaxed">
        Bienvenue dans Ascension FC. Si tu rencontres un problème (partie bloquée, sauvegarde, question de
        règles), contacte-nous à 
        <a className="font-semibold underline" href="mailto:clementveyrat512@gmail.com">clementveyrat512@gmail.com</a>.
      </p>
      <h2 className="mt-10 text-2xl font-bold">Sauvegarde</h2>
      <p className="mt-3 leading-relaxed">
        Ta partie est enregistrée automatiquement sur ton appareil. Aucun compte n'est nécessaire. Si tu
        désinstalles l'application, la partie locale peut être perdue.
      </p>
      <h2 className="mt-8 text-2xl font-bold">Réinitialiser une partie</h2>
      <p className="mt-3 leading-relaxed">
        Depuis l'onglet Profil, tu peux recommencer une nouvelle carrière.
      </p>
      <p className="mt-10">
        <Link className="font-semibold underline" to="/confidentialite">Politique de confidentialité</Link>
      </p>
      <p className="mt-8 text-sm text-muted-foreground">Dernière mise à jour : 17 décembre 2026</p>
    </main>
  );
}
