"use client";

import { useActionState, useMemo, useState } from "react";
import {
  createAcademicYear,
  createSchoolClass,
  createStudentEnrollment,
  linkParentToStudent,
  linkStudentAccount,
  unlinkParentFromStudent,
  updateStudentEnrollmentStatus,
} from "@/app/auth-actions";
import {
  SchoolFormMessage as FormMessage,
  SchoolFormSubmitButton as FormSubmitButton,
} from "./school-form-controls";

type AcademicYear = {
  id: string;
  name: string;
  starts_on: string;
  ends_on: string;
};

type SchoolClass = {
  id: string;
  academic_year_id: string;
  level_id: string | null;
  name: string;
};

export type SchoolLevel = {
  id: string;
  name: string;
  stage: "primary" | "secondary";
  sort_order: number;
  catalog_code: string | null;
};

export type SchoolCycle =
  | "primary"
  | "secondary_first"
  | "secondary_second";

export type SchoolLevelCatalog = {
  code: string;
  stage: "primary" | "secondary";
  cycle: SchoolCycle;
  track: "general" | "technical";
  grade_code: string;
  grade_label: string;
  series_code: string | null;
  series_label: string | null;
  label: string;
  sort_order: number;
};

const schoolCycleLabels: Record<SchoolCycle, string> = {
  primary: "Primaire",
  secondary_first: "Secondaire — premier cycle",
  secondary_second: "Secondaire — second cycle",
};

function isSchoolCycle(value: string): value is SchoolCycle {
  return (
    value === "primary" ||
    value === "secondary_first" ||
    value === "secondary_second"
  );
}

type Student = {
  id: string;
  full_name: string;
  school_number: string | null;
};

type ParentAccountCandidate = {
  user_id: string;
  display_name: string;
  email: string;
};

type ParentStudentLink = {
  parent_user_id: string;
  student_id: string;
  parent_display_name: string;
  parent_email: string | null;
  student_name: string;
  school_number: string | null;
};

type StudentEnrollment = {
  id: string;
  student_id: string;
  academic_year_id: string;
  class_id: string;
  status: "enrolled" | "completed" | "withdrawn";
};

type StudentAccountCandidate = {
  user_id: string;
  display_name: string;
  email: string;
};

const enrollmentStatusLabels = {
  enrolled: "Inscrit",
  completed: "Terminé",
  withdrawn: "Retiré",
} as const;

function AcademicYearForm({ organizationId }: { organizationId: string }) {
  const [state, formAction] = useActionState(createAcademicYear, {});

  return (
    <form action={formAction} className="school-form">
      <h5>Ajouter une année scolaire</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`year-name-${organizationId}`}>Nom</label>
      <input
        autoComplete="off"
        id={`year-name-${organizationId}`}
        maxLength={32}
        name="name"
        placeholder="2026-2027"
        required
      />
      <label htmlFor={`year-start-${organizationId}`}>Date de début</label>
      <input
        id={`year-start-${organizationId}`}
        name="startsOn"
        required
        type="date"
      />
      <label htmlFor={`year-end-${organizationId}`}>Date de fin</label>
      <input
        id={`year-end-${organizationId}`}
        name="endsOn"
        required
        type="date"
      />
      <FormMessage state={state} />
      <FormSubmitButton pendingLabel="Création…">
        Créer l’année
      </FormSubmitButton>
    </form>
  );
}

function SchoolClassForm({
  academicYears,
  catalogLevels,
  organizationId,
  selectedYearId,
  onYearChange,
}: {
  academicYears: AcademicYear[];
  catalogLevels: SchoolLevelCatalog[];
  organizationId: string;
  selectedYearId: string;
  onYearChange: (yearId: string) => void;
}) {
  const [state, formAction] = useActionState(createSchoolClass, {});
  const [selectedCycle, setSelectedCycle] = useState<SchoolCycle>(
    catalogLevels[0]?.cycle ?? "primary",
  );
  const cycles = [...new Set(catalogLevels.map((level) => level.cycle))];
  const levelsForCycle = catalogLevels.filter(
    (level) => level.cycle === selectedCycle,
  );
  const grades = [
    ...new Map(
      levelsForCycle.map((level) => [
        level.grade_code,
        { code: level.grade_code, label: level.grade_label },
      ]),
    ).values(),
  ];
  const [selectedGradeCode, setSelectedGradeCode] = useState(
    catalogLevels[0]?.grade_code ?? "",
  );
  const gradeCode = grades.some(({ code }) => code === selectedGradeCode)
    ? selectedGradeCode
    : (grades[0]?.code ?? "");
  const levelsForGrade = levelsForCycle.filter(
    (level) => level.grade_code === gradeCode,
  );
  const [selectedLevelCode, setSelectedLevelCode] = useState(
    levelsForGrade[0]?.code ?? "",
  );
  const levelCode = levelsForGrade.some(
    (level) => level.code === selectedLevelCode,
  )
    ? selectedLevelCode
    : (levelsForGrade[0]?.code ?? "");
  const isDisabled = academicYears.length === 0 || catalogLevels.length === 0;

  return (
    <form action={formAction} className="school-form">
      <h5>Ajouter une classe</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`class-year-${organizationId}`}>Année scolaire</label>
      <select
        disabled={academicYears.length === 0}
        id={`class-year-${organizationId}`}
        name="academicYearId"
        onChange={(event) => onYearChange(event.target.value)}
        required
        value={selectedYearId}
      >
        {academicYears.map((year) => (
          <option key={year.id} value={year.id}>
            {year.name}
          </option>
        ))}
      </select>
      <label htmlFor={`class-cycle-${organizationId}`}>Cycle</label>
      <select
        disabled={isDisabled}
        id={`class-cycle-${organizationId}`}
        onChange={(event) => {
          if (isSchoolCycle(event.target.value)) {
            setSelectedCycle(event.target.value);
          }
        }}
        value={selectedCycle}
      >
        {cycles.map((cycle) => (
          <option key={cycle} value={cycle}>
            {schoolCycleLabels[cycle]}
          </option>
        ))}
      </select>
      <label htmlFor={`class-grade-${organizationId}`}>
        Classe / niveau
      </label>
      <select
        disabled={isDisabled}
        id={`class-grade-${organizationId}`}
        onChange={(event) => setSelectedGradeCode(event.target.value)}
        value={gradeCode}
      >
        {grades.map((grade) => (
          <option key={grade.code} value={grade.code}>
            {grade.label}
          </option>
        ))}
      </select>
      {levelsForGrade.length > 1 ? (
        <>
          <label htmlFor={`class-series-${organizationId}`}>
            Série
          </label>
          <select
            disabled={isDisabled}
            id={`class-series-${organizationId}`}
            name="levelCatalogCode"
            onChange={(event) => setSelectedLevelCode(event.target.value)}
            required
            value={levelCode}
          >
            {levelsForGrade.map((level) => (
              <option key={level.code} value={level.code}>
                {level.series_label ?? level.label}
              </option>
            ))}
          </select>
        </>
      ) : (
        <input name="levelCatalogCode" type="hidden" value={levelCode} />
      )}
      <label htmlFor={`class-section-${organizationId}`}>
        Section / groupe{" "}
        <span className="school-field-optional">(facultatif)</span>
      </label>
      <input
        autoComplete="off"
        disabled={isDisabled}
        id={`class-section-${organizationId}`}
        maxLength={5}
        name="section"
        pattern="[A-Za-z0-9]{1,5}"
        placeholder="A ou 1"
      />
      {academicYears.length === 0 && (
        <p className="auth-hint">Créez d’abord une année scolaire.</p>
      )}
      {catalogLevels.length === 0 && (
        <p className="auth-hint">
          Le référentiel national des classes n’est pas disponible.
        </p>
      )}
      <FormMessage state={state} />
      <FormSubmitButton
        disabled={isDisabled}
        pendingLabel="Création…"
      >
        Ajouter la classe
      </FormSubmitButton>
    </form>
  );
}

function StudentEnrollmentForm({
  classes,
  organizationId,
  selectedYearId,
  selectedClassId,
  onClassChange,
}: {
  classes: SchoolClass[];
  organizationId: string;
  selectedYearId: string;
  selectedClassId: string;
  onClassChange: (classId: string) => void;
}) {
  const [state, formAction] = useActionState(createStudentEnrollment, {});

  return (
    <form action={formAction} className="school-form">
      <h5>Inscrire un élève</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <input name="academicYearId" type="hidden" value={selectedYearId} />
      <label htmlFor={`student-name-${organizationId}`}>Nom complet</label>
      <input
        autoComplete="name"
        disabled={classes.length === 0}
        id={`student-name-${organizationId}`}
        maxLength={160}
        name="fullName"
        required
      />
      <label htmlFor={`student-number-${organizationId}`}>
        Numéro scolaire <span className="school-field-optional">(facultatif)</span>
      </label>
      <input
        autoComplete="off"
        disabled={classes.length === 0}
        id={`student-number-${organizationId}`}
        maxLength={32}
        name="schoolNumber"
      />
      <label htmlFor={`student-class-${organizationId}`}>Classe</label>
      <select
        disabled={classes.length === 0}
        id={`student-class-${organizationId}`}
        name="classId"
        onChange={(event) => onClassChange(event.target.value)}
        required
        value={selectedClassId}
      >
        {classes.map((schoolClass) => (
          <option key={schoolClass.id} value={schoolClass.id}>
            {schoolClass.name}
          </option>
        ))}
      </select>
      {classes.length === 0 && (
        <p className="auth-hint">Créez une classe pour cette année scolaire.</p>
      )}
      <FormMessage state={state} />
      <FormSubmitButton pendingLabel="Inscription…">
        Inscrire l’élève
      </FormSubmitButton>
    </form>
  );
}

function EnrollmentStatusForm({
  enrollments,
  classesById,
  organizationId,
  studentsById,
}: {
  enrollments: StudentEnrollment[];
  classesById: Map<string, SchoolClass>;
  organizationId: string;
  studentsById: Map<string, Student>;
}) {
  const [state, formAction] = useActionState(
    updateStudentEnrollmentStatus,
    {},
  );
  const [selectedEnrollmentId, setSelectedEnrollmentId] = useState(
    enrollments[0]?.id ?? "",
  );
  const enrollmentId = enrollments.some(
    (enrollment) => enrollment.id === selectedEnrollmentId,
  )
    ? selectedEnrollmentId
    : (enrollments[0]?.id ?? "");
  const selectedEnrollment = enrollments.find(
    (enrollment) => enrollment.id === enrollmentId,
  );
  const [statusSelection, setStatusSelection] = useState<{
    enrollmentId: string;
    status: StudentEnrollment["status"];
  } | null>(null);
  const status =
    statusSelection?.enrollmentId === enrollmentId
      ? statusSelection.status
      : (selectedEnrollment?.status ?? "enrolled");

  return (
    <form action={formAction} className="school-status-form">
      <h5>Mettre à jour un statut</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`enrollment-${organizationId}`}>Élève inscrit</label>
      <select
        disabled={enrollments.length === 0}
        id={`enrollment-${organizationId}`}
        name="enrollmentId"
        onChange={(event) => setSelectedEnrollmentId(event.target.value)}
        required
        value={enrollmentId}
      >
        {enrollments.map((enrollment) => {
          const student = studentsById.get(enrollment.student_id);
          const schoolClass = classesById.get(enrollment.class_id);

          return (
            <option key={enrollment.id} value={enrollment.id}>
              {student?.full_name ?? "Élève"} · {schoolClass?.name ?? "Classe"}
            </option>
          );
        })}
      </select>
      <label htmlFor={`enrollment-status-${organizationId}`}>Statut</label>
      <select
        disabled={enrollments.length === 0}
        id={`enrollment-status-${organizationId}`}
        name="status"
        onChange={(event) => {
          const value = event.target.value;
          if (
            value === "enrolled" ||
            value === "completed" ||
            value === "withdrawn"
          ) {
            setStatusSelection({ enrollmentId, status: value });
          }
        }}
        value={status}
      >
        {Object.entries(enrollmentStatusLabels).map(([value, label]) => (
          <option key={value} value={value}>
            {label}
          </option>
        ))}
      </select>
      <FormMessage state={state} />
      <FormSubmitButton pendingLabel="Mise à jour…">
        Mettre à jour
      </FormSubmitButton>
    </form>
  );
}

function StudentAccountLinkForm({
  accounts,
  linkedStudentIds,
  organizationId,
  students,
}: {
  accounts: StudentAccountCandidate[];
  linkedStudentIds: string[];
  organizationId: string;
  students: Student[];
}) {
  const [state, formAction] = useActionState(linkStudentAccount, {});
  const linkedStudentIdSet = new Set(linkedStudentIds);
  const unlinkedStudents = students.filter(
    (student) => !linkedStudentIdSet.has(student.id),
  );
  const disabled = unlinkedStudents.length === 0 || accounts.length === 0;

  return (
    <form action={formAction} className="school-form">
      <h5>Relier un compte élève</h5>
      <p className="auth-hint">
        Seuls les comptes élèves actifs et confirmés sont proposés. Le portail
        donne accès aux notes et présences de la fiche reliée.
      </p>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`student-link-record-${organizationId}`}>
        Fiche élève
      </label>
      <select
        defaultValue=""
        disabled={unlinkedStudents.length === 0}
        id={`student-link-record-${organizationId}`}
        name="studentId"
        required
      >
        <option disabled value="">
          Choisir une fiche non reliée
        </option>
        {unlinkedStudents.map((student) => (
          <option key={student.id} value={student.id}>
            {student.full_name}
            {student.school_number ? ` · N° ${student.school_number}` : ""}
          </option>
        ))}
      </select>
      <label htmlFor={`student-link-account-${organizationId}`}>
        Compte élève
      </label>
      <select
        defaultValue=""
        disabled={accounts.length === 0}
        id={`student-link-account-${organizationId}`}
        name="userId"
        required
      >
        <option disabled value="">
          Choisir un compte élève actif
        </option>
        {accounts.map((account) => (
          <option key={account.user_id} value={account.user_id}>
            {account.display_name} · {account.email}
          </option>
        ))}
      </select>
      {unlinkedStudents.length === 0 && (
        <p className="auth-hint" role="status">
          Aucune fiche élève non reliée n’est disponible.
        </p>
      )}
      {accounts.length === 0 && (
        <p className="auth-hint" role="status">
          Aucun compte élève actif et confirmé n’est disponible. Invitez
          d’abord l’élève et attendez qu’il accepte l’invitation.
        </p>
      )}
      <FormMessage state={state} />
      <FormSubmitButton disabled={disabled} pendingLabel="Association…">
        Relier le compte
      </FormSubmitButton>
    </form>
  );
}

function ParentStudentLinkManager({
  accounts,
  links,
  organizationId,
  students,
}: {
  accounts: ParentAccountCandidate[];
  links: ParentStudentLink[];
  organizationId: string;
  students: Student[];
}) {
  const [state, formAction] = useActionState(linkParentToStudent, {});
  const [unlinkState, unlinkAction] = useActionState(unlinkParentFromStudent, {});
  const disabled = accounts.length === 0 || students.length === 0;

  return (
    <section
      aria-labelledby={`parent-links-title-${organizationId}`}
      className="parent-link-manager"
    >
      <h5 id={`parent-links-title-${organizationId}`}>Accès des parents</h5>
      <p className="auth-hint">
        Un parent relié peut consulter en lecture seule les inscriptions,
        présences et notes enregistrées de l’enfant. Les relations sont
        vérifiées dans la base de données.
      </p>
      <form action={formAction} className="school-form">
        <input name="organizationId" type="hidden" value={organizationId} />
        <label htmlFor={`parent-student-${organizationId}`}>Élève</label>
        <select
          defaultValue=""
          disabled={students.length === 0}
          id={`parent-student-${organizationId}`}
          name="studentId"
          required
        >
          <option disabled value="">
            Choisir un élève
          </option>
          {students.map((student) => (
            <option key={student.id} value={student.id}>
              {student.full_name}
              {student.school_number ? ` · N° ${student.school_number}` : ""}
            </option>
          ))}
        </select>
        <label htmlFor={`parent-account-${organizationId}`}>Compte parent</label>
        <select
          defaultValue=""
          disabled={accounts.length === 0}
          id={`parent-account-${organizationId}`}
          name="parentUserId"
          required
        >
          <option disabled value="">
            Choisir un compte parent confirmé
          </option>
          {accounts.map((account) => (
            <option key={account.user_id} value={account.user_id}>
              {account.display_name} · {account.email}
            </option>
          ))}
        </select>
        {!accounts.length && (
          <p className="auth-hint" role="status">
            Aucun compte parent actif et confirmé n’est disponible. Invitez
            d’abord le parent et attendez qu’il accepte.
          </p>
        )}
        {state.error && <FormMessage state={state} />}
        {state.success && <FormMessage state={state} />}
        <FormSubmitButton disabled={disabled} pendingLabel="Association…">
          Relier le parent
        </FormSubmitButton>
      </form>

      <div>
        <h6>Liens actifs</h6>
        {links.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucun parent n’est encore relié à un élève.
          </p>
        ) : (
          <ul className="parent-link-list">
            {links.map((link) => (
              <li key={`${link.parent_user_id}-${link.student_id}`}>
                <div>
                  <strong>{link.student_name}</strong>
                  <span>
                    {link.parent_display_name}
                    {link.parent_email ? ` · ${link.parent_email}` : ""}
                  </span>
                </div>
                <form action={unlinkAction}>
                  <input
                    name="organizationId"
                    type="hidden"
                    value={organizationId}
                  />
                  <input
                    name="studentId"
                    type="hidden"
                    value={link.student_id}
                  />
                  <input
                    name="parentUserId"
                    type="hidden"
                    value={link.parent_user_id}
                  />
                  <FormSubmitButton pendingLabel="Retrait…">
                    Retirer le lien
                  </FormSubmitButton>
                </form>
              </li>
            ))}
          </ul>
        )}
        {unlinkState.error && <FormMessage state={unlinkState} />}
        {unlinkState.success && <FormMessage state={unlinkState} />}
      </div>
    </section>
  );
}

export function SchoolDirectoryManager({
  academicYears,
  classes,
  catalogLevels,
  canManageEnrollment,
  canManageStructure,
  enrollments,
  linkedStudentIds,
  levels,
  organizationId,
  parentAccounts,
  parentLinks,
  unlinkedStudentAccounts,
  students,
  truncated,
}: {
  academicYears: AcademicYear[];
  classes: SchoolClass[];
  catalogLevels: SchoolLevelCatalog[];
  canManageEnrollment: boolean;
  canManageStructure: boolean;
  enrollments: StudentEnrollment[];
  linkedStudentIds: string[];
  levels: SchoolLevel[];
  organizationId: string;
  parentAccounts: ParentAccountCandidate[];
  parentLinks: ParentStudentLink[];
  unlinkedStudentAccounts: StudentAccountCandidate[];
  students: Student[];
  truncated: boolean;
}) {
  const [selectedYearId, setSelectedYearId] = useState(
    academicYears[0]?.id ?? "",
  );
  const yearId = academicYears.some((year) => year.id === selectedYearId)
    ? selectedYearId
    : (academicYears[0]?.id ?? "");
  const classesForYear = useMemo(
    () => classes.filter((schoolClass) => schoolClass.academic_year_id === yearId),
    [classes, yearId],
  );
  const enrollmentsForYear = useMemo(
    () =>
      enrollments.filter(
        (enrollment) => enrollment.academic_year_id === yearId,
      ),
    [enrollments, yearId],
  );
  const [selectedClassId, setSelectedClassId] = useState(
    classesForYear[0]?.id ?? "",
  );
  const classId = classesForYear.some(
    (schoolClass) => schoolClass.id === selectedClassId,
  )
    ? selectedClassId
    : (classesForYear[0]?.id ?? "");
  const studentsById = useMemo(
    () => new Map(students.map((student) => [student.id, student])),
    [students],
  );
  const linkedStudentIdSet = useMemo(
    () => new Set(linkedStudentIds),
    [linkedStudentIds],
  );
  const classesById = useMemo(
    () => new Map(classes.map((schoolClass) => [schoolClass.id, schoolClass])),
    [classes],
  );
  const levelsById = useMemo(
    () => new Map(levels.map((level) => [level.id, level])),
    [levels],
  );

  return (
    <section
      aria-labelledby={`school-directory-title-${organizationId}`}
      className="school-directory"
    >
      <h4 id={`school-directory-title-${organizationId}`}>
        {canManageEnrollment ? "Classes et élèves" : "Structure des classes"}
      </h4>
      <div className="school-directory-forms">
        {canManageStructure && (
          <>
            <AcademicYearForm organizationId={organizationId} />
            <SchoolClassForm
              academicYears={academicYears}
              catalogLevels={catalogLevels}
              onYearChange={setSelectedYearId}
              organizationId={organizationId}
              selectedYearId={yearId}
            />
          </>
        )}
        {canManageEnrollment && (
          <>
            <StudentEnrollmentForm
              classes={classesForYear}
              onClassChange={setSelectedClassId}
              organizationId={organizationId}
              selectedClassId={classId}
              selectedYearId={yearId}
            />
            <EnrollmentStatusForm
              classesById={classesById}
              enrollments={enrollmentsForYear}
              organizationId={organizationId}
              studentsById={studentsById}
            />
            <StudentAccountLinkForm
              accounts={unlinkedStudentAccounts}
              linkedStudentIds={linkedStudentIds}
              organizationId={organizationId}
              students={students}
            />
            <ParentStudentLinkManager
              accounts={parentAccounts}
              links={parentLinks}
              organizationId={organizationId}
              students={students}
            />
          </>
        )}
      </div>

      {canManageEnrollment && (
        <div className="school-roster">
          <div className="school-roster-heading">
            <div>
              <h5>Inscrits par classe</h5>
              <p className="auth-hint">
                Les comptes élèves doivent être reliés explicitement à leur
                fiche pour accéder au portail.
              </p>
            </div>
            <label htmlFor={`roster-year-${organizationId}`}>
              Année scolaire
            </label>
            <select
              disabled={academicYears.length === 0}
              id={`roster-year-${organizationId}`}
              onChange={(event) => setSelectedYearId(event.target.value)}
              value={yearId}
            >
              {academicYears.map((year) => (
                <option key={year.id} value={year.id}>
                  {year.name}
                </option>
              ))}
            </select>
          </div>

          {academicYears.length === 0 ? (
            <p className="auth-hint">
              Créez une année scolaire pour commencer l’annuaire.
            </p>
          ) : classesForYear.length === 0 ? (
            <p className="auth-hint">
              Aucune classe pour cette année scolaire.
            </p>
          ) : (
            <div className="school-class-list">
              {classesForYear.map((schoolClass) => {
                const classEnrollments = enrollmentsForYear.filter(
                  (enrollment) => enrollment.class_id === schoolClass.id,
                );

                return (
                  <section
                    aria-labelledby={`school-class-${schoolClass.id}`}
                    className="school-class-card"
                    key={schoolClass.id}
                  >
                    <h6 id={`school-class-${schoolClass.id}`}>
                      {schoolClass.name}
                    </h6>
                    {schoolClass.level_id && (
                      <p className="auth-hint">
                        {levelsById.get(schoolClass.level_id)?.name ??
                          "Niveau scolaire"}
                      </p>
                    )}
                    {classEnrollments.length === 0 ? (
                      <p className="auth-hint">Aucun élève inscrit.</p>
                    ) : (
                      <ul>
                        {classEnrollments.map((enrollment) => {
                          const student = studentsById.get(
                            enrollment.student_id,
                          );

                          return (
                            <li key={enrollment.id}>
                              <span>
                                <strong>{student?.full_name ?? "Élève"}</strong>
                                {student?.school_number && (
                                  <span className="school-number">
                                    N° {student.school_number}
                                  </span>
                                )}
                                {linkedStudentIdSet.has(
                                  enrollment.student_id,
                                ) && (
                                  <span className="school-enrollment-status">
                                    Portail relié
                                  </span>
                                )}
                              </span>
                              <span className="school-enrollment-status">
                                {enrollmentStatusLabels[enrollment.status]}
                              </span>
                            </li>
                          );
                        })}
                      </ul>
                    )}
                  </section>
                );
              })}
            </div>
          )}
        </div>
      )}
      {truncated && (
        <p className="auth-hint" role="status">
          L’affichage est limité aux premiers résultats. Un filtre ou une
          pagination sera nécessaire si l’établissement dépasse cette limite.
        </p>
      )}
    </section>
  );
}
