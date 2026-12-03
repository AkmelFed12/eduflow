import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "EDUFLOW | Gestion scolaire",
  description:
    "EDUFLOW aide les établissements scolaires à gérer les dossiers des élèves, les présences et les évaluations dans des espaces dédiés.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="fr" className="h-full antialiased">
      <body className="min-h-full">{children}</body>
    </html>
  );
}
