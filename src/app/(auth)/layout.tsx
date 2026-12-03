import Link from "next/link";
import type { ReactNode } from "react";

export default function AuthLayout({ children }: { children: ReactNode }) {
  return (
    <main className="auth-page">
      <header className="auth-header">
        <Link aria-label="EDUFLOW, accueil" className="brand" href="/">
          <span aria-hidden="true" className="brand-mark">
            E
          </span>
          <span>EDUFLOW</span>
        </Link>
        <span className="header-note">Gestion scolaire</span>
      </header>
      {children}
      <footer className="auth-footer">
        <span>EDUFLOW School Management</span>
        <span>Accès réservé aux comptes autorisés</span>
      </footer>
    </main>
  );
}
