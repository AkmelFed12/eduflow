import { z } from "zod";
import { createServerComponentClient } from "@/lib/supabase/server";
import { SchoolGradebookManager } from "./school-gradebook-manager";

const numericSchema = z
  .union([z.number(), z.string()])
  .transform(Number)
  .pipe(z.number().finite());

const gradebookContextsSchema = z.array(
  z.object({
    academic_term_id: z.string().uuid(),
    term_name: z.string(),
    academic_year_id: z.string().uuid(),
    academic_year_name: z.string(),
    class_id: z.string().uuid(),
    class_name: z.string(),
    subject_id: z.string().uuid(),
    subject_name: z.string(),
  }),
);

const assessmentsSchema = z.array(
  z.object({
    assessment_id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    academic_year_name: z.string(),
    academic_term_id: z.string().uuid(),
    term_name: z.string(),
    class_id: z.string().uuid(),
    class_name: z.string(),
    subject_id: z.string().uuid(),
    subject_name: z.string(),
    title: z.string(),
    assessment_date: z.iso.date(),
    max_score: numericSchema,
    student_count: z.number().int().nonnegative(),
    graded_count: z.number().int().nonnegative(),
  }),
);

const assessmentRosterSchema = z.array(
  z.object({
    enrollment_id: z.string().uuid(),
    student_name: z.string(),
    score: numericSchema.nullable(),
  }),
);

const assignableTeachersSchema = z.array(
  z.object({
    user_id: z.string().uuid(),
    display_name: z.string(),
  }),
);

const subjectTeacherAssignmentsSchema = z.array(
  z.object({
    assignment_id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    academic_year_name: z.string(),
    class_id: z.string().uuid(),
    class_name: z.string(),
    subject_id: z.string().uuid(),
    subject_name: z.string(),
    teacher_user_id: z.string().uuid(),
    teacher_name: z.string(),
  }),
);

type GradebookRole = "director" | "academic_coordinator" | "teacher";

export async function SchoolGradebook({
  organizationId,
  role,
  requestedAssessmentId,
}: {
  organizationId: string;
  role: GradebookRole;
  requestedAssessmentId?: string;
}) {
  const supabase = await createServerComponentClient();
  const [contextsResult, assessmentsResult] = await Promise.all([
    supabase.rpc("list_gradebook_contexts", {
      target_organization_id: organizationId,
    }),
    supabase.rpc("list_school_assessments", {
      target_organization_id: organizationId,
    }),
  ]);

  if (contextsResult.error || assessmentsResult.error) {
    throw new Error("Impossible de charger le carnet d’évaluations.");
  }

  const contexts = gradebookContextsSchema.safeParse(contextsResult.data);
  const assessments = assessmentsSchema.safeParse(assessmentsResult.data);
  if (!contexts.success || !assessments.success) {
    throw new Error("Les données du carnet d’évaluations ont un format inattendu.");
  }

  let assignableTeachers: z.infer<typeof assignableTeachersSchema> = [];
  let subjectTeacherAssignments: z.infer<
    typeof subjectTeacherAssignmentsSchema
  > = [];
  if (role !== "teacher") {
    const [teachersResult, assignmentsResult] = await Promise.all([
      supabase.rpc("list_assignable_school_teachers", {
        target_organization_id: organizationId,
      }),
      supabase.rpc("list_school_subject_teacher_assignments", {
        target_organization_id: organizationId,
      }),
    ]);

    if (teachersResult.error || assignmentsResult.error) {
      throw new Error("Impossible de charger les affectations par matière.");
    }

    const teachers = assignableTeachersSchema.safeParse(teachersResult.data);
    const assignments = subjectTeacherAssignmentsSchema.safeParse(
      assignmentsResult.data,
    );
    if (!teachers.success || !assignments.success) {
      throw new Error("Les affectations par matière ont un format inattendu.");
    }

    assignableTeachers = teachers.data;
    subjectTeacherAssignments = assignments.data;
  }

  const selectedAssessment =
    assessments.data.find(
      (assessment) => assessment.assessment_id === requestedAssessmentId,
    ) ?? assessments.data[0];
  let roster: z.infer<typeof assessmentRosterSchema> = [];
  let rosterError = "";

  if (selectedAssessment) {
    const rosterResult = await supabase.rpc("list_school_assessment_roster", {
      target_organization_id: organizationId,
      target_assessment_id: selectedAssessment.assessment_id,
    });

    if (rosterResult.error?.code === "54000") {
      rosterError =
        "Cette classe dépasse la limite de taille du carnet d’évaluations.";
    } else if (rosterResult.error) {
      throw new Error("Impossible de charger les élèves de cette évaluation.");
    } else {
      const parsedRoster = assessmentRosterSchema.safeParse(rosterResult.data);
      if (!parsedRoster.success) {
        throw new Error("Le carnet d’évaluations a un format inattendu.");
      }
      roster = parsedRoster.data;
    }
  }

  return (
    <SchoolGradebookManager
      assessments={assessments.data}
      assignableTeachers={assignableTeachers}
      contexts={contexts.data}
      organizationId={organizationId}
      requestedAssessmentId={selectedAssessment?.assessment_id ?? ""}
      role={role}
      roster={roster}
      rosterError={rosterError}
      subjectTeacherAssignments={subjectTeacherAssignments}
      truncated={
        contexts.data.length === 2000 ||
        assessments.data.length === 2000 ||
        subjectTeacherAssignments.length === 1000 ||
        assignableTeachers.length === 1000
      }
    />
  );
}
