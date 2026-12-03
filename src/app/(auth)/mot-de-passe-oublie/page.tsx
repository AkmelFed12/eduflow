import Link from "next/link";
import { hasSupabaseConfig } from "@/lib/supabase/config";
import { PasswordResetRequestForm } from "../auth-forms";

export default function ForgotPasswordPage() {
  return (
    <section aria-labelledby="auth-title" className="auth-card">
      <p className="eyebrow">Récupération du compte</p>
      <h1 className="auth-title" id="auth-title">
        Mot de passe oublié
      </h1>
      <p className="auth-description">
        Saisissez votre adresse e-mail pour recevoir un lien de réinitialisation.
      </p>
      <PasswordResetRequestForm disabled={!hasSupabaseConfig()} />
      <p className="auth-back-link">
        <Link href="/connexion">Retour à la connexion</Link>
      </p>
    </section>
  );
}
