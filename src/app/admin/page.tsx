import Link from "next/link";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { z } from "zod";
import { hasSupabaseAdminConfig, hasSupabaseConfig } from "@/lib/supabase/config";
import { isMissingAuthUserError } from "@/lib/supabase/auth-errors";
import { createServerComponentClient } from "@/lib/supabase/server";
import { PlatformAdminManager } from "../platform-admin-manager";
import { SignOutButton } from "../(protected)/sign-out-button";

const platformOrganizationsSchema = z.array(
  z.object({
    organization_id: z.string().uuid(),
    organization_name: z.string(),
    organization_slug: z.string(),
    organization_status: z.enum(["active", "suspended", "archived"]),
    created_at: z.string().datetime({ offset: true }),
  }),
);
const platformAdminsSchema = z.array(
  z.object({
    user_id: z.string().uuid(),
    email: z.string().email().nullable(),
    display_name: z.string().nullable(),
    created_at: z.string().datetime({ offset: true }),
  }),
);
const platformInvitationsSchema = z.array(
  z.object({
    invitation_id: z.string().uuid(),
    organization_name: z.string(),
    email: z.string().email(),
    display_name: z.string(),
    expires_at: z.string().datetime({ offset: true }),
  }),
);
const platformStaffSchema = z.array(
  z.object({
    membership_id: z.string().uuid(),
    organization_name: z.string(),
    display_name: z.string(),
    email: z.string().email().nullable(),
    member_role: z.enum([
      "director",
      "secretary",
      "academic_coordinator",
      "teacher",
      "accountant",
    ]),
    membership_status: z.enum(["invited", "active", "suspended"]),
    organization_status: z.enum(["active", "suspended", "archived"]),
  }),
);
const platformStaffCountSchema = z.number().int().nonnegative();
const platformProspectsSchema = z.array(
  z.object({
    slug: z.string(),
    name: z.string(),
    school_type: z.string(),
    levels: z.string(),
    location: z.string(),
    phone_numbers: z.array(z.string()),
    contact_email: z.string().email().nullable(),
    website_url: z.string().url().nullable(),
    logo_url: z.string().url().nullable(),
    research_summary: z.string(),
    source_urls: z.array(z.string().url()),
    verification_note: z.string(),
  }),
);

type Props = {
  searchParams: Promise<{
    personnelPage?: string | string[];
  }>;
};

async function PlatformAdminContent({ searchParams }: Props) {
  await connection();

  if (!hasSupabaseConfig()) {
    return (
      <main className="dashboard-shell">
        <section className="dashboard-content">
          <p className="eyebrow">Configuration requise</p>
          <h1 className="dashboard-title">Supabase n’est pas configuré</h1>
          <p className="auth-description">
            L’espace plateforme est indisponible tant que l’authentification
            n’est pas configurée.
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

  const { data: isPlatformAdmin, error: authorizationError } =
    await supabase.rpc("is_platform_admin");

  if (authorizationError) {
    throw new Error("Impossible de vérifier l’accès administrateur plateforme.");
  }
  if (!isPlatformAdmin) {
    redirect("/dashboard");
  }

  const resolvedSearchParams = await searchParams;
  const requestedPageParam = Array.isArray(resolvedSearchParams.personnelPage)
    ? resolvedSearchParams.personnelPage[0]
    : resolvedSearchParams.personnelPage;
  const requestedPage =
    requestedPageParam === undefined
      ? 1
      : /^[1-9]\d*$/.test(requestedPageParam)
        ? Number(requestedPageParam)
        : Number.NaN;

  if (!Number.isSafeInteger(requestedPage)) {
    redirect("/admin");
  }

  const [
    organizationsResult,
    adminsResult,
    invitationsResult,
    staffCountResult,
    prospectsResult,
  ] =
    await Promise.all([
      supabase.rpc("list_platform_admin_organizations"),
      supabase.rpc("list_platform_admin_accounts"),
      supabase.rpc("list_platform_director_invitations"),
      supabase.rpc("count_platform_staff_members"),
      supabase.rpc("list_platform_school_prospects_with_logos"),
    ]);

  if (
    organizationsResult.error ||
    adminsResult.error ||
    invitationsResult.error ||
    staffCountResult.error ||
    prospectsResult.error
  ) {
    throw new Error("Impossible de charger les données administratives.");
  }

  const organizations = platformOrganizationsSchema.safeParse(
    organizationsResult.data,
  );
  const administrators = platformAdminsSchema.safeParse(adminsResult.data);
  const invitations = platformInvitationsSchema.safeParse(
    invitationsResult.data,
  );
  const staffCount = platformStaffCountSchema.safeParse(staffCountResult.data);
  const prospects = platformProspectsSchema.safeParse(prospectsResult.data);

  if (
    !organizations.success ||
    !administrators.success ||
    !invitations.success ||
    !staffCount.success ||
    !prospects.success
  ) {
    throw new Error("Les données administratives ont un format inattendu.");
  }

  const staffPageSize = 50;
  const totalStaffPages = Math.max(
    1,
    Math.ceil(staffCount.data / staffPageSize),
  );
  if (requestedPage > totalStaffPages) {
    redirect(`/admin?personnelPage=${totalStaffPages}#platform-staff-title`);
  }

  const { data: staffRows, error: staffError } = await supabase.rpc(
    "list_platform_staff_members",
    {
      target_offset: (requestedPage - 1) * staffPageSize,
      target_limit: staffPageSize,
    },
  );

  if (staffError) {
    throw new Error("Impossible de charger le personnel des établissements.");
  }

  const staff = platformStaffSchema.safeParse(staffRows);
  if (!staff.success) {
    throw new Error("La liste du personnel a un format inattendu.");
  }

  return (
    <main className="dashboard-shell">
      <header className="dashboard-header">
        <Link aria-label="EDUFLOW, accueil" className="brand" href="/">
          <span>EDUFLOW</span>
        </Link>
        <div className="dashboard-header-actions">
          <Link className="platform-admin-link" href="/dashboard">
            Retour au tableau
          </Link>
          <SignOutButton />
        </div>
      </header>

      <section
        aria-labelledby="platform-admin-title"
        className="dashboard-content platform-admin-content"
      >
        <p className="eyebrow">Accès plateforme restreint</p>
        <h1 className="dashboard-title" id="platform-admin-title">
          Administration plateforme
        </h1>
        <p className="auth-description">
          Gestion des établissements et des comptes plateforme. Connecté avec{" "}
          {user.email ?? "un compte autorisé"}.
        </p>
        <PlatformAdminManager
          administrators={administrators.data}
          invitations={invitations.data}
          organizations={organizations.data}
          prospects={prospects.data}
          staff={staff.data}
          staffPage={requestedPage}
          staffTotal={staffCount.data}
          staffPageSize={staffPageSize}
          serviceConfigured={hasSupabaseAdminConfig()}
          truncated={
            organizations.data.length === 500 ||
            administrators.data.length === 100 ||
            invitations.data.length === 100
          }
        />
      </section>
    </main>
  );
}

export default function PlatformAdminPage({ searchParams }: Props) {
  return (
    <Suspense
      fallback={
        <main className="dashboard-shell">
          <section aria-busy="true" className="dashboard-content" role="status">
            Chargement de l’espace plateforme…
          </section>
        </main>
      }
    >
      <PlatformAdminContent searchParams={searchParams} />
    </Suspense>
  );
}
