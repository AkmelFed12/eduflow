import { z } from "zod";
import { createServerComponentClient } from "@/lib/supabase/server";
import { SchoolAcademicCatalogManager } from "./school-academic-catalog-manager";
import { SchoolDirectoryManager } from "./school-directory-manager";

const academicYearSchema = z.object({
  id: z.string().uuid(),
  name: z.string(),
  starts_on: z.iso.date(),
  ends_on: z.iso.date(),
});
const academicYearsSchema = z.array(
  academicYearSchema,
);
const schoolClassesSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    level_id: z.string().uuid().nullable(),
    name: z.string(),
  }),
);
const schoolLevelsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
    stage: z.enum(["primary", "secondary"]),
    sort_order: z.number().int(),
    catalog_code: z.string().nullable(),
  }),
);
const schoolLevelCatalogSchema = z.array(
  z.object({
    code: z.string(),
    stage: z.enum(["primary", "secondary"]),
    cycle: z.enum(["primary", "secondary_first", "secondary_second"]),
    track: z.enum(["general", "technical"]),
    grade_code: z.string(),
    grade_label: z.string(),
    series_code: z.string().nullable(),
    series_label: z.string().nullable(),
    label: z.string(),
    sort_order: z.number().int(),
  }),
);
const academicTermsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    name: z.string(),
    starts_on: z.iso.date(),
    ends_on: z.iso.date(),
  }),
);
const subjectsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
    code: z.string().nullable(),
    catalog_code: z.string().nullable(),
  }),
);
const subjectCatalogSchema = z.array(
  z.object({
    code: z.string(),
    name: z.string(),
    applicable_cycles: z.array(
      z.enum(["primary", "secondary_first", "secondary_second"]),
    ),
    counts_for_average: z.boolean(),
    sort_order: z.number().int(),
  }),
);
const classSubjectsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    class_id: z.string().uuid(),
    subject_id: z.string().uuid(),
    coefficient: z.coerce.number().finite(),
  }),
);
const studentsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    full_name: z.string(),
    school_number: z.string().nullable(),
  }),
);
const studentEnrollmentsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    student_id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    class_id: z.string().uuid(),
    status: z.enum(["enrolled", "completed", "withdrawn"]),
  }),
);
const studentAccountLinksSchema = z.array(
  z.object({
    student_id: z.string().uuid(),
  }),
);
const unlinkedStudentAccountsSchema = z.array(
  z.object({
    user_id: z.string().uuid(),
    display_name: z.string(),
    email: z.string().email(),
  }),
);
const parentAccountsSchema = z.array(
  z.object({
    user_id: z.string().uuid(),
    display_name: z.string(),
    email: z.string().email(),
  }),
);
const parentLinksSchema = z.array(
  z.object({
    parent_user_id: z.string().uuid(),
    student_id: z.string().uuid(),
    parent_display_name: z.string(),
    parent_email: z.string().email().nullable(),
    student_name: z.string(),
    school_number: z.string().nullable(),
  }),
);

export async function SchoolDirectory({
  organizationId,
  role,
}: {
  organizationId: string;
  role: "director" | "secretary" | "academic_coordinator";
}) {
  const supabase = await createServerComponentClient();
  const [
    yearsResult,
    classesResult,
    studentsResult,
    enrollmentsResult,
    levelsResult,
    termsResult,
    subjectsResult,
    levelCatalogResult,
    subjectCatalogResult,
    classSubjectsResult,
  ] = await Promise.all([
    supabase
      .from("academic_years")
      .select("id, name, starts_on, ends_on")
      .eq("organization_id", organizationId)
      .order("starts_on", { ascending: false })
      .limit(100),
    supabase
      .from("school_classes")
      .select("id, academic_year_id, level_id, name")
      .eq("organization_id", organizationId)
      .order("name")
      .limit(500),
    supabase
      .from("students")
      .select("id, full_name, school_number")
      .eq("organization_id", organizationId)
      .order("full_name")
      .limit(1000),
    supabase
      .from("student_enrollments")
      .select("id, student_id, academic_year_id, class_id, status")
      .eq("organization_id", organizationId)
      .order("created_at", { ascending: false })
      .limit(1000),
    supabase
      .from("school_levels")
      .select("id, name, stage, sort_order, catalog_code")
      .eq("organization_id", organizationId)
      .order("sort_order")
      .order("name")
      .limit(500),
    supabase
      .from("academic_terms")
      .select("id, academic_year_id, name, starts_on, ends_on")
      .eq("organization_id", organizationId)
      .order("starts_on")
      .limit(500),
    supabase
      .from("subjects")
      .select("id, name, code, catalog_code")
      .eq("organization_id", organizationId)
      .order("name")
      .limit(500),
    supabase
      .from("ci_school_level_catalog")
      .select(
        "code, stage, cycle, track, grade_code, grade_label, series_code, series_label, label, sort_order",
      )
      .order("sort_order"),
    supabase
      .from("ci_subject_catalog")
      .select("code, name, applicable_cycles, counts_for_average, sort_order")
      .order("sort_order"),
    supabase
      .from("class_subjects")
      .select("id, academic_year_id, class_id, subject_id, coefficient")
      .eq("organization_id", organizationId)
      .order("created_at", { ascending: false })
      .limit(1000),
  ]);

  if (
    yearsResult.error ||
    classesResult.error ||
    studentsResult.error ||
    enrollmentsResult.error ||
    levelsResult.error ||
    termsResult.error ||
    subjectsResult.error ||
    levelCatalogResult.error ||
    subjectCatalogResult.error ||
    classSubjectsResult.error
  ) {
    throw new Error("Impossible de charger l’annuaire de l’établissement.");
  }

  const academicYears = academicYearsSchema.safeParse(yearsResult.data);
  const schoolClasses = schoolClassesSchema.safeParse(classesResult.data);
  const students = studentsSchema.safeParse(studentsResult.data);
  const studentEnrollments = studentEnrollmentsSchema.safeParse(
    enrollmentsResult.data,
  );
  const schoolLevels = schoolLevelsSchema.safeParse(levelsResult.data);
  const academicTerms = academicTermsSchema.safeParse(termsResult.data);
  const subjects = subjectsSchema.safeParse(subjectsResult.data);
  const levelCatalog = schoolLevelCatalogSchema.safeParse(
    levelCatalogResult.data,
  );
  const subjectCatalog = subjectCatalogSchema.safeParse(
    subjectCatalogResult.data,
  );
  const classSubjects = classSubjectsSchema.safeParse(classSubjectsResult.data);

  if (
    !academicYears.success ||
    !schoolClasses.success ||
    !students.success ||
    !studentEnrollments.success ||
    !schoolLevels.success ||
    !academicTerms.success ||
    !subjects.success ||
    !levelCatalog.success ||
    !subjectCatalog.success ||
    !classSubjects.success
  ) {
    throw new Error("Les données de l’annuaire ont un format inattendu.");
  }

  let linkedStudentIds: string[] = [];
  let unlinkedStudentAccounts: z.infer<
    typeof unlinkedStudentAccountsSchema
  > = [];
  let parentAccounts: z.infer<typeof parentAccountsSchema> = [];
  let parentLinks: z.infer<typeof parentLinksSchema> = [];
  if (role === "director" || role === "secretary") {
    const [
      linksResult,
      accountsResult,
      parentAccountsResult,
      parentLinksResult,
    ] = await Promise.all([
      supabase
        .from("student_account_links")
        .select("student_id")
        .eq("organization_id", organizationId)
        .limit(1000),
      supabase.rpc("list_unlinked_student_accounts", {
        target_organization_id: organizationId,
      }),
      supabase.rpc("list_organization_parent_accounts", {
        target_organization_id: organizationId,
      }),
      supabase.rpc("list_organization_parent_links", {
        target_organization_id: organizationId,
      }),
    ]);

    if (linksResult.error) {
      throw new Error("Impossible de charger les liens du portail élève.");
    }
    if (accountsResult.error) {
      throw new Error("Impossible de charger les comptes élèves à relier.");
    }
    if (parentAccountsResult.error || parentLinksResult.error) {
      throw new Error("Impossible de charger les liens du portail parent.");
    }

    const links = studentAccountLinksSchema.safeParse(linksResult.data);
    const accounts = unlinkedStudentAccountsSchema.safeParse(
      accountsResult.data,
    );
    const parsedParentAccounts = parentAccountsSchema.safeParse(
      parentAccountsResult.data,
    );
    const parsedParentLinks = parentLinksSchema.safeParse(parentLinksResult.data);
    if (
      !links.success ||
      !accounts.success ||
      !parsedParentAccounts.success ||
      !parsedParentLinks.success
    ) {
      throw new Error("Les comptes élèves à relier ont un format inattendu.");
    }

    linkedStudentIds = links.data.map(({ student_id }) => student_id);
    unlinkedStudentAccounts = accounts.data;
    parentAccounts = parsedParentAccounts.data;
    parentLinks = parsedParentLinks.data;
  }

  return (
    <>
      <SchoolDirectoryManager
        academicYears={academicYears.data}
        classes={schoolClasses.data}
        enrollments={studentEnrollments.data}
        catalogLevels={levelCatalog.data}
        canManageEnrollment={role === "director" || role === "secretary"}
        canManageStructure={
          role === "director" || role === "academic_coordinator"
        }
        linkedStudentIds={linkedStudentIds}
        levels={schoolLevels.data}
        organizationId={organizationId}
        parentAccounts={parentAccounts}
        parentLinks={parentLinks}
        unlinkedStudentAccounts={unlinkedStudentAccounts}
        students={students.data}
        truncated={
          academicYears.data.length === 100 ||
          schoolClasses.data.length === 500 ||
          students.data.length === 1000 ||
          studentEnrollments.data.length === 1000 ||
          linkedStudentIds.length === 1000 ||
          unlinkedStudentAccounts.length === 1000 ||
          parentAccounts.length === 1000 ||
          parentLinks.length === 1000
        }
      />
      {(role === "director" || role === "academic_coordinator") && (
        <SchoolAcademicCatalogManager
          academicYears={academicYears.data.map((year) => ({
            id: year.id,
            name: year.name,
          }))}
          classes={schoolClasses.data}
          classSubjects={classSubjects.data}
          catalogLevels={levelCatalog.data}
          levels={schoolLevels.data}
          organizationId={organizationId}
          subjects={subjects.data}
          catalogSubjects={subjectCatalog.data}
          terms={academicTerms.data}
          truncated={
            schoolLevels.data.length === 500 ||
            academicTerms.data.length === 500 ||
            subjects.data.length === 500 ||
            levelCatalog.data.length === 500 ||
            subjectCatalog.data.length === 500 ||
            classSubjects.data.length === 1000
          }
        />
      )}
    </>
  );
}
