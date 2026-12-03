import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "EDUFLOW | Gestion scolaire",
  description:
    "EDUFLOW, une plateforme de gestion scolaire en préparation pour les établissements d’Afrique francophone.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  const isDemoMode = process.env.NEXT_PUBLIC_DEMO_MODE === "true";

  return (
    <html lang="fr" className="h-full antialiased">
      <body className="min-h-full">
        {isDemoMode && (
          <aside aria-label="Mode de démonstration" className="demo-mode-banner">
            <strong>Démonstration</strong>
            <span>
              LMO HIGH SCHOOL est une école fictive. Toutes les données affichées
              sont fictives.
            </span>
          </aside>
        )}
        {children}
      </body>
    </html>
  );
}
