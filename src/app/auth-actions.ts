"use server";

import { z } from "zod";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import {
  getAuthCallbackUrl,
  hasSupabaseAdminConfig,
  hasSupabaseConfig,
} from "@/lib/supabase/config";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";
import { createServerActionClient } from "@/lib/supabase/server";

export type AuthFormState = {
  error?: string;
  success?: string;
};

const emailSchema = z
  .string()
  .trim()
  .email()
  .max(254)
  .transform((email) => email.toLowerCase());
const invitationRoleSchema = z.enum([
  "secretary",
  "academic_coordinator",
  "teacher",
  "accountant",
  "parent",
  "student",
]);
const invitationSchema = z.object({
  organizationId: z.string().uuid(),
  email: emailSchema,
  displayName: z.string().trim().min(1).max(160),
  role: invitationRoleSchema,
});
const signInSchema = z.object({
  email: emailSchema,
  password: z.string().min(1).max(256),
  schoolSlug: z
    .union([z.literal(""), z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/)]),
  space: z.union([z.literal(""), z.enum(["administration", "famille"])]),
}).refine(
  ({ schoolSlug, space }) => (schoolSlug === "") === (space === ""),
);
const passwordSchema = z
  .string()
  .min(12)
  .max(256)
  .regex(/[a-z]/)
  .regex(/[A-Z]/)
  .regex(/\d/);
const passwordUpdateSchema = z
  .object({
    password: passwordSchema,
    confirmation: z.string(),
  })
  .refine((value) => value.password === value.confirmation);
const academicYearInputSchema = z
  .object({
    organizationId: z.string().uuid(),
    name: z.string().trim().min(4).max(32),
    startsOn: z.iso.date(),
    endsOn: z.iso.date(),
  })
  .refine((value) => value.startsOn < value.endsOn);
const schoolClassInputSchema = z.object({
  organizationId: z.string().uuid(),
  academicYearId: z.string().uuid(),
  levelCatalogCode: z.string().trim().min(1).max(24),
  section: z
    .string()
    .trim()
    .max(5)
    .regex(/^[a-zA-Z0-9]{0,5}$/)
    .transform((value) => value.toUpperCase() || null),
});
const academicTermInputSchema = z
  .object({
    organizationId: z.string().uuid(),
    academicYearId: z.string().uuid(),
    name: z.string().trim().min(1).max(80),
    startsOn: z.iso.date(),
    endsOn: z.iso.date(),
  })
  .refine((value) => value.startsOn < value.endsOn);
const classSubjectInputSchema = z.object({
  organizationId: z.string().uuid(),
  academicYearId: z.string().uuid(),
  classId: z.string().uuid(),
  subjectCode: z.string().trim().min(1).max(24),
  coefficient: z
    .string()
    .trim()
    .regex(/^\d{1,3}(?:\.\d{1,2})?$/)
    .transform(Number)
    .pipe(z.number().positive().max(100)),
});
const updateClassSubjectCoefficientSchema = z.object({
  organizationId: z.string().uuid(),
  classSubjectId: z.string().uuid(),
  coefficient: z
    .string()
    .trim()
    .regex(/^\d{1,3}(?:\.\d{1,2})?$/)
    .transform(Number)
    .pipe(z.number().positive().max(100)),
});
const studentEnrollmentInputSchema = z.object({
  organizationId: z.string().uuid(),
  academicYearId: z.string().uuid(),
  classId: z.string().uuid(),
  fullName: z.string().trim().min(1).max(160),
  schoolNumber: z
    .string()
    .trim()
    .max(32)
    .transform((value) => value || null),
});
const enrollmentStatusInputSchema = z.object({
  organizationId: z.string().uuid(),
  enrollmentId: z.string().uuid(),
  status: z.enum(["enrolled", "completed", "withdrawn"]),
});
const studentAccountLinkInputSchema = z.object({
  organizationId: z.string().uuid(),
  studentId: z.string().uuid(),
  userId: z.string().uuid(),
});
const parentStudentLinkInputSchema = z.object({
  organizationId: z.string().uuid(),
  studentId: z.string().uuid(),
  parentUserId: z.string().uuid(),
});
const teacherAssignmentInputSchema = z.object({
  organizationId: z.string().uuid(),
  classId: z.string().uuid(),
  teacherUserId: z.string().uuid(),
});
const teacherAssignmentRemovalSchema = z.object({
  organizationId: z.string().uuid(),
  assignmentId: z.string().uuid(),
});
const subjectTeacherAssignmentInputSchema = z.object({
  organizationId: z.string().uuid(),
  classId: z.string().uuid(),
  subjectId: z.string().uuid(),
  teacherUserId: z.string().uuid(),
});
const subjectTeacherAssignmentRemovalSchema = z.object({
  organizationId: z.string().uuid(),
  assignmentId: z.string().uuid(),
});
const attendanceStatusSchema = z.enum([
  "present",
  "absent",
  "late",
  "excused",
]);
const dailyAttendanceInputSchema = z.object({
  organizationId: z.string().uuid(),
  classId: z.string().uuid(),
  schoolDate: z.iso.date(),
  records: z
    .array(
      z.object({
        enrollmentId: z.string().uuid(),
        status: attendanceStatusSchema,
      }),
    )
    .min(1)
    .max(1000)
    .refine(
      (records) =>
        new Set(records.map((record) => record.enrollmentId)).size ===
        records.length,
    ),
});
const schoolAssessmentInputSchema = z
  .object({
    organizationId: z.string().uuid(),
    academicTermId: z.string().uuid(),
    classId: z.string().uuid(),
    subjectId: z.string().uuid(),
    title: z.string().trim().min(1).max(120),
    assessmentDate: z.iso.date(),
    maxScore: z
        .string()
        .trim()
        .regex(/^\d{1,4}(?:\.\d{1,2})?$/)
        .transform(Number)
        .pipe(z.number().positive().max(1000)),
  });
const assessmentScoreValueSchema = z
  .string()
  .trim()
  .regex(/^\d{1,4}(?:\.\d{1,2})?$/)
  .transform(Number)
  .pipe(z.number().min(0).max(1000))
  .nullable();
const schoolAssessmentScoresInputSchema = z
  .object({
    organizationId: z.string().uuid(),
    assessmentId: z.string().uuid(),
    records: z
        .array(
          z.object({
            enrollmentId: z.string().uuid(),
            score: assessmentScoreValueSchema,
          }),
        )
        .min(1)
        .max(1000)
        .refine(
          (records) =>
            new Set(records.map((record) => record.enrollmentId)).size ===
            records.length,
        ),
  });
const platformOrganizationInputSchema = z.object({
  name: z.string().trim().min(2).max(160),
  slug: z
    .string()
    .trim()
    .min(1)
    .max(160)
    .regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/),
  directorEmail: emailSchema,
  directorName: z.string().trim().min(1).max(160),
});
const platformOrganizationStatusSchema = z.object({
  organizationId: z.string().uuid(),
  status: z.enum(["active", "suspended"]),
});
const platformAdminEmailSchema = z.object({ email: emailSchema });
const platformAdminRemovalSchema = z.object({
  userId: z.string().uuid(),
});
const optionalHttpsUrlSchema = z
  .union([
    z.literal(""),
    z
      .string()
      .trim()
      .max(2048)
      .url()
      .refine((value) => value.startsWith("https://")),
  ])
  .transform((value) => value || null);
const organizationPublicProfileInputSchema = z.object({
  organizationId: z.string().uuid(),
  websiteUrl: optionalHttpsUrlSchema,
  logoUrl: optionalHttpsUrlSchema,
  isPublic: z.boolean(),
});
const platformDirectorInvitationSchema = z.object({
  invitationId: z.string().uuid(),
});

type AttendanceAccess =
  | {
      supabase: Awaited<ReturnType<typeof createServerActionClient>>;
      role:
        | "director"
        | "secretary"
        | "academic_coordinator"
        | "teacher";
    }
  | {
      error: string;
    };

async function getAttendanceAccess(
  organizationId: string,
): Promise<AttendanceAccess> {
  if (!hasSupabaseConfig()) {
    return { error: "Le service de présences n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError || !user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("role")
    .eq("organization_id", organizationId)
    .eq("user_id", user.id)
    .eq("status", "active")
    .maybeSingle();

  if (membershipError) {
    return { error: "Impossible de vérifier vos autorisations. Réessayez." };
  }

  if (
    !membership ||
    (membership.role !== "director" &&
      membership.role !== "secretary" &&
      membership.role !== "academic_coordinator" &&
      membership.role !== "teacher")
  ) {
    return { error: "Vous n’êtes pas autorisé à gérer les présences." };
  }

  return { supabase, role: membership.role };
}

type GradebookAccess =
  | {
      supabase: Awaited<ReturnType<typeof createServerActionClient>>;
      role: "director" | "academic_coordinator" | "teacher";
    }
  | {
      error: string;
    };

async function getGradebookAccess(
  organizationId: string,
): Promise<GradebookAccess> {
  if (!hasSupabaseConfig()) {
    return { error: "Le service des évaluations n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError || !user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("role")
    .eq("organization_id", organizationId)
    .eq("user_id", user.id)
    .eq("status", "active")
    .maybeSingle();

  if (membershipError) {
    return { error: "Impossible de vérifier vos autorisations. Réessayez." };
  }

  if (
    !membership ||
    (membership.role !== "director" &&
      membership.role !== "academic_coordinator" &&
      membership.role !== "teacher")
  ) {
    return { error: "Vous n’êtes pas autorisé à accéder aux évaluations." };
  }

  return { supabase, role: membership.role };
}

export async function signIn(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = signInSchema.safeParse({
    email: formData.get("email"),
    password: formData.get("password"),
    schoolSlug: formData.get("schoolSlug") ?? "",
    space: formData.get("space") ?? "",
  });

  if (!input.success) {
    return { error: "Saisissez une adresse e-mail et un mot de passe valides." };
  }

  const supabase = await createServerActionClient();
  const { data: signedIn, error } = await supabase.auth.signInWithPassword({
    email: input.data.email,
    password: input.data.password,
  });

  if (error) {
    return {
      error:
        error.status === 400
          ? "Adresse e-mail ou mot de passe incorrect."
          : "La connexion est momentanément indisponible. Réessayez plus tard.",
    };
  }

  if (input.data.schoolSlug && input.data.space) {
    const { data: organization, error: organizationError } = await supabase
      .from("organizations")
      .select("id")
      .eq("slug", input.data.schoolSlug)
      .eq("status", "active")
      .maybeSingle();

    const { data: membership, error: membershipError } = organization
      ? await supabase
          .from("memberships")
          .select("role")
          .eq("organization_id", organization.id)
          .eq("user_id", signedIn.user.id)
          .eq("status", "active")
          .maybeSingle()
      : { data: null, error: null };

    if (organizationError || membershipError) {
      const { error: signOutError } = await supabase.auth.signOut();
      if (signOutError) {
        throw new Error("Impossible de fermer la session après l’échec du contrôle d’accès.");
      }
      return {
        error: "Impossible de vérifier l’accès à cet établissement. Réessayez.",
      };
    }

    const isAllowedSpace =
      membership &&
      (input.data.space === "administration"
        ? [
            "director",
            "secretary",
            "academic_coordinator",
            "teacher",
            "accountant",
          ].includes(membership.role)
        : membership.role === "student" || membership.role === "parent");

    if (!organization || !isAllowedSpace) {
      const { error: signOutError } = await supabase.auth.signOut();
      if (signOutError) {
        throw new Error("Impossible de fermer la session après le refus d’accès.");
      }
      return {
        error: "Ce compte ne possède pas d’accès actif à l’espace sélectionné.",
      };
    }
  }

  redirect("/dashboard");
}

export async function requestPasswordReset(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = emailSchema.safeParse(formData.get("email"));

  if (!input.success) {
    return { error: "Saisissez une adresse e-mail valide." };
  }

  const supabase = await createServerActionClient();
  const { error } = await supabase.auth.resetPasswordForEmail(input.data, {
    redirectTo: getAuthCallbackUrl("/nouveau-mot-de-passe"),
  });

  if (error) {
    return {
      error:
        error.status === 429
          ? "Trop de demandes. Réessayez plus tard."
          : "Impossible d’envoyer le lien pour le moment. Réessayez plus tard.",
    };
  }

  return {
    success:
      "Si un compte correspond à cette adresse, un lien de réinitialisation sera envoyé.",
  };
}

export async function updatePassword(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = passwordUpdateSchema.safeParse({
    password: formData.get("password"),
    confirmation: formData.get("confirmation"),
  });

  if (!input.success) {
    return {
      error:
        "Utilisez au moins 12 caractères avec une minuscule, une majuscule et un chiffre, puis confirmez le mot de passe.",
    };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError && userError.name !== "AuthSessionMissingError") {
    return { error: "Impossible de vérifier votre session. Réessayez." };
  }

  if (!user) {
    redirect("/connexion?etat=lien-expire");
  }

  const { error } = await supabase.auth.updateUser({
    password: input.data.password,
  });

  if (error) {
    return {
      error: "Impossible de modifier le mot de passe. Réessayez plus tard.",
    };
  }

  redirect("/dashboard");
}

export async function signOut(formData: FormData): Promise<void> {
  if (formData.get("intent") !== "sign-out") {
    throw new Error("Action de déconnexion invalide.");
  }

  const supabase = await createServerActionClient();
  const { error } = await supabase.auth.signOut();

  if (error) {
    throw new Error("La déconnexion a échoué. Réessayez.");
  }

  redirect("/connexion");
}

type SchoolManagerAccess =
  | {
      supabase: Awaited<ReturnType<typeof createServerActionClient>>;
    }
  | {
      error: string;
    };

async function getSchoolManagerAccess(
  organizationId: string,
): Promise<SchoolManagerAccess> {
  if (!hasSupabaseConfig()) {
    return { error: "Le service scolaire n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError) {
    return { error: "Impossible de vérifier votre session. Réessayez." };
  }
  if (!user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("id")
    .eq("organization_id", organizationId)
    .eq("user_id", user.id)
    .eq("status", "active")
    .in("role", ["director", "secretary"])
    .maybeSingle();

  if (membershipError) {
    return { error: "Impossible de vérifier vos autorisations. Réessayez." };
  }
  if (!membership) {
    return { error: "Vous n’êtes pas autorisé à gérer cet établissement." };
  }

  return { supabase };
}

async function getAcademicStructureAccess(
  organizationId: string,
): Promise<SchoolManagerAccess> {
  if (!hasSupabaseConfig()) {
    return { error: "Le service scolaire n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError) {
    return { error: "Impossible de vérifier votre session. Réessayez." };
  }
  if (!user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("id")
    .eq("organization_id", organizationId)
    .eq("user_id", user.id)
    .eq("status", "active")
    .in("role", ["director", "academic_coordinator"])
    .maybeSingle();

  if (membershipError) {
    return { error: "Impossible de vérifier vos autorisations. Réessayez." };
  }
  if (!membership) {
    return {
      error: "La gestion pédagogique est réservée à la direction et au responsable pédagogique.",
    };
  }

  return { supabase };
}

type PlatformAdminAccess =
  | {
      supabase: Awaited<ReturnType<typeof createServerActionClient>>;
    }
  | {
      error: string;
    };

async function getPlatformAdminAccess(): Promise<PlatformAdminAccess> {
  if (!hasSupabaseConfig()) {
    return { error: "Le service d’administration plateforme n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError) {
    return { error: "Impossible de vérifier votre session. Réessayez." };
  }
  if (!user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: isPlatformAdmin, error: authorizationError } =
    await supabase.rpc("is_platform_admin");

  if (authorizationError) {
    return { error: "Impossible de vérifier vos autorisations. Réessayez." };
  }
  if (!isPlatformAdmin) {
    return { error: "Vous n’êtes pas autorisé à administrer la plateforme." };
  }

  return { supabase };
}

export async function createAcademicYear(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = academicYearInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    name: formData.get("name"),
    startsOn: formData.get("startsOn"),
    endsOn: formData.get("endsOn"),
  });

  if (!input.success) {
    return { error: "Vérifiez le nom et les dates de l’année scolaire." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { error } = await access.supabase.from("academic_years").insert({
    organization_id: input.data.organizationId,
    name: input.data.name,
    starts_on: input.data.startsOn,
    ends_on: input.data.endsOn,
  });

  if (error) {
    if (error?.code === "23505") {
      return { error: "Cette année scolaire existe déjà pour cet établissement." };
    }
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer cet établissement." };
    }
    return { error: "Impossible de créer l’année scolaire. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Année scolaire créée." };
}

export async function createSchoolClass(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = schoolClassInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    academicYearId: formData.get("academicYearId"),
    levelCatalogCode: formData.get("levelCatalogCode"),
    section: formData.get("section") ?? "",
  });

  if (!input.success) {
    return { error: "Vérifiez l’année scolaire, le niveau et la section." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: classId, error } = await access.supabase.rpc(
    "create_school_class_from_catalog",
    {
      target_organization_id: input.data.organizationId,
      target_academic_year_id: input.data.academicYearId,
      target_level_code: input.data.levelCatalogCode,
      target_section: input.data.section,
    },
  );

  if (error || !classId) {
    if (error?.code === "23505") {
      return { error: "Cette classe existe déjà pour l’année scolaire choisie." };
    }
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer cet établissement." };
    }
    if (error?.code === "22023" || error?.code === "23503") {
      return { error: "L’année ou le niveau choisi n’est pas disponible." };
    }
    return { error: "Impossible de créer la classe. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Classe créée." };
}

export async function createAcademicTerm(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = academicTermInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    academicYearId: formData.get("academicYearId"),
    name: formData.get("name"),
    startsOn: formData.get("startsOn"),
    endsOn: formData.get("endsOn"),
  });

  if (!input.success) {
    return { error: "Vérifiez les dates et le nom de la période scolaire." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { error } = await access.supabase.from("academic_terms").insert({
    organization_id: input.data.organizationId,
    academic_year_id: input.data.academicYearId,
    name: input.data.name,
    starts_on: input.data.startsOn,
    ends_on: input.data.endsOn,
  });

  if (error) {
    if (error?.code === "23505") {
      return { error: "Cette période existe déjà pour cette année scolaire." };
    }
    if (error.code === "23514") {
      return {
        error: "Les dates de la période doivent rester dans l’année scolaire.",
      };
    }
    if (error.code === "23503" || error.code === "42501") {
      return { error: "L’année scolaire choisie n’est pas accessible." };
    }
    return { error: "Impossible de créer la période scolaire. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Période scolaire créée." };
}

export async function assignSubjectToClass(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = classSubjectInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    academicYearId: formData.get("academicYearId"),
    classId: formData.get("classId"),
    subjectCode: formData.get("subjectCode"),
    coefficient: formData.get("coefficient"),
  });

  if (!input.success) {
    return { error: "Vérifiez la classe, la matière et son coefficient." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: assignmentId, error } = await access.supabase.rpc(
    "assign_catalog_subject_to_class",
    {
      target_organization_id: input.data.organizationId,
      target_academic_year_id: input.data.academicYearId,
      target_class_id: input.data.classId,
      target_subject_code: input.data.subjectCode,
      target_coefficient: input.data.coefficient,
    },
  );

  if (error || !assignmentId) {
    if (error?.code === "23505") {
      return { error: "Cette matière est déjà attribuée à cette classe." };
    }
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer le référentiel." };
    }
    if (error?.code === "23514") {
      return { error: "Le coefficient doit être supérieur à 0 et inférieur ou égal à 100." };
    }
    if (error?.code === "22023" || error?.code === "23503") {
      return { error: "La matière n’est pas disponible pour cette classe." };
    }
    return { error: "Impossible d’attribuer cette matière. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Matière attribuée à la classe." };
}

export async function updateClassSubjectCoefficient(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = updateClassSubjectCoefficientSchema.safeParse({
    organizationId: formData.get("organizationId"),
    classSubjectId: formData.get("classSubjectId"),
    coefficient: formData.get("coefficient"),
  });

  if (!input.success) {
    return { error: "Vérifiez le coefficient saisi." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: updated, error } = await access.supabase.rpc(
    "update_catalog_subject_coefficient",
    {
      target_organization_id: input.data.organizationId,
      target_assignment_id: input.data.classSubjectId,
      target_coefficient: input.data.coefficient,
    },
  );

  if (error || !updated) {
    return { error: "Impossible de modifier ce coefficient." };
  }

  revalidatePath("/dashboard");
  return { success: "Coefficient mis à jour." };
}

export async function createStudentEnrollment(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = studentEnrollmentInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    academicYearId: formData.get("academicYearId"),
    classId: formData.get("classId"),
    fullName: formData.get("fullName"),
    schoolNumber: formData.get("schoolNumber") ?? "",
  });

  if (!input.success) {
    return { error: "Vérifiez le nom, le numéro scolaire et la classe choisie." };
  }

  const access = await getSchoolManagerAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: studentId, error } = await access.supabase.rpc(
    "create_student_enrollment",
    {
      target_organization_id: input.data.organizationId,
      target_academic_year_id: input.data.academicYearId,
      target_class_id: input.data.classId,
      target_full_name: input.data.fullName,
      target_school_number: input.data.schoolNumber,
    },
  );

  if (error || !studentId) {
    if (error?.code === "23505") {
      return { error: "Ce numéro scolaire est déjà utilisé dans cet établissement." };
    }
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer cet établissement." };
    }
    if (error?.code === "22023") {
      return { error: "La classe choisie n’est pas valide pour cette année scolaire." };
    }
    return { error: "Impossible d’ajouter l’élève. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Élève inscrit dans la classe." };
}

export async function linkStudentAccount(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = studentAccountLinkInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    studentId: formData.get("studentId"),
    userId: formData.get("userId"),
  });

  if (!input.success) {
    return { error: "Sélectionnez une fiche et un compte élève valides." };
  }

  const access = await getSchoolManagerAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: linked, error } = await access.supabase.rpc(
    "link_student_account",
    {
      target_organization_id: input.data.organizationId,
      target_student_id: input.data.studentId,
      target_user_id: input.data.userId,
    },
  );

  if (error || linked !== true) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à relier ces comptes." };
    }
    if (error?.code === "22023") {
      return {
        error: "La fiche ou le compte choisi n’est pas valide pour cet établissement.",
      };
    }
    if (error?.code === "23505") {
      return {
        error: "Cette fiche ou ce compte est déjà relié à un autre compte élève.",
      };
    }
    return { error: "Impossible de relier le compte élève. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Le compte élève est relié à cette fiche." };
}

export async function linkParentToStudent(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = parentStudentLinkInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    studentId: formData.get("studentId"),
    parentUserId: formData.get("parentUserId"),
  });

  if (!input.success) {
    return { error: "Sélectionnez un élève et un compte parent valides." };
  }

  const access = await getSchoolManagerAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: linked, error } = await access.supabase.rpc(
    "link_parent_to_student",
    {
      target_organization_id: input.data.organizationId,
      target_student_id: input.data.studentId,
      target_parent_user_id: input.data.parentUserId,
    },
  );

  if (error || linked !== true) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à relier ces comptes." };
    }
    if (error?.code === "22023") {
      return {
        error: "La fiche ou le compte parent choisi n’est pas valide pour cet établissement.",
      };
    }
    if (!error && linked === false) {
      return { error: "Ce parent est déjà relié à cette fiche élève." };
    }
    return { error: "Impossible de relier le parent à cette fiche. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Le parent peut maintenant consulter cette fiche en lecture seule." };
}

export async function unlinkParentFromStudent(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = parentStudentLinkInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    studentId: formData.get("studentId"),
    parentUserId: formData.get("parentUserId"),
  });

  if (!input.success) {
    return { error: "Le lien parent-élève sélectionné n’est pas valide." };
  }

  const access = await getSchoolManagerAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: unlinked, error } = await access.supabase.rpc(
    "unlink_parent_from_student",
    {
      target_organization_id: input.data.organizationId,
      target_student_id: input.data.studentId,
      target_parent_user_id: input.data.parentUserId,
    },
  );

  if (error || unlinked !== true) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à modifier ce lien." };
    }
    return { error: "Impossible de retirer ce lien parent-élève. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Le lien parent-élève a été retiré." };
}

export async function updateStudentEnrollmentStatus(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = enrollmentStatusInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    enrollmentId: formData.get("enrollmentId"),
    status: formData.get("status"),
  });

  if (!input.success) {
    return { error: "Le statut de cette inscription n’est pas valide." };
  }

  const access = await getSchoolManagerAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: enrollment, error } = await access.supabase
    .from("student_enrollments")
    .update({ status: input.data.status })
    .eq("organization_id", input.data.organizationId)
    .eq("id", input.data.enrollmentId)
    .select("id")
    .maybeSingle();

  if (error || !enrollment) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer cet établissement." };
    }
    return { error: "Impossible de modifier le statut de l’inscription." };
  }

  revalidatePath("/dashboard");
  return { success: "Statut de l’inscription mis à jour." };
}

export async function assignTeacherToSchoolClass(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = teacherAssignmentInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    classId: formData.get("classId"),
    teacherUserId: formData.get("teacherUserId"),
  });

  if (!input.success) {
    return { error: "Sélectionnez une classe et un enseignant valides." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: assigned, error } = await access.supabase.rpc(
    "assign_school_class_teacher",
    {
      target_organization_id: input.data.organizationId,
      target_class_id: input.data.classId,
      target_teacher_user_id: input.data.teacherUserId,
    },
  );

  if (error || assigned === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer ces affectations." };
    }
    if (error?.code === "22023") {
      return { error: "La classe ou l’enseignant choisi n’est plus disponible." };
    }
    return { error: "Impossible d’affecter cet enseignant à la classe." };
  }
  if (!assigned) {
    return { error: "Cet enseignant est déjà affecté à cette classe." };
  }

  revalidatePath("/dashboard");
  return { success: "Enseignant affecté à la classe." };
}

export async function removeTeacherFromSchoolClass(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = teacherAssignmentRemovalSchema.safeParse({
    organizationId: formData.get("organizationId"),
    assignmentId: formData.get("assignmentId"),
  });

  if (!input.success) {
    return { error: "Cette affectation n’est pas valide." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: removed, error } = await access.supabase.rpc(
    "remove_school_class_teacher_assignment",
    {
      target_organization_id: input.data.organizationId,
      target_assignment_id: input.data.assignmentId,
    },
  );

  if (error || removed === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer ces affectations." };
    }
    return { error: "Impossible de révoquer cette affectation." };
  }
  if (!removed) {
    return { error: "Cette affectation n’existe plus." };
  }

  revalidatePath("/dashboard");
  return { success: "Affectation révoquée." };
}

export async function assignTeacherToSchoolSubject(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const contextValue = formData.get("context");
  const contextParts =
    typeof contextValue === "string" ? contextValue.split("|") : [];
  const input = subjectTeacherAssignmentInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    classId: contextParts[0],
    subjectId: contextParts[1],
    teacherUserId: formData.get("teacherUserId"),
  });

  if (!input.success || contextParts.length !== 2) {
    return { error: "Sélectionnez une matière et un enseignant valides." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: assigned, error } = await access.supabase.rpc(
    "assign_school_subject_teacher",
    {
      target_organization_id: input.data.organizationId,
      target_class_id: input.data.classId,
      target_subject_id: input.data.subjectId,
      target_teacher_user_id: input.data.teacherUserId,
    },
  );

  if (error || assigned === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer ces affectations." };
    }
    if (error?.code === "22023") {
      return { error: "La matière, la classe ou l’enseignant n’est plus disponible." };
    }
    return { error: "Impossible d’affecter cet enseignant à cette matière." };
  }
  if (!assigned) {
    return { error: "Cet enseignant est déjà affecté à cette matière." };
  }

  revalidatePath("/dashboard");
  return { success: "Enseignant affecté à la matière." };
}

export async function removeTeacherFromSchoolSubject(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = subjectTeacherAssignmentRemovalSchema.safeParse({
    organizationId: formData.get("organizationId"),
    assignmentId: formData.get("assignmentId"),
  });

  if (!input.success) {
    return { error: "Cette affectation n’est pas valide." };
  }

  const access = await getAcademicStructureAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: removed, error } = await access.supabase.rpc(
    "remove_school_subject_teacher_assignment",
    {
      target_organization_id: input.data.organizationId,
      target_assignment_id: input.data.assignmentId,
    },
  );

  if (error || removed === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer ces affectations." };
    }
    return { error: "Impossible de révoquer cette affectation." };
  }
  if (!removed) {
    return { error: "Cette affectation n’existe plus." };
  }

  revalidatePath("/dashboard");
  return { success: "Affectation révoquée." };
}

export async function recordDailyAttendance(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const recordsJson = formData.get("records");
  if (typeof recordsJson !== "string" || recordsJson.length > 128_000) {
    return { error: "Le contenu de l’appel est invalide." };
  }

  let records: unknown;
  try {
    records = JSON.parse(recordsJson);
  } catch (error) {
    if (error instanceof SyntaxError) {
      return { error: "Le contenu de l’appel est invalide." };
    }
    throw error;
  }

  const input = dailyAttendanceInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    classId: formData.get("classId"),
    schoolDate: formData.get("schoolDate"),
    records,
  });

  if (!input.success) {
    return {
      error: "Vérifiez la date et indiquez un statut pour chaque élève.",
    };
  }

  const access = await getAttendanceAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: recordedCount, error } = await access.supabase.rpc(
    "record_daily_attendance",
    {
      target_organization_id: input.data.organizationId,
      target_class_id: input.data.classId,
      target_school_date: input.data.schoolDate,
      target_records: input.data.records.map((record) => ({
        enrollment_id: record.enrollmentId,
        status: record.status,
      })),
    },
  );

  if (error || recordedCount === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à enregistrer cet appel." };
    }
    if (error?.code === "22023") {
      return {
        error:
          "Vérifiez que la date appartient à l’année scolaire et que chaque élève inscrit possède un statut.",
      };
    }
    if (error?.code === "54000") {
      return {
        error: "Cette classe dépasse la limite de taille du registre de présences.",
      };
    }
    return { error: "Impossible d’enregistrer l’appel. Réessayez." };
  }

  if (recordedCount !== input.data.records.length) {
    return { error: "L’appel n’a pas pu être enregistré en entier." };
  }

  revalidatePath("/dashboard");
  return { success: "Appel enregistré pour toute la classe." };
}

export async function createSchoolAssessment(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const contextValue = formData.get("context");
  const contextParts =
    typeof contextValue === "string" ? contextValue.split("|") : [];
  const input = schoolAssessmentInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    academicTermId: contextParts[0],
    classId: contextParts[1],
    subjectId: contextParts[2],
    title: formData.get("title"),
    assessmentDate: formData.get("assessmentDate"),
    maxScore: formData.get("maxScore"),
  });

  if (!input.success || contextParts.length !== 3) {
    return { error: "Vérifiez la période, la classe, la matière et la note maximale." };
  }

  const access = await getGradebookAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }
  if (access.role === "director") {
    return {
      error: "La création d’évaluations est réservée au responsable pédagogique et aux enseignants.",
    };
  }

  const { data: assessmentId, error } = await access.supabase.rpc(
    "create_school_assessment",
    {
      target_organization_id: input.data.organizationId,
      target_academic_term_id: input.data.academicTermId,
      target_class_id: input.data.classId,
      target_subject_id: input.data.subjectId,
      target_title: input.data.title,
      target_assessment_date: input.data.assessmentDate,
      target_max_score: input.data.maxScore,
    },
  );

  if (error || !assessmentId) {
    if (error?.code === "42501") {
      return {
        error: "Vous n’êtes pas autorisé à créer une évaluation pour cette classe.",
      };
    }
    if (error?.code === "22023") {
      return { error: "La période, la classe ou la matière n’est plus disponible." };
    }
    if (error?.code === "23514") {
      return {
        error: "La date de l’évaluation doit appartenir à la période scolaire choisie.",
      };
    }
    if (error?.code === "23505") {
      return {
        error: "Une évaluation portant le même nom existe déjà à cette date.",
      };
    }
    return { error: "Impossible de créer l’évaluation. Réessayez." };
  }

  revalidatePath("/dashboard");
  return { success: "Évaluation créée." };
}

export async function recordSchoolAssessmentScores(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const recordsJson = formData.get("records");
  if (typeof recordsJson !== "string" || recordsJson.length > 128_000) {
    return { error: "Le contenu des notes est invalide." };
  }

  let records: unknown;
  try {
    records = JSON.parse(recordsJson);
  } catch (error) {
    if (error instanceof SyntaxError) {
      return { error: "Le contenu des notes est invalide." };
    }
    throw error;
  }

  const input = schoolAssessmentScoresInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    assessmentId: formData.get("assessmentId"),
    records,
  });

  if (!input.success) {
    return {
      error: "Vérifiez que chaque élève a une note valide et qu’aucun élève n’est répété.",
    };
  }

  const access = await getGradebookAccess(input.data.organizationId);
  if ("error" in access) {
    return { error: access.error };
  }
  if (access.role === "director") {
    return {
      error: "La saisie des notes est réservée au responsable pédagogique et aux enseignants.",
    };
  }

  const { data: recordedCount, error } = await access.supabase.rpc(
    "record_school_assessment_scores",
    {
      target_organization_id: input.data.organizationId,
      target_assessment_id: input.data.assessmentId,
      target_scores: input.data.records.map((record) => ({
        enrollment_id: record.enrollmentId,
        score: record.score,
      })),
    },
  );

  if (error || recordedCount === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à saisir les notes de cette classe." };
    }
    if (error?.code === "22023") {
      return {
        error: "Vérifiez que les élèves sont inscrits et que les notes ne dépassent pas le barème.",
      };
    }
    if (error?.code === "54000") {
      return { error: "L’effectif de cette classe dépasse la limite de saisie." };
    }
    return { error: "Impossible d’enregistrer les notes. Réessayez." };
  }
  if (recordedCount !== input.data.records.length) {
    return { error: "Les notes n’ont pas pu être enregistrées en entier." };
  }

  revalidatePath("/dashboard");
  return { success: "Notes enregistrées pour cette évaluation." };
}

export async function inviteMember(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = invitationSchema.safeParse({
    organizationId: formData.get("organizationId"),
    email: formData.get("email"),
    displayName: formData.get("displayName"),
    role: formData.get("role"),
  });

  if (!input.success) {
    return {
      error: "Vérifiez l’adresse e-mail, le nom et le rôle de la personne.",
    };
  }

  if (!hasSupabaseConfig() || !hasSupabaseAdminConfig()) {
    return { error: "Le service d’invitation n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError || !user) {
    return { error: "Votre session ne permet pas cette invitation." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("id")
    .eq("organization_id", input.data.organizationId)
    .eq("user_id", user.id)
    .eq("role", "director")
    .eq("status", "active")
    .maybeSingle();

  if (membershipError || !membership) {
    return { error: "Vous n’êtes pas autorisé à inviter dans cet établissement." };
  }

  const { data: organization, error: organizationError } = await supabase
    .from("organizations")
    .select("id")
    .eq("id", input.data.organizationId)
    .eq("status", "active")
    .maybeSingle();

  if (organizationError || !organization) {
    return { error: "Vous n’êtes pas autorisé à inviter dans cet établissement." };
  }

  const admin = createSupabaseAdminClient();
  const { data: invitationId, error: invitationError } = await supabase.rpc(
    "create_organization_invitation",
    {
      target_organization_id: input.data.organizationId,
      target_email: input.data.email,
      target_display_name: input.data.displayName,
      target_role: input.data.role,
    },
  );

  if (invitationError || !invitationId) {
    if (invitationError?.code === "23505") {
      return { error: "Une invitation est déjà en attente pour cette adresse." };
    }

    return { error: "Impossible de préparer l’invitation. Réessayez plus tard." };
  }

  const { data: invitedUser, error: inviteError } =
    await admin.auth.admin.inviteUserByEmail(input.data.email, {
      redirectTo: getAuthCallbackUrl(
        `/dashboard?invitation=${encodeURIComponent(invitationId)}`,
      ),
    });

  if (inviteError || !invitedUser.user) {
    revalidatePath("/dashboard");
    return {
      error:
        "L’envoi n’a pas pu être confirmé. L’invitation reste en attente; vérifiez votre boîte e-mail ou annulez-la depuis le tableau de bord avant de réessayer.",
    };
  }

  revalidatePath("/dashboard");
  return { success: "Invitation envoyée. Elle expirera dans 7 jours." };
}

export async function cancelMemberInvitation(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const invitationId = z.string().uuid().safeParse(formData.get("invitationId"));
  if (!invitationId.success) {
    return { error: "Cette invitation n’est pas valide." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError || !user) {
    return { error: "Votre session ne permet pas cette action." };
  }

  const { data: cancelled, error } = await supabase.rpc(
    "cancel_organization_invitation",
    { target_invitation_id: invitationId.data },
  );

  if (error) {
    return { error: "Impossible d’annuler l’invitation. Réessayez." };
  }
  if (!cancelled) {
    return { error: "Cette invitation n’est plus en attente." };
  }

  revalidatePath("/dashboard");
  return { success: "Invitation annulée." };
}

export async function createPlatformOrganization(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformOrganizationInputSchema.safeParse({
    name: formData.get("name"),
    slug: formData.get("slug"),
    directorEmail: formData.get("directorEmail"),
    directorName: formData.get("directorName"),
  });

  if (!input.success) {
    return {
      error:
        "Vérifiez le nom, l’identifiant URL et les coordonnées de la direction.",
    };
  }
  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data, error } = await access.supabase.rpc(
    "create_platform_organization",
    {
      target_name: input.data.name,
      target_slug: input.data.slug,
      target_director_email: input.data.directorEmail,
      target_director_name: input.data.directorName,
    },
  );

  if (error || !data) {
    if (error?.code === "23505") {
      return { error: "Cet identifiant d’établissement est déjà utilisé." };
    }
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à créer cet établissement." };
    }
    if (error?.code === "22023") {
      return {
        error:
          "Vérifiez les coordonnées de la direction et confirmez son adresse e-mail si son compte existe déjà.",
      };
    }
    return { error: "Impossible de créer l’établissement. Réessayez." };
  }

  const createdOrganizationSchema = z
    .array(
      z.object({
        organization_id: z.string().uuid(),
        invitation_id: z.string().uuid().nullable(),
        director_user_id: z.string().uuid().nullable(),
      }),
    )
    .length(1);
  const createdOrganization = createdOrganizationSchema.safeParse(data);

  if (!createdOrganization.success) {
    throw new Error("La création de l’établissement a renvoyé un format inattendu.");
  }

  const created = createdOrganization.data[0];
  if (created.invitation_id) {
    if (!hasSupabaseAdminConfig()) {
      revalidatePath("/admin");
      return {
        error:
          "L’établissement est créé, mais le service d’invitation n’est pas configuré. L’invitation reste disponible pour un nouvel envoi.",
      };
    }

    const admin = createSupabaseAdminClient();
    const { data: invitedUser, error: inviteError } =
      await admin.auth.admin.inviteUserByEmail(input.data.directorEmail, {
        redirectTo: getAuthCallbackUrl(
          `/dashboard?invitation=${encodeURIComponent(created.invitation_id)}`,
        ),
      });

    if (inviteError || !invitedUser.user) {
      revalidatePath("/admin");
      return {
        error:
          "L’établissement est créé, mais l’envoi du lien n’a pas été confirmé. L’invitation reste disponible dans la liste pour un nouvel envoi ou une annulation.",
      };
    }
  }

  revalidatePath("/admin");
  revalidatePath("/dashboard");
  return {
    success: created.director_user_id
      ? "Établissement créé et direction rattachée au compte confirmé."
      : "Établissement créé et invitation de la direction envoyée.",
  };
}

export async function setPlatformOrganizationStatus(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformOrganizationStatusSchema.safeParse({
    organizationId: formData.get("organizationId"),
    status: formData.get("status"),
  });

  if (!input.success) {
    return { error: "L’établissement ou son statut n’est pas valide." };
  }

  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: updated, error } = await access.supabase.rpc(
    "set_platform_organization_status",
    {
      target_organization_id: input.data.organizationId,
      target_status: input.data.status,
    },
  );

  if (error || updated === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à modifier cet établissement." };
    }
    if (error?.code === "22023") {
      return { error: "Seuls les statuts actif et suspendu sont disponibles." };
    }
    return { error: "Impossible de modifier le statut de l’établissement." };
  }
  if (!updated) {
    return { error: "Cet établissement n’existe plus ou est archivé." };
  }

  revalidatePath("/admin");
  revalidatePath("/dashboard");
  return {
    success:
      input.data.status === "suspended"
        ? "Établissement suspendu; ses accès sont bloqués."
        : "Établissement réactivé.",
  };
}

export async function grantPlatformAdmin(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformAdminEmailSchema.safeParse({
    email: formData.get("email"),
  });

  if (!input.success) {
    return { error: "Saisissez l’adresse d’un compte Supabase Auth confirmé." };
  }

  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: granted, error } = await access.supabase.rpc(
    "grant_platform_admin",
    { target_email: input.data.email },
  );

  if (error || granted === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer les administrateurs." };
    }
    if (error?.code === "22023") {
      return { error: "Aucun compte confirmé ne correspond à cette adresse." };
    }
    return { error: "Impossible d’ajouter cet administrateur." };
  }
  if (!granted) {
    return { error: "Ce compte est déjà administrateur de la plateforme." };
  }

  revalidatePath("/admin");
  return { success: "Administrateur plateforme ajouté." };
}

export async function removePlatformAdmin(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformAdminRemovalSchema.safeParse({
    userId: formData.get("userId"),
  });

  if (!input.success) {
    return { error: "Ce compte administrateur n’est pas valide." };
  }

  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: removed, error } = await access.supabase.rpc(
    "remove_platform_admin",
    { target_user_id: input.data.userId },
  );

  if (error || removed === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à gérer les administrateurs." };
    }
    if (error?.code === "22023") {
      return {
        error:
          error.message.includes("pending director invitations")
            ? "Annulez d’abord les invitations de direction encore en attente."
            : "Le dernier administrateur plateforme ne peut pas être retiré.",
      };
    }
    return { error: "Impossible de retirer cet administrateur." };
  }
  if (!removed) {
    return { error: "Ce compte n’est plus administrateur de la plateforme." };
  }

  revalidatePath("/admin");
  return { success: "Accès administrateur retiré." };
}

export async function updateOrganizationPublicProfile(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = organizationPublicProfileInputSchema.safeParse({
    organizationId: formData.get("organizationId"),
    websiteUrl: formData.get("websiteUrl") ?? "",
    logoUrl: formData.get("logoUrl") ?? "",
    isPublic: formData.get("isPublic") === "on",
  });

  if (!input.success) {
    return {
      error:
        "Vérifiez les adresses HTTPS du site officiel et du logo de l’établissement.",
    };
  }

  if (!hasSupabaseConfig()) {
    return { error: "Le service des établissements n’est pas configuré." };
  }

  const supabase = await createServerActionClient();
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser();

  if (userError || !user) {
    return { error: "Votre session ne permet pas cette modification." };
  }

  const { data: membership, error: membershipError } = await supabase
    .from("memberships")
    .select("id")
    .eq("organization_id", input.data.organizationId)
    .eq("user_id", user.id)
    .eq("role", "director")
    .eq("status", "active")
    .maybeSingle();

  if (membershipError || !membership) {
    return {
      error: "Seule la direction active de cet établissement peut modifier sa présence publique.",
    };
  }

  const { data: profile, error } = await supabase
    .from("organization_public_profiles")
    .update({
      website_url: input.data.websiteUrl,
      logo_url: input.data.logoUrl,
      is_public: input.data.isPublic,
    })
    .eq("organization_id", input.data.organizationId)
    .select("organization_id")
    .maybeSingle();

  if (error || !profile) {
    return {
      error: "Impossible d’enregistrer le profil public de l’établissement.",
    };
  }

  revalidatePath("/");
  revalidatePath("/dashboard");
  return {
    success: input.data.isPublic
      ? "Le profil de l’établissement est publié dans l’annuaire."
      : "Le profil est enregistré et reste absent de l’annuaire public.",
  };
}

export async function resendPlatformDirectorInvitation(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformDirectorInvitationSchema.safeParse({
    invitationId: formData.get("invitationId"),
  });

  if (!input.success) {
    return { error: "Cette invitation n’est pas valide." };
  }
  if (!hasSupabaseAdminConfig()) {
    return { error: "Le service d’invitation n’est pas configuré côté serveur." };
  }

  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: email, error } = await access.supabase.rpc(
    "prepare_platform_director_invitation",
    { target_invitation_id: input.data.invitationId },
  );

  if (error || !email) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à renvoyer cette invitation." };
    }
    return { error: "Cette invitation n’est plus disponible." };
  }

  const admin = createSupabaseAdminClient();
  const { data: invitedUser, error: inviteError } =
    await admin.auth.admin.inviteUserByEmail(email, {
      redirectTo: getAuthCallbackUrl(
        `/dashboard?invitation=${encodeURIComponent(input.data.invitationId)}`,
      ),
    });

  if (inviteError || !invitedUser.user) {
    revalidatePath("/admin");
    return {
      error:
        "Le renvoi n’a pas été confirmé. Vérifiez la configuration e-mail et l’état du compte destinataire.",
    };
  }

  revalidatePath("/admin");
  return { success: "Invitation renvoyée; elle expire dans 7 jours." };
}

export async function cancelPlatformDirectorInvitation(
  _previousState: AuthFormState,
  formData: FormData,
): Promise<AuthFormState> {
  const input = platformDirectorInvitationSchema.safeParse({
    invitationId: formData.get("invitationId"),
  });

  if (!input.success) {
    return { error: "Cette invitation n’est pas valide." };
  }

  const access = await getPlatformAdminAccess();
  if ("error" in access) {
    return { error: access.error };
  }

  const { data: cancelled, error } = await access.supabase.rpc(
    "cancel_platform_director_invitation",
    { target_invitation_id: input.data.invitationId },
  );

  if (error || cancelled === null) {
    if (error?.code === "42501") {
      return { error: "Vous n’êtes pas autorisé à annuler cette invitation." };
    }
    return { error: "Impossible d’annuler cette invitation." };
  }
  if (!cancelled) {
    return { error: "Cette invitation n’est plus en attente." };
  }

  revalidatePath("/admin");
  return { success: "Invitation de direction annulée." };
}
