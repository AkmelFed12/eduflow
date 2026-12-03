"use client";

import { useActionState } from "react";
import { useFormStatus } from "react-dom";
import {
  cancelMemberInvitation,
  inviteMember,
  type AuthFormState,
} from "@/app/auth-actions";

export type PendingInvitation = {
  id: string;
  email: string;
  display_name: string;
  role:
    | "secretary"
    | "academic_coordinator"
    | "teacher"
    | "accountant"
    | "parent"
    | "student";
  expires_at: string;
};

const roleLabels = {
  secretary: "Secrétariat",
  academic_coordinator: "Responsable pédagogique",
  teacher: "Enseignant",
  accountant: "Comptable",
  parent: "Parent",
  student: "Élève",
} as const;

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

function InviteSubmitButton({ disabled }: { disabled: boolean }) {
  const { pending } = useFormStatus();

  return (
    <button
      className="auth-submit"
      disabled={disabled || pending}
      type="submit"
    >
      {pending ? "Envoi…" : "Envoyer l’invitation"}
    </button>
  );
}

function CancelSubmitButton({ email }: { email: string }) {
  const { pending } = useFormStatus();

  return (
    <button
      aria-label={`Annuler l’invitation pour ${email}`}
      className="invitation-cancel"
      disabled={pending}
      type="submit"
    >
      {pending ? "Annulation…" : "Annuler"}
    </button>
  );
}

function CancelInvitationForm({ invitation }: { invitation: PendingInvitation }) {
  const [state, formAction] = useActionState(cancelMemberInvitation, {});

  return (
    <form action={formAction} className="invitation-cancel-form">
      <input name="invitationId" type="hidden" value={invitation.id} />
      <CancelSubmitButton email={invitation.email} />
      <FormMessage state={state} />
    </form>
  );
}

export function MemberInvitations({
  organizationId,
  invitations,
  serviceConfigured,
}: {
  organizationId: string;
  invitations: PendingInvitation[];
  serviceConfigured: boolean;
}) {
  const [state, formAction] = useActionState(inviteMember, {});

  return (
    <section aria-label="Invitations de membres" className="member-invitations">
      <h4>Inviter un membre</h4>
      <form action={formAction} className="invitation-form">
        <input
          name="organizationId"
          type="hidden"
          value={organizationId}
        />
        <label htmlFor={`invite-name-${organizationId}`}>Nom complet</label>
        <input
          autoComplete="name"
          disabled={!serviceConfigured}
          id={`invite-name-${organizationId}`}
          maxLength={160}
          name="displayName"
          required
        />
        <label htmlFor={`invite-email-${organizationId}`}>Adresse e-mail</label>
        <input
          autoComplete="email"
          disabled={!serviceConfigured}
          id={`invite-email-${organizationId}`}
          maxLength={254}
          name="email"
          required
          type="email"
        />
        <label htmlFor={`invite-role-${organizationId}`}>Rôle</label>
        <select
          defaultValue="teacher"
          disabled={!serviceConfigured}
          id={`invite-role-${organizationId}`}
          name="role"
        >
          <option value="secretary">Secrétariat</option>
          <option value="academic_coordinator">Responsable pédagogique</option>
          <option value="teacher">Enseignant</option>
          <option value="accountant">Comptable</option>
          <option value="parent">Parent</option>
          <option value="student">Élève</option>
        </select>
        <FormMessage state={state} />
        {!serviceConfigured && (
          <p className="form-message form-message-error" role="status">
            Configurez la clé administrative Supabase côté serveur pour envoyer
            des invitations.
          </p>
        )}
        <InviteSubmitButton disabled={!serviceConfigured} />
      </form>

      <div className="pending-invitations">
        <h4>Invitations en attente</h4>
        {invitations.length === 0 ? (
          <p className="auth-hint">Aucune invitation en attente.</p>
        ) : (
          <ul>
            {invitations.map((invitation) => (
              <li className="pending-invitation" key={invitation.id}>
                <div>
                  <strong>{invitation.display_name}</strong>
                  <span>{invitation.email}</span>
                  <span>
                    {roleLabels[invitation.role]} · expire le{" "}
                    {new Intl.DateTimeFormat("fr-FR", {
                      dateStyle: "medium",
                      timeZone: "Africa/Abidjan",
                    }).format(new Date(invitation.expires_at))}
                  </span>
                </div>
                <CancelInvitationForm invitation={invitation} />
              </li>
            ))}
          </ul>
        )}
      </div>
    </section>
  );
}
