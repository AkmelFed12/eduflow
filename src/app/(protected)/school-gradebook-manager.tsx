"use client";

import { useActionState, useState } from "react";
import { useFormStatus } from "react-dom";
import {
  assignTeacherToSchoolSubject,
  createSchoolAssessment,
  removeTeacherFromSchoolSubject,
  recordSchoolAssessmentScores,
  type AuthFormState,
} from "@/app/auth-actions";

type GradebookRole = "director" | "academic_coordinator" | "teacher";

type GradebookContext = {
  academic_term_id: string;
  term_name: string;
  academic_year_id: string;
  academic_year_name: string;
  class_id: string;
  class_name: string;
  subject_id: string;
  subject_name: string;
};

type Assessment = {
  assessment_id: string;
  academic_year_id: string;
  academic_year_name: string;
  academic_term_id: string;
  term_name: string;
  class_id: string;
  class_name: string;
  subject_id: string;
  subject_name: string;
  title: string;
  assessment_date: string;
  max_score: number;
  student_count: number;
  graded_count: number;
};

type AssessmentRosterEntry = {
  enrollment_id: string;
  student_name: string;
  score: number | null;
};

type AssignableTeacher = {
  user_id: string;
  display_name: string;
};

type SubjectTeacherAssignment = {
  assignment_id: string;
  academic_year_id: string;
  academic_year_name: string;
  class_id: string;
  class_name: string;
  subject_id: string;
  subject_name: string;
  teacher_user_id: string;
  teacher_name: string;
};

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

function CreateAssessmentForm({
  contexts,
  organizationId,
  role,
}: {
  contexts: GradebookContext[];
  organizationId: string;
  role: GradebookRole;
}) {
  const [state, formAction] = useActionState(createSchoolAssessment, {});

  return (
    <form action={formAction} className="gradebook-create-form">
      <h5>Créer une évaluation</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`gradebook-context-${organizationId}`}>
        Période, classe et matière
      </label>
      <select
        defaultValue=""
        disabled={contexts.length === 0}
        id={`gradebook-context-${organizationId}`}
        name="context"
        required
      >
        <option disabled value="">
          Choisir un contexte pédagogique
        </option>
        {contexts.map((context) => (
          <option
            key={`${context.academic_term_id}-${context.class_id}-${context.subject_id}`}
            value={`${context.academic_term_id}|${context.class_id}|${context.subject_id}`}
          >
            {context.class_name} · {context.subject_name} ·{" "}
            {context.term_name} {context.academic_year_name}
          </option>
        ))}
      </select>
      <label htmlFor={`gradebook-title-${organizationId}`}>Intitulé</label>
      <input
        autoComplete="off"
        id={`gradebook-title-${organizationId}`}
        maxLength={120}
        name="title"
        required
      />
      <label htmlFor={`gradebook-date-${organizationId}`}>
        Date de l’évaluation
      </label>
      <input
        id={`gradebook-date-${organizationId}`}
        name="assessmentDate"
        required
        type="date"
      />
      <label htmlFor={`gradebook-max-score-${organizationId}`}>
        Note maximale
      </label>
      <input
        id={`gradebook-max-score-${organizationId}`}
        max="1000"
        min="0.01"
        name="maxScore"
        required
        step="0.01"
        type="number"
      />
      <p className="auth-hint">
        La note maximale est définie pour chaque évaluation. Les règles de
        calcul des moyennes seront précisées dans une phase ultérieure.
      </p>
      <FormMessage state={state} />
      <SubmitButton
        disabled={contexts.length === 0}
        pendingLabel="Création…"
      >
        Créer l’évaluation
      </SubmitButton>
      {contexts.length === 0 && (
        <p className="auth-hint" role="status">
          {role === "teacher"
            ? "Aucune classe avec période et matière ne vous est affectée. Contactez le Responsable pédagogique."
            : "Ajoutez une période scolaire, une classe et au moins une matière avant de créer une évaluation."}
        </p>
      )}
    </form>
  );
}

function RemoveSubjectTeacherAssignmentForm({
  assignment,
  organizationId,
}: {
  assignment: SubjectTeacherAssignment;
  organizationId: string;
}) {
  const [state, formAction] = useActionState(
    removeTeacherFromSchoolSubject,
    {},
  );

  return (
    <form action={formAction} className="gradebook-assignment-remove">
      <input name="organizationId" type="hidden" value={organizationId} />
      <input
        name="assignmentId"
        type="hidden"
        value={assignment.assignment_id}
      />
      <SubmitButton pendingLabel="Révocation…">Révoquer</SubmitButton>
      <FormMessage state={state} />
    </form>
  );
}

function SubjectTeacherAssignmentManager({
  assignments,
  contexts,
  organizationId,
  teachers,
}: {
  assignments: SubjectTeacherAssignment[];
  contexts: GradebookContext[];
  organizationId: string;
  teachers: AssignableTeacher[];
}) {
  const [state, formAction] = useActionState(
    assignTeacherToSchoolSubject,
    {},
  );
  const subjectsByClass = [
    ...new Map(
      contexts.map((context) => [
        `${context.academic_year_id}|${context.class_id}|${context.subject_id}`,
        context,
      ]),
    ).values(),
  ];

  return (
    <section
      aria-labelledby={`gradebook-assignment-title-${organizationId}`}
      className="gradebook-assignment-manager"
    >
      <h5 id={`gradebook-assignment-title-${organizationId}`}>
        Affecter les enseignants par matière
      </h5>
      <form action={formAction} className="gradebook-assignment-form">
        <input name="organizationId" type="hidden" value={organizationId} />
        <label htmlFor={`gradebook-assignment-subject-${organizationId}`}>
          Classe et matière
        </label>
        <select
          defaultValue=""
          disabled={subjectsByClass.length === 0}
          id={`gradebook-assignment-subject-${organizationId}`}
          name="context"
          required
        >
          <option disabled value="">
            Choisir une classe et une matière
          </option>
          {subjectsByClass.map((context) => (
            <option
              key={`${context.academic_year_id}-${context.class_id}-${context.subject_id}`}
              value={`${context.class_id}|${context.subject_id}`}
            >
              {context.class_name} · {context.subject_name} ·{" "}
              {context.academic_year_name}
            </option>
          ))}
        </select>
        <label htmlFor={`gradebook-assignment-teacher-${organizationId}`}>
          Enseignant
        </label>
        <select
          disabled={teachers.length === 0}
          id={`gradebook-assignment-teacher-${organizationId}`}
          name="teacherUserId"
          required
        >
          {teachers.map((teacher) => (
            <option key={teacher.user_id} value={teacher.user_id}>
              {teacher.display_name}
            </option>
          ))}
        </select>
        <FormMessage state={state} />
        {(subjectsByClass.length === 0 || teachers.length === 0) && (
          <p className="auth-hint" role="status">
            {subjectsByClass.length === 0
              ? "Créez une classe et associez-lui une matière avant de répartir les enseignants."
              : "Aucun enseignant actif n’est disponible pour cet établissement."}
          </p>
        )}
        <SubmitButton
          disabled={subjectsByClass.length === 0 || teachers.length === 0}
          pendingLabel="Affectation…"
        >
          Affecter
        </SubmitButton>
      </form>
      <ul className="gradebook-assignment-list">
        {assignments.length === 0 ? (
          <li className="auth-hint">Aucune affectation par matière.</li>
        ) : (
          assignments.map((assignment) => (
            <li key={assignment.assignment_id}>
              <span>
                <strong>{assignment.teacher_name}</strong>
                <small>
                  {assignment.class_name} · {assignment.subject_name} ·{" "}
                  {assignment.academic_year_name}
                </small>
              </span>
              <RemoveSubjectTeacherAssignmentForm
                assignment={assignment}
                organizationId={organizationId}
              />
            </li>
          ))
        )}
      </ul>
    </section>
  );
}

function AssessmentScoresForm({
  assessment,
  organizationId,
  roster,
}: {
  assessment: Assessment;
  organizationId: string;
  roster: AssessmentRosterEntry[];
}) {
  const [state, formAction] = useActionState(recordSchoolAssessmentScores, {});
  const [scores, setScores] = useState<Record<string, string>>(() =>
    Object.fromEntries(
      roster.map((entry) => [
        entry.enrollment_id,
        entry.score === null ? "" : String(entry.score),
      ]),
    ),
  );
  const records = roster.map((entry) => ({
    enrollmentId: entry.enrollment_id,
    score: scores[entry.enrollment_id]?.trim() || null,
  }));
  const recordedCount = records.filter((record) => record.score !== null).length;

  return (
    <form
      action={formAction}
      className="gradebook-scores-form"
    >
      <input name="organizationId" type="hidden" value={organizationId} />
      <input
        name="assessmentId"
        type="hidden"
        value={assessment.assessment_id}
      />
      <input name="records" type="hidden" value={JSON.stringify(records)} />
      <fieldset className="gradebook-records">
        <legend>
          Notes des élèves, sur {assessment.max_score}
        </legend>
        {roster.map((entry) => {
          const inputId = `gradebook-score-${organizationId}-${assessment.assessment_id}-${entry.enrollment_id}`;

          return (
            <div className="gradebook-record" key={entry.enrollment_id}>
              <label htmlFor={inputId}>{entry.student_name}</label>
              <input
                id={inputId}
                max={assessment.max_score}
                min="0"
                onChange={(event) =>
                  setScores((current) => ({
                    ...current,
                    [entry.enrollment_id]: event.target.value,
                  }))
                }
                placeholder="Non noté"
                step="0.01"
                type="number"
                value={scores[entry.enrollment_id] ?? ""}
              />
            </div>
          );
        })}
      </fieldset>
      <p className="auth-hint">
        {recordedCount} note{recordedCount === 1 ? "" : "s"} renseignée
        {recordedCount === 1 ? "" : "s"} sur {roster.length}. Laisser un champ
        vide retire la note déjà enregistrée pour cet élève.
      </p>
      <FormMessage state={state} />
      <SubmitButton
        disabled={roster.length === 0}
        pendingLabel="Enregistrement…"
      >
        Enregistrer les notes
      </SubmitButton>
    </form>
  );
}

export function SchoolGradebookManager({
  assessments,
  assignableTeachers,
  contexts,
  organizationId,
  requestedAssessmentId,
  role,
  roster,
  rosterError,
  subjectTeacherAssignments,
  truncated,
}: {
  assessments: Assessment[];
  assignableTeachers: AssignableTeacher[];
  contexts: GradebookContext[];
  organizationId: string;
  requestedAssessmentId: string;
  role: GradebookRole;
  roster: AssessmentRosterEntry[];
  rosterError: string;
  subjectTeacherAssignments: SubjectTeacherAssignment[];
  truncated: boolean;
}) {
  const selectedAssessment = assessments.find(
    (assessment) => assessment.assessment_id === requestedAssessmentId,
  );
  const canEdit = role !== "director";
  const canManageSubjectAssignments = role !== "teacher";

  return (
    <section
      aria-labelledby={`gradebook-title-${organizationId}`}
      className="school-gradebook"
    >
      <h4 id={`gradebook-title-${organizationId}`}>Évaluations et notes</h4>
      {canManageSubjectAssignments && (
        <SubjectTeacherAssignmentManager
          assignments={subjectTeacherAssignments}
          contexts={contexts}
          organizationId={organizationId}
          teachers={assignableTeachers}
        />
      )}
      {canEdit ? (
        <CreateAssessmentForm
          contexts={contexts}
          organizationId={organizationId}
          role={role}
        />
      ) : (
        <p className="auth-hint">
          Consultation des évaluations et des notes. La saisie est réservée au
          Responsable pédagogique et aux enseignants affectés.
        </p>
      )}

      <div className="gradebook-workspace">
        {assessments.length > 0 && (
          <form
            action="/dashboard"
            className="gradebook-filter-form"
            method="get"
          >
            <label htmlFor={`gradebook-assessment-${organizationId}`}>
              Évaluation
            </label>
            <select
              defaultValue={selectedAssessment?.assessment_id ?? ""}
              id={`gradebook-assessment-${organizationId}`}
              name="gradebookAssessmentId"
              required
            >
              {assessments.map((assessment) => (
                <option
                  key={assessment.assessment_id}
                  value={assessment.assessment_id}
                >
                  {assessment.class_name} · {assessment.subject_name} ·{" "}
                  {assessment.title} · {assessment.assessment_date}
                </option>
              ))}
            </select>
            <button className="auth-submit" type="submit">
              Afficher les notes
            </button>
          </form>
        )}

        {assessments.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucune évaluation n’a encore été créée pour vos accès.
          </p>
        ) : !selectedAssessment ? (
          <p className="auth-hint" role="status">
            Sélectionnez une évaluation pour consulter son registre.
          </p>
        ) : rosterError ? (
          <p className="form-message form-message-error" role="alert">
            {rosterError}
          </p>
        ) : roster.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucun élève n’est inscrit dans cette classe pour le moment.
          </p>
        ) : (
          <div className="gradebook-assessment">
            <div className="gradebook-assessment-summary">
              <h5>{selectedAssessment.title}</h5>
              <p>
                {selectedAssessment.class_name} ·{" "}
                {selectedAssessment.subject_name} · {selectedAssessment.term_name}{" "}
                {selectedAssessment.academic_year_name}
              </p>
              <p>
                {selectedAssessment.assessment_date} · note sur{" "}
                {selectedAssessment.max_score} ·{" "}
                {selectedAssessment.graded_count} /{" "}
                {selectedAssessment.student_count} notes enregistrées
              </p>
            </div>
            {canEdit ? (
              <AssessmentScoresForm
                assessment={selectedAssessment}
                key={`${selectedAssessment.assessment_id}-${selectedAssessment.graded_count}`}
                organizationId={organizationId}
                roster={roster}
              />
            ) : (
              <ul className="gradebook-readonly-list">
                {roster.map((entry) => (
                  <li key={entry.enrollment_id}>
                    <span>{entry.student_name}</span>
                    <strong>
                      {entry.score === null
                        ? "Non noté"
                        : `${entry.score} / ${selectedAssessment.max_score}`}
                    </strong>
                  </li>
                ))}
              </ul>
            )}
          </div>
        )}
      </div>
      {truncated && (
        <p className="auth-hint" role="status">
          Certaines listes sont limitées aux premiers résultats. Une pagination
          sera nécessaire si l’établissement dépasse ces limites.
        </p>
      )}
    </section>
  );
}
