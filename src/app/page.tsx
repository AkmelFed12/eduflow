import Link from "next/link";
import { connection } from "next/server";
import { Suspense } from "react";
import { z } from "zod";
import { hasSupabaseConfig } from "@/lib/supabase/config";
import { createServerComponentClient } from "@/lib/supabase/server";

const publicOrganizationsSchema = z.array(
  z.object({
    organization_id: z.string().uuid(),
    organization_name: z.string(),
    organization_slug: z.string(),
    website_url: z.string().url().nullable(),
    logo_url: z.string().url().nullable(),
  }),
);

export default function Home() {
  return (
    <main className="page-shell">
      <header className="site-header">
        <Link aria-label="EDUFLOW, accueil" className="brand" href="/">
          <span>EDUFLOW</span>
        </Link>
        <nav aria-label="Navigation principale" className="site-nav">
          <Link className="header-login" href="/connexion">
            Connexion
          </Link>
        </nav>
      </header>

      <section aria-labelledby="welcome-title" className="welcome">
        <div className="welcome-copy">
          <p className="eyebrow">Une plateforme pour les établissements</p>
          <h1 id="welcome-title">
            Chaque école,
            <br />
            <span>son espace de gestion.</span>
          </h1>
          <p className="welcome-description">
            EDUFLOW rassemble les outils du quotidien scolaire dans des espaces
            séparés. Les équipes accèdent uniquement aux établissements et aux
            fonctions autorisés pour leur rôle.
          </p>
          <div className="landing-actions">
            <Link className="landing-cta" href="#etablissements">
              Voir les établissements
            </Link>
            <Link className="landing-source" href="/connexion">
              Se connecter
            </Link>
          </div>
        </div>

        <aside aria-label="Fonctions de gestion scolaire" className="design-note">
          <p className="design-note-label">EDUFLOW</p>
          <h2 className="design-note-title">
            Les informations restent dans le bon établissement.
          </h2>
          <ul className="school-flow">
            <li className="school-flow-item">
              <span className="school-flow-name">Dossiers et classes</span>
              <span className="school-flow-detail">
                Inscriptions et annuaire scolaire
              </span>
            </li>
            <li className="school-flow-item">
              <span className="school-flow-name">Présences</span>
              <span className="school-flow-detail">
                Appel quotidien par classe
              </span>
            </li>
            <li className="school-flow-item">
              <span className="school-flow-name">Évaluations</span>
              <span className="school-flow-detail">
                Notes saisies par les équipes
              </span>
            </li>
          </ul>
          <p className="design-note-caption">
            Les autorisations sont contrôlées côté serveur et dans la base.
          </p>
        </aside>
      </section>

      <Suspense fallback={<PublicSchoolDirectoryFallback />}>
        <PublicSchoolDirectory />
      </Suspense>

      <section aria-label="Fonctions principales" className="landing-features">
        <article>
          <h2>Dossiers et classes</h2>
          <p>Organisez les inscriptions et retrouvez les informations scolaires.</p>
        </article>
        <article>
          <h2>Appel quotidien</h2>
          <p>Enregistrez les présences par classe et par date.</p>
        </article>
        <article>
          <h2>Évaluations</h2>
          <p>Consultez les notes enregistrées par les équipes autorisées.</p>
        </article>
      </section>

      <footer className="site-footer">
        <span>EDUFLOW · Gestion scolaire</span>
        <span>
          Développé par{" "}
          <a
            href="https://lmoporfolio.vercel.app"
            rel="noreferrer"
            target="_blank"
          >
            LMO SERVICES
          </a>
        </span>
      </footer>
    </main>
  );
}

async function PublicSchoolDirectory() {
  await connection();

  let organizations: z.infer<typeof publicOrganizationsSchema> = [];
  const directoryConfigured = hasSupabaseConfig();

  if (directoryConfigured) {
    const supabase = await createServerComponentClient();
    const { data, error } = await supabase.rpc("list_public_organizations");

    if (error) {
      throw new Error("Impossible de charger l’annuaire public des établissements.");
    }

    const parsedOrganizations = publicOrganizationsSchema.safeParse(data);
    if (!parsedOrganizations.success) {
      throw new Error("L’annuaire public a un format inattendu.");
    }

    organizations = parsedOrganizations.data;
  }

  return (
    <section
      aria-labelledby="directory-title"
      className="public-school-directory"
      id="etablissements"
    >
      <div className="school-directory-heading">
        <div>
          <p className="eyebrow">Annuaire public</p>
          <h2 id="directory-title">Établissements sur EDUFLOW</h2>
        </div>
        <p>
          Seuls les établissements qui ont activé leur présence publique
          apparaissent ici.
        </p>
      </div>

      {!directoryConfigured ? (
        <p className="directory-empty" role="status">
          L’annuaire sera disponible après la configuration de la plateforme.
        </p>
      ) : organizations.length === 0 ? (
        <p className="directory-empty" role="status">
          Aucun établissement n’a encore choisi d’apparaître dans l’annuaire.
        </p>
      ) : (
        <ul className="school-cards">
          {organizations.map((organization) => (
            <li className="school-card" key={organization.organization_id}>
              <div className="school-card-identity">
                {organization.logo_url ? (
                  // This URL is an explicitly public logo URL maintained by the school.
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    alt={`Logo de ${organization.organization_name}`}
                    height={64}
                    loading="lazy"
                    referrerPolicy="no-referrer"
                    src={organization.logo_url}
                    width={64}
                  />
                ) : (
                  <span aria-hidden="true" className="school-card-monogram">
                    {organization.organization_name.charAt(0)}
                  </span>
                )}
                <h3>{organization.organization_name}</h3>
              </div>
              {organization.website_url && (
                <a
                  className="school-card-website"
                  href={organization.website_url}
                  rel="noreferrer"
                  target="_blank"
                >
                  Site officiel
                </a>
              )}
              <div className="school-card-access">
                <Link
                  className="school-card-login"
                  href={`/connexion?ecole=${encodeURIComponent(organization.organization_slug)}&espace=administration`}
                >
                  Connexion administration
                </Link>
                <Link
                  className="school-card-login"
                  href={`/connexion?ecole=${encodeURIComponent(organization.organization_slug)}&espace=famille`}
                >
                  Espace élève et parent
                </Link>
              </div>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

function PublicSchoolDirectoryFallback() {
  return (
    <section
      aria-labelledby="directory-title"
      className="public-school-directory"
      id="etablissements"
    >
      <div className="school-directory-heading">
        <div>
          <p className="eyebrow">Annuaire public</p>
          <h2 id="directory-title">Établissements sur EDUFLOW</h2>
        </div>
        <p>
          Seuls les établissements qui ont activé leur présence publique
          apparaissent ici.
        </p>
      </div>
      <p className="directory-empty" role="status">
        Chargement de l’annuaire…
      </p>
    </section>
  );
}
