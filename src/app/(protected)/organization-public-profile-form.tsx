"use client";

import { useActionState } from "react";
import { useFormStatus } from "react-dom";
import {
  updateOrganizationPublicProfile,
  type AuthFormState,
} from "@/app/auth-actions";

function SubmitButton() {
  const { pending } = useFormStatus();

  return (
    <button className="auth-submit" disabled={pending} type="submit">
      {pending ? "Enregistrement…" : "Enregistrer le profil"}
    </button>
  );
}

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

export function OrganizationPublicProfileForm({
  organizationId,
  websiteUrl,
  logoUrl,
  isPublic,
}: {
  organizationId: string;
  websiteUrl: string | null;
  logoUrl: string | null;
  isPublic: boolean;
}) {
  const [state, formAction] = useActionState(
    updateOrganizationPublicProfile,
    {},
  );

  return (
    <details className="organization-public-profile">
      <summary>Profil public de l’établissement</summary>
      <form action={formAction} className="platform-admin-form">
        <input name="organizationId" type="hidden" value={organizationId} />
        <label htmlFor={`public-website-${organizationId}`}>
          Site officiel
        </label>
        <input
          autoComplete="url"
          defaultValue={websiteUrl ?? ""}
          id={`public-website-${organizationId}`}
          maxLength={2048}
          name="websiteUrl"
          placeholder="https://ecole.example"
          type="url"
        />
        <label htmlFor={`public-logo-${organizationId}`}>
          Adresse HTTPS du logo public
        </label>
        <input
          autoComplete="url"
          defaultValue={logoUrl ?? ""}
          id={`public-logo-${organizationId}`}
          maxLength={2048}
          name="logoUrl"
          placeholder="https://ecole.example/logo.png"
          type="url"
        />
        <label className="organization-public-toggle">
          <input
            defaultChecked={isPublic}
            name="isPublic"
            type="checkbox"
          />
          Publier le nom, le logo et le site dans l’annuaire EDUFLOW
        </label>
        <p className="auth-hint">
          La publication est facultative. N’activez-la qu’avec l’accord de
          l’établissement; aucun prospect n’est publié automatiquement.
        </p>
        <FormMessage state={state} />
        <SubmitButton />
      </form>
    </details>
  );
}
