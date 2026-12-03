"use client";

import Image from "next/image";
import Link from "next/link";
import { useActionState } from "react";
import { useFormStatus } from "react-dom";
import {
  cancelPlatformDirectorInvitation,
  createPlatformOrganization,
  grantPlatformAdmin,
  removePlatformAdmin,
  resendPlatformDirectorInvitation,
  setPlatformOrganizationStatus,
  type AuthFormState,
} from "@/app/auth-actions";

type PlatformOrganization = {
  organization_id: string;
  organization_name: string;
  organization_slug: string;
  organization_status: "active" | "suspended" | "archived";
  created_at: string;
};

type PlatformAdminAccount = {
  user_id: string;
  email: string | null;
  display_name: string | null;
  created_at: string;
};

type PlatformDirectorInvitation = {
  invitation_id: string;
  organization_name: string;
  email: string;
  display_name: string;
  expires_at: string;
};

type PlatformStaffMember = {
  membership_id: string;
  organization_name: string;
  display_name: string;
  email: string | null;
  member_role:
    | "director"
    | "secretary"
    | "academic_coordinator"
    | "teacher"
    | "accountant";
  membership_status: "invited" | "active" | "suspended";
  organization_status: "active" | "suspended" | "archived";
};

type SchoolProspect = {
  slug: string;
  name: string;
  school_type: string;
  levels: string;
  location: string;
  phone_numbers: string[];
  contact_email: string | null;
  website_url: string | null;
  logo_url: string | null;
  research_summary: string;
  source_urls: string[];
  verification_note: string;
};

const staffRoleLabels: Record<PlatformStaffMember["member_role"], string> = {
  director: "Direction",
  secretary: "Secrétariat",
  academic_coordinator: "Responsable pédagogique",
  teacher: "Enseignement",
  accountant: "Comptabilité",
};

const membershipStatusLabels: Record<
  PlatformStaffMember["membership_status"],
  string
> = {
  invited: "Invitation en attente",
  active: "Actif",
  suspended: "Accès suspendu",
};

const roleResponsibilities = [
  {
    role: "Direction",
    description:
      "Supervise l’établissement, invite ses membres et consulte les suivis scolaires.",
  },
  {
    role: "Responsable pédagogique",
    description:
      "Gère les années, classes, périodes, matières, coefficients, affectations et évaluations.",
  },
  {
    role: "Secrétariat",
    description:
      "Gère l’annuaire et les inscriptions des élèves ainsi que l’appel; n’accède pas aux notes.",
  },
  {
    role: "Enseignement",
    description:
      "Fait l’appel de ses classes affectées et saisit les notes uniquement dans ses matières affectées.",
  },
  {
    role: "Comptabilité",
    description:
      "Rôle prévu pour le suivi financier; les fonctions comptables ne sont pas encore disponibles.",
  },
  {
    role: "Parent",
    description:
      "Consulte en lecture seule les inscriptions, présences et notes des enfants explicitement reliés à son compte.",
  },
  {
    role: "Élève",
    description:
      "Consulte en lecture seule les notes brutes et présences de sa fiche reliée; aucune moyenne ni aucun bulletin n’est calculé.",
  },
  {
    role: "Administration plateforme",
    description:
      "Crée ou suspend les établissements et gère les comptes plateforme; ne consulte pas les dossiers, notes ou présences des élèves.",
  },
];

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

function SubmitButton({
  pendingLabel,
  children,
  disabled = false,
}: {
  pendingLabel: string;
  children: string;
  disabled?: boolean;
}) {
  const { pending } = useFormStatus();

  return (
    <button
      className="auth-submit"
      disabled={disabled || pending}
      type="submit"
    >
      {pending ? pendingLabel : children}
    </button>
  );
}

function CreateOrganizationForm({ serviceConfigured }: { serviceConfigured: boolean }) {
  const [state, formAction] = useActionState(createPlatformOrganization, {});

  return (
    <form action={formAction} className="platform-admin-form">
      <h3>Créer un établissement</h3>
      <label htmlFor="platform-organization-name">Nom de l’établissement</label>
      <input
        autoComplete="organization"
        id="platform-organization-name"
        maxLength={160}
        name="name"
        required
      />
      <label htmlFor="platform-organization-slug">Identifiant d’URL</label>
      <input
        autoCapitalize="none"
        id="platform-organization-slug"
        maxLength={160}
        name="slug"
        pattern="[a-z0-9]+(-[a-z0-9]+)*"
        placeholder="ecole-exemple"
        required
      />
      <label htmlFor="platform-director-name">Nom de la direction</label>
      <input
        autoComplete="name"
        id="platform-director-name"
        maxLength={160}
        name="directorName"
        required
      />
      <label htmlFor="platform-director-email">Adresse e-mail de la direction</label>
      <input
        autoComplete="email"
        id="platform-director-email"
        maxLength={254}
        name="directorEmail"
        required
        type="email"
      />
      <p className="auth-hint">
        Un compte existant doit avoir confirmé cette adresse. Sinon, un lien
        d’invitation sécurisé sera envoyé.
      </p>
      {!serviceConfigured && (
        <p className="auth-hint" role="status">
          Une adresse déjà confirmée peut être rattachée. Le service d’invitation
          côté serveur est requis pour envoyer un lien à un nouveau compte.
        </p>
      )}
      <FormMessage state={state} />
      <SubmitButton
        pendingLabel="Création…"
      >
        Créer et inviter
      </SubmitButton>
    </form>
  );
}

function OrganizationStatusForm({
  organization,
}: {
  organization: PlatformOrganization;
}) {
  const [state, formAction] = useActionState(setPlatformOrganizationStatus, {});

  if (organization.organization_status === "archived") {
    return <span className="platform-status">Archivé</span>;
  }

  return (
    <form action={formAction} className="platform-status-form">
      <input
        name="organizationId"
        type="hidden"
        value={organization.organization_id}
      />
      <label className="visually-hidden" htmlFor={`organization-status-${organization.organization_id}`}>
        Statut de {organization.organization_name}
      </label>
      <select
        defaultValue={organization.organization_status}
        id={`organization-status-${organization.organization_id}`}
        name="status"
      >
        <option value="active">Actif</option>
        <option value="suspended">Suspendu</option>
      </select>
      <SubmitButton pendingLabel="Mise à jour…">Appliquer</SubmitButton>
      <FormMessage state={state} />
    </form>
  );
}

function PlatformAdminGrantForm() {
  const [state, formAction] = useActionState(grantPlatformAdmin, {});

  return (
    <form action={formAction} className="platform-admin-form">
      <h3>Ajouter un administrateur plateforme</h3>
      <label htmlFor="platform-admin-email">
        Adresse d’un compte Supabase Auth confirmé
      </label>
      <input
        autoComplete="email"
        id="platform-admin-email"
        maxLength={254}
        name="email"
        required
        type="email"
      />
      <p className="auth-hint">
        Cette action accorde un accès privilégié à la gestion des établissements.
      </p>
      <FormMessage state={state} />
      <SubmitButton pendingLabel="Ajout…">Ajouter l’administrateur</SubmitButton>
    </form>
  );
}

function RemovePlatformAdminForm({
  userId,
}: {
  userId: string;
}) {
  const [state, formAction] = useActionState(removePlatformAdmin, {});

  return (
    <form action={formAction} className="platform-admin-inline-form">
      <input name="userId" type="hidden" value={userId} />
      <SubmitButton pendingLabel="Retrait…">Retirer l’accès</SubmitButton>
      <FormMessage state={state} />
    </form>
  );
}

function DirectorInvitationActions({
  invitationId,
  serviceConfigured,
}: {
  invitationId: string;
  serviceConfigured: boolean;
}) {
  const [resendState, resendAction] = useActionState(
    resendPlatformDirectorInvitation,
    {},
  );
  const [cancelState, cancelAction] = useActionState(
    cancelPlatformDirectorInvitation,
    {},
  );

  return (
    <div className="platform-invitation-actions">
      <form action={resendAction}>
        <input name="invitationId" type="hidden" value={invitationId} />
        <SubmitButton
          disabled={!serviceConfigured}
          pendingLabel="Envoi…"
        >
          Renvoyer le lien
        </SubmitButton>
        <FormMessage state={resendState} />
      </form>
      <form action={cancelAction}>
        <input name="invitationId" type="hidden" value={invitationId} />
        <SubmitButton pendingLabel="Annulation…">Annuler</SubmitButton>
        <FormMessage state={cancelState} />
      </form>
    </div>
  );
}

function formatDate(value: string) {
  return new Intl.DateTimeFormat("fr-FR", {
    dateStyle: "medium",
    timeZone: "Africa/Abidjan",
  }).format(new Date(value));
}

function PlatformStaffSection({
  staff,
  page,
  pageSize,
  total,
}: {
  staff: PlatformStaffMember[];
  page: number;
  pageSize: number;
  total: number;
}) {
  const pageCount = Math.max(1, Math.ceil(total / pageSize));

  return (
    <section
      aria-labelledby="platform-staff-title"
      className="platform-admin-section"
    >
      <h2 id="platform-staff-title">Rôles et personnel</h2>
      <div>
        <h3 className="platform-admin-subtitle">Responsabilités des rôles</h3>
        <ul className="platform-role-list">
          {roleResponsibilities.map(({ role, description }) => (
            <li key={role}>
              <h4>{role}</h4>
              <p>{description}</p>
            </li>
          ))}
        </ul>
      </div>

      <div>
        <h3 className="platform-admin-subtitle">Personnel des établissements</h3>
        <p className="auth-hint">
          {total} membre{total === 1 ? "" : "s"} du personnel, tous établissements
          confondus. Les parents et les élèves ne figurent pas dans cette liste.
        </p>
        {staff.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucun membre du personnel n’est encore rattaché à un établissement.
          </p>
        ) : (
          <ul className="platform-organization-list">
            {staff.map((member) => (
              <li key={member.membership_id}>
                <div>
                  <strong>{member.display_name}</strong>
                  {member.email && <span>{member.email}</span>}
                  <span>{member.organization_name}</span>
                  {member.organization_status !== "active" && (
                    <span>
                      Établissement{" "}
                      {member.organization_status === "suspended"
                        ? "suspendu"
                        : "archivé"}
                    </span>
                  )}
                </div>
                <div className="platform-staff-badges">
                  <span>{staffRoleLabels[member.member_role]}</span>
                  <span>{membershipStatusLabels[member.membership_status]}</span>
                </div>
              </li>
            ))}
          </ul>
        )}
        {pageCount > 1 && (
          <nav aria-label="Pagination du personnel" className="platform-staff-pagination">
            {page > 1 ? (
              <Link
                href={`/admin?personnelPage=${page - 1}#platform-staff-title`}
              >
                Page précédente
              </Link>
            ) : (
              <span aria-disabled="true">Page précédente</span>
            )}
            <span aria-live="polite">
              Page {page} sur {pageCount}
            </span>
            {page < pageCount ? (
              <Link
                href={`/admin?personnelPage=${page + 1}#platform-staff-title`}
              >
                Page suivante
              </Link>
            ) : (
              <span aria-disabled="true">Page suivante</span>
            )}
          </nav>
        )}
      </div>
    </section>
  );
}

export function PlatformAdminManager({
  administrators,
  invitations,
  organizations,
  prospects,
  staff,
  staffPage,
  staffPageSize,
  staffTotal,
  serviceConfigured,
  truncated,
}: {
  administrators: PlatformAdminAccount[];
  invitations: PlatformDirectorInvitation[];
  organizations: PlatformOrganization[];
  prospects: SchoolProspect[];
  staff: PlatformStaffMember[];
  staffPage: number;
  staffPageSize: number;
  staffTotal: number;
  serviceConfigured: boolean;
  truncated: boolean;
}) {
  return (
    <div className="platform-admin-workspace">
      <section
        aria-labelledby="platform-organizations-title"
        className="platform-admin-section"
      >
        <h2 id="platform-organizations-title">Établissements</h2>
        <CreateOrganizationForm serviceConfigured={serviceConfigured} />
        {organizations.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucun établissement n’est encore enregistré.
          </p>
        ) : (
          <ul className="platform-organization-list">
            {organizations.map((organization) => (
              <li key={organization.organization_id}>
                <div>
                  <strong>{organization.organization_name}</strong>
                  <span>{organization.organization_slug}</span>
                  <span>Créé le {formatDate(organization.created_at)}</span>
                </div>
                <OrganizationStatusForm organization={organization} />
              </li>
            ))}
          </ul>
        )}
      </section>

      <section
        aria-labelledby="platform-prospects-title"
        className="platform-admin-section"
      >
        <h2 id="platform-prospects-title">Prospects privés</h2>
        <p className="auth-hint">
          Ces établissements n’ont pas confirmé de partenariat avec EDUFLOW.
          Ces fiches sont réservées à l’administration plateforme; vérifiez
          chaque information avant toute prise de contact ou publication.
        </p>
        {prospects.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucune fiche de prospection n’est enregistrée.
          </p>
        ) : (
          <ul className="platform-organization-list">
            {prospects.map((prospect) => (
              <li key={prospect.slug}>
                <div>
                  <div className="platform-prospect-heading">
                    {prospect.logo_url && (
                      <span
                        aria-hidden="true"
                        className="platform-prospect-logo"
                      >
                        <Image
                          alt=""
                          fill
                          referrerPolicy="no-referrer"
                          sizes="6.5rem"
                          src={prospect.logo_url}
                          unoptimized
                        />
                      </span>
                    )}
                    <strong>{prospect.name}</strong>
                  </div>
                  <span>{prospect.school_type}</span>
                  <span>{prospect.levels}</span>
                  <span>{prospect.location}</span>
                  {prospect.phone_numbers.length > 0 && (
                    <span>Téléphone : {prospect.phone_numbers.join(", ")}</span>
                  )}
                  {prospect.contact_email && (
                    <a href={`mailto:${prospect.contact_email}`}>
                      {prospect.contact_email}
                    </a>
                  )}
                  {prospect.website_url && (
                    <a
                      href={prospect.website_url}
                      rel="noreferrer"
                      target="_blank"
                    >
                      Site indiqué
                    </a>
                  )}
                  <span>{prospect.research_summary}</span>
                  <span>{prospect.verification_note}</span>
                  <div className="platform-prospect-sources">
                    <strong>Sources fournies</strong>
                    {prospect.source_urls.map((source) => (
                      <a
                        href={source}
                        key={source}
                        rel="noreferrer"
                        target="_blank"
                      >
                        {new URL(source).hostname}
                      </a>
                    ))}
                  </div>
                </div>
                <span className="platform-status">Prospect · non confirmé</span>
              </li>
            ))}
          </ul>
        )}
      </section>

      <PlatformStaffSection
        page={staffPage}
        pageSize={staffPageSize}
        staff={staff}
        total={staffTotal}
      />

      <section
        aria-labelledby="platform-invitations-title"
        className="platform-admin-section"
      >
        <h2 id="platform-invitations-title">Invitations de direction</h2>
        {invitations.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucune invitation de direction en attente.
          </p>
        ) : (
          <ul className="platform-organization-list">
            {invitations.map((invitation) => (
              <li key={invitation.invitation_id}>
                <div>
                  <strong>{invitation.organization_name}</strong>
                  <span>{invitation.display_name} · {invitation.email}</span>
                  <span>Expire le {formatDate(invitation.expires_at)}</span>
                </div>
                <DirectorInvitationActions
                  invitationId={invitation.invitation_id}
                  serviceConfigured={serviceConfigured}
                />
              </li>
            ))}
          </ul>
        )}
      </section>

      <section
        aria-labelledby="platform-administrators-title"
        className="platform-admin-section"
      >
        <h2 id="platform-administrators-title">Administrateurs plateforme</h2>
        <PlatformAdminGrantForm />
        <ul className="platform-organization-list">
          {administrators.map((administrator) => (
            <li key={administrator.user_id}>
              <div>
                <strong>
                  {administrator.display_name ??
                    administrator.email ??
                    "Compte administrateur"}
                </strong>
                {administrator.email && <span>{administrator.email}</span>}
                <span>Accès accordé le {formatDate(administrator.created_at)}</span>
              </div>
              <RemovePlatformAdminForm userId={administrator.user_id} />
            </li>
          ))}
        </ul>
      </section>

      {truncated && (
        <p className="auth-hint" role="status">
          Certaines listes sont limitées. Une pagination est nécessaire pour
          les volumes supérieurs.
        </p>
      )}
      <p className="platform-admin-boundary">
        Cet espace ne donne aucun accès aux fiches, inscriptions ou présences
        des élèves. Les actions et les autorisations sont vérifiées côté serveur
        et en base de données.
      </p>
    </div>
  );
}
