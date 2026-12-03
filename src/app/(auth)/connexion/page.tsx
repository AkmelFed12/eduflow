import Link from "next/link";
import { Suspense } from "react";
import { z } from "zod";
import { hasSupabaseConfig } from "@/lib/supabase/config";
import { SignInForm } from "../auth-forms";

type Props = {
  searchParams: Promise<{
    etat?: string | string[];
    ecole?: string | string[];
    espace?: string | string[];
  }>;
};

const organizationSlugSchema = z
  .string()
  .regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/);
const loginSpaceSchema = z.enum(["administration", "famille"]);

function firstParam(value: string | string[] | undefined) {
  return Array.isArray(value) ? value[0] : value;
}

async function SignInContent({ searchParams }: Props) {
  const params = await searchParams;
  const etat = firstParam(params.etat);
  const requestedSchool = firstParam(params.ecole);
  const requestedSpace = firstParam(params.espace);
  const schoolSlug = organizationSlugSchema.safeParse(requestedSchool);
  const space = loginSpaceSchema.safeParse(requestedSpace);
  const hasLoginContext = requestedSchool !== undefined || requestedSpace !== undefined;
  const invalidLoginContext =
    hasLoginContext && (!schoolSlug.success || !space.success);
  const initialError = invalidLoginContext
    ? "Le lien de connexion à cet établissement n’est pas valide."
    : etat === "lien-expire"
      ? "Le lien a expiré ou n’est plus valide. Demandez-en un nouveau."
      : etat === "session-expiree"
        ? "Votre session n’est plus valide. Connectez-vous de nouveau."
        : undefined;

  return (
    <section aria-labelledby="auth-title" className="auth-card">
      <p className="eyebrow">
        {space.success
          ? space.data === "famille"
            ? "Espace élève et parent"
            : "Espace administration"
          : "Espace sécurisé"}
      </p>
      <h1 className="auth-title" id="auth-title">
        Connexion
      </h1>
      <p className="auth-description">
        {space.success
          ? "Connectez-vous avec l’adresse e-mail et le mot de passe associés à votre accès dans cet établissement."
          : "Connectez-vous avec les identifiants fournis par votre établissement."}
      </p>
      <SignInForm
        disabled={!hasSupabaseConfig() || invalidLoginContext}
        initialError={initialError}
        schoolSlug={schoolSlug.success ? schoolSlug.data : ""}
        space={space.success ? space.data : ""}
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
