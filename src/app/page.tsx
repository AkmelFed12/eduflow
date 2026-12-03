import Link from "next/link";

export default function Home() {
  return (
    <main className="page-shell">
      <header className="site-header">
        <Link aria-label="EDUFLOW, accueil" className="brand" href="/">
          <span aria-hidden="true" className="brand-mark">
            E
          </span>
          <span>EDUFLOW</span>
        </Link>
        <nav aria-label="Navigation principale" className="site-nav">
          <span className="header-note">Gestion scolaire</span>
          <Link className="header-login" href="/connexion">
            Connexion
          </Link>
        </nav>
      </header>

      <section aria-labelledby="welcome-title" className="welcome">
        <div className="welcome-copy">
          <p className="eyebrow">Une fondation pour mieux apprendre</p>
          <h1 id="welcome-title">
            Le quotidien de l’école,
            <br />
            <span>mieux organisé.</span>
          </h1>
          <p className="welcome-description">
            EDUFLOW est une plateforme de gestion scolaire en préparation pour
            les établissements d’Afrique francophone. Son développement
            commence par une base fiable, claire et pensée pour durer.
          </p>
          <div aria-label="État du projet" className="project-state">
            <span aria-hidden="true" className="state-indicator" />
            <span>Fondation en cours de mise en place</span>
          </div>
        </div>

        <aside aria-label="Principes de conception" className="design-note">
          <div aria-hidden="true" className="design-note-symbol">
            <span />
            <span />
            <span />
          </div>
          <p className="design-note-label">Conçu pour le terrain</p>
          <p className="design-note-text">
            Une expérience lisible sur ordinateur, tablette et téléphone,
            adaptée aux réalités des établissements scolaires.
          </p>
          <div className="design-note-rule" />
          <p className="design-note-caption">Côte d’Ivoire · Afrique francophone</p>
        </aside>
      </section>

      <footer className="site-footer">
        <span>EDUFLOW School Management</span>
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
