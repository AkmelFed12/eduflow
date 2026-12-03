import { io } from "next/cache";
import { redirect } from "next/navigation";
import { Suspense } from "react";
import { hasSupabaseConfig } from "@/lib/supabase/config";
import { isMissingAuthUserError } from "@/lib/supabase/auth-errors";
import { createServerComponentClient } from "@/lib/supabase/server";
import { UpdatePasswordForm } from "../auth-forms";

async function NewPasswordContent() {
  if (!hasSupabaseConfig()) {
    return (
      <section aria-labelledby="auth-title" className="auth-card">
        <p className="eyebrow">Récupération du compte</p>
        <h1 className="auth-title" id="auth-title">
          Configuration requise
        </h1>
        <p className="auth-description">
          Configurez Supabase pour modifier le mot de passe.
        </p>
      </section>
    );
  }

  await io();
  const supabase = await createServerComponentClient();
  const {
    data: { user },
    error,
  } = await supabase.auth.getUser();

  if (isMissingAuthUserError(error)) {
    redirect("/connexion?etat=session-expiree");
  }
  if (error && error.name !== "AuthSessionMissingError") {
    throw error;
  }

  if (!user) {
    redirect("/connexion?etat=lien-expire");
  }

  return (
    <section aria-labelledby="auth-title" className="auth-card">
      <p className="eyebrow">Récupération du compte</p>
      <h1 className="auth-title" id="auth-title">
        Choisir un nouveau mot de passe
      </h1>
      <p className="auth-description">
        Définissez un mot de passe robuste pour votre compte EDUFLOW.
      </p>
      <UpdatePasswordForm disabled={false} />
    </section>
  );
}

export default function NewPasswordPage() {
  return (
    <Suspense
      fallback={
        <section aria-busy="true" className="auth-card" role="status">
          Chargement…
        </section>
      }
    >
      <NewPasswordContent />
    </Suspense>
  );
}
