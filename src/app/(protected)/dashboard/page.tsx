import { redirect } from "next/navigation";
import { connection } from "next/server";
import Link from "next/link";
import { Suspense } from "react";
import { z } from "zod";
import {
  hasSupabaseAdminConfig,
  hasSupabaseConfig,
} from "@/lib/supabase/config";
import { isMissingAuthUserError } from "@/lib/supabase/auth-errors";
import { createServerComponentClient } from "@/lib/supabase/server";
import {
  MemberInvitations,
  type PendingInvitation,
} from "../member-invitations";
import { SchoolDirectory } from "../school-directory";
import { SchoolAttendance } from "../school-attendance";
import { SchoolGradebook } from "../school-gradebook";
import {
  SchoolParentPortal,
  SchoolStudentPortal,
} from "../school-student-portal";
import { OrganizationPublicProfileForm } from "../organization-public-profile-form";
import { SignOutButton } from "../sign-out-button";

const membershipsSchema = z.array(
  z.object({
    organization_id: z.string().uuid(),
    role: z.enum([
      "director",
      "secretary",
      "academic_coordinator",
      "teacher",
      "accountant",
      "parent",
      "student",
    ]),
  }),
);
const organizationsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
  }),
);
const publicProfilesSchema = z.array(
  z.object({
    organization_id: z.string().uuid(),
    website_url: z.string().url().nullable(),
    logo_url: z.string().url().nullable(),
    is_public: z.boolean(),
  }),
);
const invitationsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    email: z.string().email(),
    display_name: z.string(),
    role: z.enum([
      "secretary",
      "academic_coordinator",
      "teacher",
      "accountant",
      "parent",
      "student",
    ]),
    expires_at: z.string().datetime({ offset: true }),
  }),
);

const roleLabels = {
  director: "Direction",
  secretary: "Secrétariat",
  academic_coordinator: "Responsable pédagogique",
  teacher: "Enseignement",
  accountant: "Comptabilité",
  parent: "Parent",
  student: "Élève",
} as const;

type Props = {
  searchParams: Promise<{
    etat?: string | string[];
    attendanceOrganizationId?: string | string[];
    attendanceClassId?: string | string[];
    attendanceDate?: string | string[];
    gradebookAssessmentId?: string | string[];
  }>;
};

function firstSearchParam(value?: string | string[]) {
  return Array.isArray(value) ? value[0] : value;
}

async function DashboardContent({ searchParams }: Props) {
  await connection();
  const resolvedSearchParams = await searchParams;
  const etat = firstSearchParam(resolvedSearchParams.etat);
  const attendanceOrganizationId = firstSearchParam(
    resolvedSearchParams.attendanceOrganizationId,
  );
  const attendanceClassId = firstSearchParam(
    resolvedSearchParams.attendanceClassId,
  );
  const attendanceDate = firstSearchParam(resolvedSearchParams.attendanceDate);
  const gradebookAssessmentId = firstSearchParam(
    resolvedSearchParams.gradebookAssessmentId,
  );

  if (!hasSupabaseConfig()) {
    return (
      <main className="dashboard-shell">
        <section className="dashboard-content">
          <p className="eyebrow">Configuration requise</p>
          <h1 className="dashboard-title">Supabase n’est pas configuré</h1>
          <p className="auth-description">
            Renseignez les variables d’environnement pour activer les accès
            sécurisés.
          </p>
        </section>
      </main>
    );
  }

  const supabase = await createServerComponentClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (isMissingAuthUserError(userError)) {
    redirect("/connexion?etat=session-expiree");
  }
  if (userError && userError.name !== "AuthSessionMissingError") {
    throw userError;
  }

  if (!user) {
    redirect("/connexion");
  }

  const { data: isPlatformAdmin, error: platformAdminError } =
    await supabase.rpc("is_platform_admin");

  if (platformAdminError) {
    throw new Error("Impossible de vérifier les autorisations plateforme.");
  }

  const { data: membershipRows, error: membershipsError } = await supabase
    .from("memberships")
    .select("organization_id, role")
    .eq("user_id", user.id)
    .eq("status", "active");

  if (membershipsError) {
    throw new Error("Impossible de charger les accès de l’utilisateur.");
  }

  const parsedMemberships = membershipsSchema.safeParse(membershipRows);
  if (!parsedMemberships.success) {
    throw new Error("Les accès de l’utilisateur ont un format inattendu.");
  }

  const organizationIds = [
    ...new Set(parsedMemberships.data.map(({ organization_id }) => organization_id)),
  ];

  let organizations: z.infer<typeof organizationsSchema> = [];
  if (organizationIds.length > 0) {
    const { data, error } = await supabase
      .from("organizations")
      .select("id, name")
      .in("id", organizationIds);

    if (error) {
      throw new Error("Impossible de charger les établissements autorisés.");
    }

    const parsedOrganizations = organizationsSchema.safeParse(data);
    if (!parsedOrganizations.success) {
      throw new Error("Les établissements ont un format inattendu.");
    }

    organizations = parsedOrganizations.data;
  }

  const activeMemberships = parsedMemberships.data.flatMap((membership) => {
    const organization = organizations.find(
      ({ id }) => id === membership.organization_id,
    );

    return organization ? [{ ...membership, organization }] : [];
  });

  const directorOrganizationIds = activeMemberships
    .filter(({ role }) => role === "director")
    .map(({ organization }) => organization.id);
  let publicProfiles: z.infer<typeof publicProfilesSchema> = [];

  if (directorOrganizationIds.length > 0) {
    const { data, error } = await supabase
      .from("organization_public_profiles")
      .select("organization_id, website_url, logo_url, is_public")
      .in("organization_id", directorOrganizationIds);

    if (error) {
      throw new Error("Impossible de charger les profils publics des établissements.");
    }

    const parsedProfiles = publicProfilesSchema.safeParse(data);
    if (!parsedProfiles.success) {
      throw new Error("Les profils publics ont un format inattendu.");
    }
    publicProfiles = parsedProfiles.data;
  }

  const publicProfilesByOrganization = new Map(
    publicProfiles.map((profile) => [profile.organization_id, profile]),
  );

  const invitationsByOrganization = new Map<string, PendingInvitation[]>();
  for (const membership of activeMemberships.filter(
    ({ role }) => role === "director",
  )) {
    const { data, error } = await supabase.rpc(
      "list_organization_invitations",
      { target_organization_id: membership.organization.id },
    );

    if (error) {
      throw new Error("Impossible de charger les invitations de l’établissement.");
    }

    const parsedInvitations = invitationsSchema.safeParse(data);
    if (!parsedInvitations.success) {
      throw new Error("Les invitations ont un format inattendu.");
    }

    invitationsByOrganization.set(
      membership.organization.id,
      parsedInvitations.data,
    );
  }

  return (
    <main className="dashboard-shell">
      <header className="dashboard-header">
        <Link aria-label="EDUFLOW, accueil" className="brand" href="/">
          <span>EDUFLOW</span>
        </Link>
        <div className="dashboard-header-actions">
          {isPlatformAdmin && (
            <Link className="platform-admin-link" href="/admin">
              Administration plateforme
            </Link>
          )}
        <SignOutButton />
        </div>
      </header>

      <section aria-labelledby="dashboard-title" className="dashboard-content">
        <p className="eyebrow">Espace sécurisé</p>
        <h1 className="dashboard-title" id="dashboard-title">
          Bonjour
        </h1>
        {etat === "invitation-invalide" && (
          <p className="form-message form-message-error" role="alert">
            Cette invitation a expiré ou n’est plus valide. Contactez
            l’administrateur de votre établissement.
          </p>
        )}
        <p className="auth-description">
          {user.email ? `Connecté avec ${user.email}` : "Votre session est active."}
        </p>

        {activeMemberships.length > 0 ? (
          <div className="organization-list">
            <h2>Établissements autorisés</h2>
            {activeMemberships.map(({ organization, role }) => (
              <article className="organization-card" key={organization.id}>
                <h3>{organization.name}</h3>
                <p>{roleLabels[role]}</p>
                {role === "director" && (
                  <>
                    <OrganizationPublicProfileForm
                      isPublic={
                        publicProfilesByOrganization.get(organization.id)
                          ?.is_public ?? false
                      }
                      logoUrl={
                        publicProfilesByOrganization.get(organization.id)
                          ?.logo_url ?? null
                      }
                      organizationId={organization.id}
                      websiteUrl={
                        publicProfilesByOrganization.get(organization.id)
                          ?.website_url ?? null
                      }
                    />
                    <MemberInvitations
                      invitations={
                        invitationsByOrganization.get(organization.id) ?? []
                      }
                      organizationId={organization.id}
                      serviceConfigured={hasSupabaseAdminConfig()}
                    />
                  </>
                )}
                {(role === "director" ||
                  role === "secretary" ||
                  role === "academic_coordinator") && (
                  <SchoolDirectory
                    organizationId={organization.id}
                    role={role}
                  />
                )}
                {(role === "director" ||
                  role === "secretary" ||
                  role === "academic_coordinator" ||
                  role === "teacher") && (
                  <SchoolAttendance
                    organizationId={organization.id}
                    requestedClassId={
                      attendanceOrganizationId === organization.id
                        ? attendanceClassId
                        : undefined
                    }
                    requestedDate={
                      attendanceOrganizationId === organization.id
                        ? attendanceDate
                        : undefined
                    }
                    role={role}
                  />
                )}
                {(role === "director" ||
                  role === "academic_coordinator" ||
                  role === "teacher") && (
                  <SchoolGradebook
                    organizationId={organization.id}
                    requestedAssessmentId={gradebookAssessmentId}
                    role={role}
                  />
                )}
                {role === "student" && (
                  <SchoolStudentPortal organizationId={organization.id} />
                )}
                {role === "parent" && (
                  <SchoolParentPortal organizationId={organization.id} />
                )}
              </article>
            ))}
          </div>
        ) : (
          <p className="access-notice" role="status">
            Aucun accès actif à un établissement n’est associé à ce compte.
            Contactez l’administrateur de votre établissement.
          </p>
        )}
      </section>
    </main>
  );
}

export default function DashboardPage(props: Props) {
  return (
    <Suspense
      fallback={
        <main className="dashboard-shell">
          <section aria-busy="true" className="dashboard-content" role="status">
            Chargement de votre espace…
          </section>
        </main>
      }
    >
      <DashboardContent searchParams={props.searchParams} />
    </Suspense>
  );
}
