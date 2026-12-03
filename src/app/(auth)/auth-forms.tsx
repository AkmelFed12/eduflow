"use client";

import { useActionState } from "react";
import Link from "next/link";
import {
  requestPasswordReset,
  signIn,
  updatePassword,
  type AuthFormState,
} from "@/app/auth-actions";

function FormMessage({ state }: { state: AuthFormState }) {
  if (state.error) {
    return (
      <p className="form-message form-message-error" role="alert">
        {state.error}
      </p>
    );
  }

  if (state.success) {
    return (
      <p className="form-message form-message-success" role="status">
        {state.success}
      </p>
    );
  }

  return null;
}

export function SignInForm({
  initialError,
  disabled,
  schoolSlug,
  space,
}: {
  initialError?: string;
  disabled: boolean;
  schoolSlug: string;
  space: "" | "administration" | "famille";
}) {
  const [state, formAction, pending] = useActionState(signIn, {});
  const displayedState = state.error ? state : { error: initialError };

  return (
    <form action={formAction} className="auth-form">
      {schoolSlug && (
        <input name="schoolSlug" type="hidden" value={schoolSlug} />
      )}
      {space && <input name="space" type="hidden" value={space} />}
      <label htmlFor="email">Adresse e-mail</label>
      <input
        autoComplete="email"
        disabled={disabled || pending}
        id="email"
        maxLength={254}
        name="email"
        required
        type="email"
      />

      <div className="password-label-row">
        <label htmlFor="password">Mot de passe</label>
        <Link href="/mot-de-passe-oublie">Mot de passe oublié ?</Link>
      </div>
      <input
        autoComplete="current-password"
        disabled={disabled || pending}
        id="password"
        maxLength={256}
        name="password"
        required
        type="password"
      />

      <FormMessage state={displayedState} />
      {disabled && (
        <p className="form-message form-message-error" role="status">
          La connexion sera disponible après la configuration des variables
          Supabase locales.
        </p>
      )}
      <button className="auth-submit" disabled={disabled || pending} type="submit">
        {pending ? "Connexion…" : "Se connecter"}
      </button>
    </form>
  );
}

export function PasswordResetRequestForm({ disabled }: { disabled: boolean }) {
  const [state, formAction, pending] = useActionState(requestPasswordReset, {});

  return (
    <form action={formAction} className="auth-form">
      <label htmlFor="reset-email">Adresse e-mail</label>
      <input
        autoComplete="email"
        disabled={disabled || pending}
        id="reset-email"
        maxLength={254}
        name="email"
        required
        type="email"
      />
      <FormMessage state={state} />
      {disabled && (
        <p className="form-message form-message-error" role="status">
          Configurez Supabase pour activer la récupération du compte.
        </p>
      )}
      <button className="auth-submit" disabled={disabled || pending} type="submit">
        {pending ? "Envoi…" : "Envoyer le lien"}
      </button>
    </form>
  );
}

export function UpdatePasswordForm({ disabled }: { disabled: boolean }) {
  const [state, formAction, pending] = useActionState(updatePassword, {});

  return (
    <form action={formAction} className="auth-form">
      <label htmlFor="new-password">Nouveau mot de passe</label>
      <input
        autoComplete="new-password"
        disabled={disabled || pending}
        id="new-password"
        maxLength={256}
        minLength={12}
        name="password"
        required
        type="password"
      />
      <label htmlFor="confirm-password">Confirmer le mot de passe</label>
      <input
        autoComplete="new-password"
        disabled={disabled || pending}
        id="confirm-password"
        maxLength={256}
        minLength={12}
        name="confirmation"
        required
        type="password"
      />
      <p className="auth-hint">
        12 caractères minimum, avec une minuscule, une majuscule et un chiffre.
      </p>
      <FormMessage state={state} />
      <button className="auth-submit" disabled={disabled || pending} type="submit">
        {pending ? "Mise à jour…" : "Mettre à jour"}
      </button>
    </form>
  );
}
