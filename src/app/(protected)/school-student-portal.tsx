import { z } from "zod";
import { createServerComponentClient } from "@/lib/supabase/server";

const numericSchema = z
  .union([z.number(), z.string()])
  .transform(Number)
  .pipe(z.number().finite());

const studentLinkSchema = z.object({
  student_id: z.string().uuid(),
});
const parentLinksSchema = z.array(
  z.object({
    student_id: z.string().uuid(),
  }),
);
const studentSchema = z.object({
  id: z.string().uuid(),
  full_name: z.string(),
  school_number: z.string().nullable(),
});
const enrollmentsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    class_id: z.string().uuid(),
    status: z.enum(["enrolled", "completed", "withdrawn"]),
  }),
);
const academicYearsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
  }),
);
const schoolClassesSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
    academic_year_id: z.string().uuid(),
  }),
);
const attendanceSchema = z.array(
  z.object({
    id: z.string().uuid(),
    student_enrollment_id: z.string().uuid(),
    school_date: z.iso.date(),
    status: z.enum(["present", "absent", "late", "excused"]),
  }),
);
const scoresSchema = z.array(
  z.object({
    id: z.string().uuid(),
    student_enrollment_id: z.string().uuid(),
    assessment_id: z.string().uuid(),
    score: numericSchema,
  }),
);
const assessmentsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_term_id: z.string().uuid(),
    subject_id: z.string().uuid(),
    title: z.string(),
    assessment_date: z.iso.date(),
    max_score: numericSchema,
  }),
);
const subjectsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
  }),
);
const termsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
  }),
);

const enrollmentStatusLabels = {
  enrolled: "Inscrit",
  completed: "Année terminée",
  withdrawn: "Retiré",
} as const;
const attendanceStatusLabels = {
  present: "Présent",
  absent: "Absent",
  late: "En retard",
  excused: "Absence justifiée",
} as const;

function unique(values: string[]) {
  return [...new Set(values)];
}

function formatSchoolDate(value: string) {
  const [year, month, day] = value.split("-");
  return `${day}/${month}/${year}`;
}

function formatScore(value: number) {
  return new Intl.NumberFormat("fr-FR", {
    maximumFractionDigits: 2,
  }).format(value);
}

function StudentPortalNotice({
  children,
  organizationId,
  viewer,
}: {
  children: string;
  organizationId: string;
  viewer: "student" | "parent";
}) {
  return (
    <section
      aria-labelledby={`student-portal-title-${organizationId}`}
      className="school-student-portal"
    >
      <h4 id={`student-portal-title-${organizationId}`}>
        {viewer === "parent" ? "Espace parent" : "Mon espace élève"}
      </h4>
      <p className="auth-hint" role="status">
        {children}
      </p>
    </section>
  );
}

export async function SchoolStudentPortal({
  organizationId,
  linkedStudentId,
  viewer = "student",
}: {
  organizationId: string;
  linkedStudentId?: string;
  viewer?: "student" | "parent";
}) {
  const studentKey = linkedStudentId ?? "self";
  const portalTitleId = `student-portal-title-${organizationId}-${studentKey}`;
  const enrollmentsTitleId = `student-enrollments-title-${organizationId}-${studentKey}`;
  const gradesTitleId = `student-grades-title-${organizationId}-${studentKey}`;
  const attendanceTitleId = `student-attendance-title-${organizationId}-${studentKey}`;
  const supabase = await createServerComponentClient();

  let studentId = linkedStudentId;

  if (!studentId) {
    const linkResult = await supabase
      .from("student_account_links")
      .select("student_id")
      .eq("organization_id", organizationId)
      .maybeSingle();

    if (linkResult.error) {
      throw new Error("Impossible de vérifier le lien de votre dossier élève.");
    }

    const link = studentLinkSchema.nullable().safeParse(linkResult.data);
    if (!link.success) {
      throw new Error("Le lien de votre dossier élève a un format inattendu.");
    }
    if (!link.data) {
      return (
        <StudentPortalNotice organizationId={organizationId} viewer={viewer}>
          Votre compte n’est pas encore relié à une fiche élève. Contactez le
          secrétariat de votre établissement.
        </StudentPortalNotice>
      );
    }

    studentId = link.data.student_id;
  }

  const [studentResult, enrollmentsResult] = await Promise.all([
    supabase
      .from("students")
      .select("id, full_name, school_number")
      .eq("organization_id", organizationId)
      .eq("id", studentId)
      .maybeSingle(),
    supabase
      .from("student_enrollments")
      .select("id, academic_year_id, class_id, status")
      .eq("organization_id", organizationId)
      .eq("student_id", studentId)
      .order("created_at", { ascending: false })
      .limit(100),
  ]);

  if (studentResult.error || enrollmentsResult.error) {
    throw new Error("Impossible de charger votre dossier élève.");
  }

  const student = studentSchema.safeParse(studentResult.data);
  const enrollments = enrollmentsSchema.safeParse(enrollmentsResult.data);
  if (!student.success || !enrollments.success) {
    throw new Error("Votre dossier élève a un format inattendu.");
  }
  if (student.data.id !== studentId) {
    throw new Error("Le lien du dossier élève ne correspond pas à votre compte.");
  }

  if (enrollments.data.length === 0) {
    return (
      <section
        aria-labelledby={portalTitleId}
        className="school-student-portal"
      >
        <h4 id={portalTitleId}>
          {viewer === "parent" ? "Espace parent" : "Mon espace élève"}
        </h4>
        <div className="student-portal-summary">
          <h5>{student.data.full_name}</h5>
          {student.data.school_number && (
            <p className="auth-hint">N° {student.data.school_number}</p>
          )}
        </div>
        <p className="auth-hint" role="status">
          Aucune inscription scolaire n’est encore associée à votre dossier.
          Contactez le secrétariat si cela vous semble incorrect.
        </p>
      </section>
    );
  }

  const enrollmentIds = enrollments.data.map(({ id }) => id);
  const academicYearIds = unique(
    enrollments.data.map(({ academic_year_id }) => academic_year_id),
  );
  const classIds = unique(enrollments.data.map(({ class_id }) => class_id));
  const [
    academicYearsResult,
    schoolClassesResult,
    attendanceResult,
    scoresResult,
  ] = await Promise.all([
    supabase
      .from("academic_years")
      .select("id, name")
      .eq("organization_id", organizationId)
      .in("id", academicYearIds),
    supabase
      .from("school_classes")
      .select("id, name, academic_year_id")
      .eq("organization_id", organizationId)
      .in("id", classIds),
    supabase
      .from("daily_attendance")
      .select("id, student_enrollment_id, school_date, status")
      .eq("organization_id", organizationId)
      .in("student_enrollment_id", enrollmentIds)
      .order("school_date", { ascending: false })
      .limit(100),
    supabase
      .from("school_assessment_scores")
      .select("id, student_enrollment_id, assessment_id, score")
      .eq("organization_id", organizationId)
      .in("student_enrollment_id", enrollmentIds)
      .order("created_at", { ascending: false })
      .limit(100),
  ]);

  if (
    academicYearsResult.error ||
    schoolClassesResult.error ||
    attendanceResult.error ||
    scoresResult.error
  ) {
    throw new Error("Impossible de charger vos présences et évaluations.");
  }

  const academicYears = academicYearsSchema.safeParse(academicYearsResult.data);
  const schoolClasses = schoolClassesSchema.safeParse(schoolClassesResult.data);
  const attendance = attendanceSchema.safeParse(attendanceResult.data);
  const scores = scoresSchema.safeParse(scoresResult.data);
  if (
    !academicYears.success ||
    !schoolClasses.success ||
    !attendance.success ||
    !scores.success
  ) {
    throw new Error("Les données du portail élève ont un format inattendu.");
  }

  const assessmentIds = unique(scores.data.map(({ assessment_id }) => assessment_id));
  let assessments: z.infer<typeof assessmentsSchema> = [];
  if (assessmentIds.length > 0) {
    const assessmentsResult = await supabase
      .from("school_assessments")
      .select(
        "id, academic_term_id, subject_id, title, assessment_date, max_score",
      )
      .eq("organization_id", organizationId)
      .in("id", assessmentIds);

    if (assessmentsResult.error) {
      throw new Error("Impossible de charger les détails de vos évaluations.");
    }

    const parsedAssessments = assessmentsSchema.safeParse(
      assessmentsResult.data,
    );
    if (!parsedAssessments.success) {
      throw new Error("Les évaluations ont un format inattendu.");
    }
    assessments = parsedAssessments.data;
  }

  const subjectIds = unique(assessments.map(({ subject_id }) => subject_id));
  const termIds = unique(
    assessments.map(({ academic_term_id }) => academic_term_id),
  );
  let subjects: z.infer<typeof subjectsSchema> = [];
  let terms: z.infer<typeof termsSchema> = [];

  if (subjectIds.length > 0) {
    const subjectsResult = await supabase
      .from("subjects")
      .select("id, name")
      .eq("organization_id", organizationId)
      .in("id", subjectIds);

    if (subjectsResult.error) {
      throw new Error("Impossible de charger les matières de vos évaluations.");
    }

    const parsedSubjects = subjectsSchema.safeParse(subjectsResult.data);
    if (!parsedSubjects.success) {
      throw new Error("Les matières ont un format inattendu.");
    }
    subjects = parsedSubjects.data;
  }

  if (termIds.length > 0) {
    const termsResult = await supabase
      .from("academic_terms")
      .select("id, name")
      .eq("organization_id", organizationId)
      .in("id", termIds);

    if (termsResult.error) {
      throw new Error("Impossible de charger les périodes de vos évaluations.");
    }

    const parsedTerms = termsSchema.safeParse(termsResult.data);
    if (!parsedTerms.success) {
      throw new Error("Les périodes ont un format inattendu.");
    }
    terms = parsedTerms.data;
  }

  const enrollmentsById = new Map(
    enrollments.data.map((enrollment) => [enrollment.id, enrollment]),
  );
  const yearsById = new Map(
    academicYears.data.map((academicYear) => [academicYear.id, academicYear]),
  );
  const classesById = new Map(
    schoolClasses.data.map((schoolClass) => [schoolClass.id, schoolClass]),
  );
  const assessmentsById = new Map(
    assessments.map((assessment) => [assessment.id, assessment]),
  );
  const subjectsById = new Map(subjects.map((subject) => [subject.id, subject]));
  const termsById = new Map(terms.map((term) => [term.id, term]));

  const gradeRecords = scores.data.map((score) => {
    const enrollment = enrollmentsById.get(score.student_enrollment_id);
    const assessment = assessmentsById.get(score.assessment_id);
    const subject = assessment
      ? subjectsById.get(assessment.subject_id)
      : undefined;
    const term = assessment
      ? termsById.get(assessment.academic_term_id)
      : undefined;
    const schoolClass = enrollment
      ? classesById.get(enrollment.class_id)
      : undefined;
    const academicYear = enrollment
      ? yearsById.get(enrollment.academic_year_id)
      : undefined;

    if (!enrollment || !assessment || !subject || !term || !schoolClass || !academicYear) {
      throw new Error("Une évaluation ne correspond pas à votre dossier élève.");
    }

    return {
      id: score.id,
      title: assessment.title,
      subject: subject.name,
      term: term.name,
      schoolClass: schoolClass.name,
      academicYear: academicYear.name,
      assessmentDate: assessment.assessment_date,
      score: score.score,
      maxScore: assessment.max_score,
    };
  });

  const attendanceRecords = attendance.data.map((record) => {
    const enrollment = enrollmentsById.get(record.student_enrollment_id);
    const schoolClass = enrollment
      ? classesById.get(enrollment.class_id)
      : undefined;
    const academicYear = enrollment
      ? yearsById.get(enrollment.academic_year_id)
      : undefined;

    if (!enrollment || !schoolClass || !academicYear) {
      throw new Error("Une présence ne correspond pas à votre dossier élève.");
    }

    return {
      ...record,
      schoolClass: schoolClass.name,
      academicYear: academicYear.name,
    };
  });

  return (
    <section
      aria-labelledby={portalTitleId}
      className="school-student-portal"
    >
      <h4 id={portalTitleId}>
        {viewer === "parent" ? "Espace parent" : "Mon espace élève"}
      </h4>
      <div className="student-portal-summary">
        <h5>{student.data.full_name}</h5>
        {student.data.school_number && (
          <p className="auth-hint">N° {student.data.school_number}</p>
        )}
      </div>

      <section aria-labelledby={enrollmentsTitleId}>
        <h5 id={enrollmentsTitleId}>
          {viewer === "parent" ? "Inscriptions de l’enfant" : "Mes inscriptions"}
        </h5>
        <ul className="student-portal-record-list">
          {enrollments.data.map((enrollment) => {
            const schoolClass = classesById.get(enrollment.class_id);
            const academicYear = yearsById.get(enrollment.academic_year_id);
            if (!schoolClass || !academicYear) {
              throw new Error("Une inscription ne correspond pas à votre dossier.");
            }

            return (
              <li key={enrollment.id}>
                <strong>{schoolClass.name}</strong>
                <span>{academicYear.name}</span>
                <span>{enrollmentStatusLabels[enrollment.status]}</span>
              </li>
            );
          })}
        </ul>
      </section>

      <div className="student-portal-columns">
        <section aria-labelledby={gradesTitleId}>
          <h5 id={gradesTitleId}>
            {viewer === "parent" ? "Notes de l’enfant" : "Mes notes"}
          </h5>
          {gradeRecords.length === 0 ? (
            <p className="auth-hint" role="status">
              Aucune note n’est encore enregistrée pour vos inscriptions.
            </p>
          ) : (
            <ul className="student-portal-record-list">
              {gradeRecords.map((record) => (
                <li key={record.id}>
                  <strong>{record.subject}</strong>
                  <span>{record.title}</span>
                  <small>
                    {record.term} · {record.schoolClass} ·{" "}
                    {record.academicYear} ·{" "}
                    {formatSchoolDate(record.assessmentDate)}
                  </small>
                  <span>
                    {formatScore(record.score)} / {formatScore(record.maxScore)}
                  </span>
                </li>
              ))}
            </ul>
          )}
        </section>

        <section aria-labelledby={attendanceTitleId}>
          <h5 id={attendanceTitleId}>
            {viewer === "parent" ? "Présences de l’enfant" : "Mes présences"}
          </h5>
          {attendanceRecords.length === 0 ? (
            <p className="auth-hint" role="status">
              Aucune présence n’est encore enregistrée pour vos inscriptions.
            </p>
          ) : (
            <ul className="student-portal-record-list">
              {attendanceRecords.map((record) => (
                <li key={record.id}>
                  <strong>{attendanceStatusLabels[record.status]}</strong>
                  <small>
                    {record.schoolClass} · {record.academicYear} ·{" "}
                    {formatSchoolDate(record.school_date)}
                  </small>
                </li>
              ))}
            </ul>
          )}
        </section>
      </div>

      {(enrollments.data.length === 100 ||
        gradeRecords.length === 100 ||
        attendanceRecords.length === 100) && (
        <p className="auth-hint" role="status">
          L’affichage est limité aux 100 enregistrements les plus récents par
          rubrique.
        </p>
      )}
      <p className="auth-hint">
        Les notes sont affichées telles qu’elles ont été enregistrées. Aucune
        moyenne ni aucun bulletin n’est calculé.
      </p>
    </section>
  );
}

export async function SchoolParentPortal({
  organizationId,
}: {
  organizationId: string;
}) {
  const supabase = await createServerComponentClient();
  const { data, error } = await supabase
    .from("parent_student_links")
    .select("student_id")
    .eq("organization_id", organizationId)
    .order("linked_at", { ascending: false })
    .limit(100);

  if (error) {
    throw new Error("Impossible de charger les enfants associés à ce compte.");
  }

  const links = parentLinksSchema.safeParse(data);
  if (!links.success) {
    throw new Error("Les liens parent-enfant ont un format inattendu.");
  }
  if (links.data.length === 0) {
    return (
      <StudentPortalNotice organizationId={organizationId} viewer="parent">
        Aucun enfant n’est encore relié à ce compte. Contactez l’administration
        de votre établissement.
      </StudentPortalNotice>
    );
  }

  return (
    <section
      aria-label="Suivi des enfants associés"
      className="school-parent-portal"
    >
      {links.data.map(({ student_id }) => (
        <SchoolStudentPortal
          key={student_id}
          linkedStudentId={student_id}
          organizationId={organizationId}
          viewer="parent"
        />
      ))}
      {links.data.length === 100 && (
        <p className="auth-hint" role="status">
          L’affichage est limité à 100 enfants associés.
        </p>
      )}
    </section>
  );
}
