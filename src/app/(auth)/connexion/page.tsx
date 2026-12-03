import Link from "next/link";
import { Suspense } from "react";
import { hasSupabaseConfig } from "@/lib/supabase/config";
import { SignInForm } from "../auth-forms";

type Props = {
  searchParams: Promise<{ etat?: string }>;
};

async function SignInContent({ searchParams }: Props) {
  const { etat } = await searchParams;
  const initialError =
    etat === "lien-expire"
      ? "Le lien a expiré ou n’est plus valide. Demandez-en un nouveau."
      : etat === "session-expiree"
        ? "Votre session n’est plus valide. Connectez-vous de nouveau."
      : undefined;

  return (
    <section aria-labelledby="auth-title" className="auth-card">
      <p className="eyebrow">Espace sécurisé</p>
      <h1 className="auth-title" id="auth-title">
        Connexion
      </h1>
      <p className="auth-description">
        Connectez-vous avec les identifiants fournis par votre établissement.
      </p>
      <SignInForm
        disabled={!hasSupabaseConfig()}
        initialError={initialError}
      />
      <p className="auth-back-link">
        <Link href="/">Retour à l’accueil</Link>
      </p>
    </section>
  );
}

export default function SignInPage(props: Props) {
  return (
    <Suspense
      fallback={
        <section aria-busy="true" className="auth-card" role="status">
          Chargement…
        </section>
      }
    >
      <SignInContent searchParams={props.searchParams} />
    </Suspense>
  );
}
