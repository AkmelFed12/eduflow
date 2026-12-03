"use client";

import { useActionState, useState } from "react";
import { useFormStatus } from "react-dom";
import {
  assignTeacherToSchoolClass,
  recordDailyAttendance,
  removeTeacherFromSchoolClass,
  type AuthFormState,
} from "@/app/auth-actions";

type AttendanceStatus = "present" | "absent" | "late" | "excused";

type AcademicYear = {
  id: string;
  name: string;
  starts_on: string;
  ends_on: string;
};

type SchoolClass = {
  id: string;
  academic_year_id: string;
  name: string;
};

type AssignableTeacher = {
  user_id: string;
  display_name: string;
};

type TeacherAssignment = {
  assignment_id: string;
  academic_year_id: string;
  academic_year_name: string;
  class_id: string;
  class_name: string;
  teacher_user_id: string;
  teacher_name: string;
};

type AttendanceRosterEntry = {
  enrollment_id: string;
  student_name: string;
  recorded_status: AttendanceStatus | null;
};

const attendanceStatusLabels: Record<AttendanceStatus, string> = {
  present: "Présent",
  absent: "Absent",
  late: "En retard",
  excused: "Absence justifiée",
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

function RemoveAssignmentForm({
  assignment,
  organizationId,
}: {
  assignment: TeacherAssignment;
  organizationId: string;
}) {
  const [state, formAction] = useActionState(
    removeTeacherFromSchoolClass,
    {},
  );

  return (
    <form action={formAction} className="attendance-assignment-remove">
      <input name="organizationId" type="hidden" value={organizationId} />
      <input
        name="assignmentId"
        type="hidden"
        value={assignment.assignment_id}
      />
      <SubmitButton pendingLabel="Révocation…">
        Révoquer
      </SubmitButton>
      <FormMessage state={state} />
    </form>
  );
}

function TeacherAssignmentManager({
  assignments,
  classes,
  organizationId,
  teachers,
  yearsById,
}: {
  assignments: TeacherAssignment[];
  classes: SchoolClass[];
  organizationId: string;
  teachers: AssignableTeacher[];
  yearsById: Map<string, AcademicYear>;
}) {
  const [state, formAction] = useActionState(assignTeacherToSchoolClass, {});

  return (
    <section
      aria-labelledby={`attendance-assignment-title-${organizationId}`}
      className="attendance-management"
    >
      <h5 id={`attendance-assignment-title-${organizationId}`}>
        Affecter un enseignant
      </h5>
      <form action={formAction} className="attendance-assignment-form">
        <input name="organizationId" type="hidden" value={organizationId} />
        <label htmlFor={`attendance-class-${organizationId}`}>Classe</label>
        <select
          disabled={classes.length === 0}
          id={`attendance-class-${organizationId}`}
          name="classId"
          required
        >
          {classes.map((schoolClass) => (
            <option key={schoolClass.id} value={schoolClass.id}>
              {schoolClass.name} ·{" "}
              {yearsById.get(schoolClass.academic_year_id)?.name ??
                "Année scolaire"}
            </option>
          ))}
        </select>
        <label htmlFor={`attendance-teacher-${organizationId}`}>
          Enseignant
        </label>
        <select
          disabled={teachers.length === 0}
          id={`attendance-teacher-${organizationId}`}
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
        {(classes.length === 0 || teachers.length === 0) && (
          <p className="auth-hint" role="status">
            {classes.length === 0
              ? "Créez une classe avant d’affecter un enseignant."
              : "Aucun enseignant actif n’est disponible pour cet établissement."}
          </p>
        )}
        <SubmitButton
          disabled={classes.length === 0 || teachers.length === 0}
          pendingLabel="Affectation…"
        >
          Affecter
        </SubmitButton>
      </form>

      <div className="attendance-assignment-list">
        <h6>Enseignants affectés</h6>
        {assignments.length === 0 ? (
          <p className="auth-hint">Aucune affectation pour le moment.</p>
        ) : (
          <ul>
            {assignments.map((assignment) => (
              <li key={assignment.assignment_id}>
                <div>
                  <strong>{assignment.teacher_name}</strong>
                  <span>
                    {assignment.class_name} · {assignment.academic_year_name}
                  </span>
                </div>
                <RemoveAssignmentForm
                  assignment={assignment}
                  organizationId={organizationId}
                />
              </li>
            ))}
          </ul>
        )}
      </div>
    </section>
  );
}

function AttendanceRosterForm({
  classId,
  organizationId,
  roster,
  schoolDate,
}: {
  classId: string;
  organizationId: string;
  roster: AttendanceRosterEntry[];
  schoolDate: string;
}) {
  const [state, formAction] = useActionState(recordDailyAttendance, {});
  const [statuses, setStatuses] = useState<Record<string, AttendanceStatus | "">>(
    () =>
      Object.fromEntries(
        roster.map((entry) => [
          entry.enrollment_id,
          entry.recorded_status ?? "",
        ]),
      ),
  );
  const isComplete =
    roster.length > 0 &&
    roster.every((entry) => Boolean(statuses[entry.enrollment_id]));
  const records = roster.map((entry) => ({
    enrollmentId: entry.enrollment_id,
    status: statuses[entry.enrollment_id],
  }));

  return (
    <form
      action={formAction}
      className="attendance-roster-form"
      onReset={(event) => event.preventDefault()}
    >
      <input name="organizationId" type="hidden" value={organizationId} />
      <input name="classId" type="hidden" value={classId} />
      <input name="schoolDate" type="hidden" value={schoolDate} />
      <input name="records" type="hidden" value={JSON.stringify(records)} />
      <fieldset className="attendance-records">
        <legend>Statut de chaque élève</legend>
        {roster.map((entry) => {
          const inputId = `attendance-${organizationId}-${entry.enrollment_id}`;

          return (
            <div className="attendance-record" key={entry.enrollment_id}>
              <label htmlFor={inputId}>{entry.student_name}</label>
              <select
                id={inputId}
                onChange={(event) => {
                  const value = event.target.value;
                  if (
                    value === "present" ||
                    value === "absent" ||
                    value === "late" ||
                    value === "excused"
                  ) {
                    setStatuses((current) => ({
                      ...current,
                      [entry.enrollment_id]: value,
                    }));
                  } else {
                    setStatuses((current) => ({
                      ...current,
                      [entry.enrollment_id]: "",
                    }));
                  }
                }}
                required
                value={statuses[entry.enrollment_id]}
              >
                <option value="">Choisir un statut</option>
                {Object.entries(attendanceStatusLabels).map(
                  ([value, label]) => (
                    <option key={value} value={value}>
                      {label}
                    </option>
                  ),
                )}
              </select>
            </div>
          );
        })}
      </fieldset>
      <p className="auth-hint">
        {Object.values(statuses).filter(Boolean).length} sur {roster.length}{" "}
        statuts renseignés.
      </p>
      <FormMessage state={state} />
      <SubmitButton
        disabled={!isComplete}
        pendingLabel="Enregistrement…"
      >
        Enregistrer l’appel
      </SubmitButton>
    </form>
  );
}

export function SchoolAttendanceManager({
  academicYears,
  assignableTeachers,
  attendanceLoadError,
  canManageAssignments,
  classes,
  organizationId,
  roster,
  selectedClassId,
  selectedDate,
  teacherAssignments,
  truncated,
}: {
  academicYears: AcademicYear[];
  assignableTeachers: AssignableTeacher[];
  attendanceLoadError: string;
  canManageAssignments: boolean;
  classes: SchoolClass[];
  organizationId: string;
  roster: AttendanceRosterEntry[];
  selectedClassId: string;
  selectedDate: string;
  teacherAssignments: TeacherAssignment[];
  truncated: boolean;
}) {
  const yearsById = new Map(
    academicYears.map((academicYear) => [academicYear.id, academicYear]),
  );
  const selectedClass = classes.find(
    (schoolClass) => schoolClass.id === selectedClassId,
  );

  return (
    <section
      aria-labelledby={`attendance-title-${organizationId}`}
      className="school-attendance"
    >
      <h4 id={`attendance-title-${organizationId}`}>Présences quotidiennes</h4>
      {canManageAssignments ? (
        <TeacherAssignmentManager
          assignments={teacherAssignments}
          classes={classes}
          organizationId={organizationId}
          teachers={assignableTeachers}
          yearsById={yearsById}
        />
      ) : (
        <p className="auth-hint">
          Votre accès est limité aux classes qui vous sont affectées.
        </p>
      )}

      <div className="attendance-workspace">
        <form action="/dashboard" className="attendance-filter-form" method="get">
          <input
            name="attendanceOrganizationId"
            type="hidden"
            value={organizationId}
          />
          <label htmlFor={`attendance-filter-class-${organizationId}`}>
            Classe
          </label>
          <select
            defaultValue={selectedClassId}
            disabled={classes.length === 0}
            id={`attendance-filter-class-${organizationId}`}
            name="attendanceClassId"
            required
          >
            {classes.map((schoolClass) => (
              <option key={schoolClass.id} value={schoolClass.id}>
                {schoolClass.name} ·{" "}
                {yearsById.get(schoolClass.academic_year_id)?.name ??
                  "Année scolaire"}
              </option>
            ))}
          </select>
          <label htmlFor={`attendance-filter-date-${organizationId}`}>
            Date de l’appel
          </label>
          <input
            defaultValue={selectedDate}
            id={`attendance-filter-date-${organizationId}`}
            max={
              selectedClass
                ? yearsById.get(selectedClass.academic_year_id)?.ends_on
                : undefined
            }
            min={
              selectedClass
                ? yearsById.get(selectedClass.academic_year_id)?.starts_on
                : undefined
            }
            name="attendanceDate"
            required
            type="date"
          />
          <button
            className="auth-submit"
            disabled={classes.length === 0}
            type="submit"
          >
            Afficher le registre
          </button>
        </form>

        {classes.length === 0 ? (
          <p className="auth-hint" role="status">
            {canManageAssignments
              ? "Créez une classe et inscrivez des élèves pour commencer."
              : "Aucune classe ne vous est affectée. Contactez la direction."}
          </p>
        ) : attendanceLoadError ? (
          <p className="form-message form-message-error" role="alert">
            {attendanceLoadError}
          </p>
        ) : roster.length === 0 ? (
          <p className="auth-hint" role="status">
            Aucun élève actuellement inscrit dans cette classe.
          </p>
        ) : (
          <AttendanceRosterForm
            key={`${organizationId}-${selectedClassId}-${selectedDate}`}
            classId={selectedClassId}
            organizationId={organizationId}
            roster={roster}
            schoolDate={selectedDate}
          />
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
