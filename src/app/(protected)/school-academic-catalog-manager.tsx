"use client";

import { useActionState, useMemo, useState } from "react";
import {
  assignSubjectToClass,
  createAcademicTerm,
  updateClassSubjectCoefficient,
} from "@/app/auth-actions";
import {
  SchoolFormMessage,
  SchoolFormSubmitButton,
} from "./school-form-controls";
import type {
  SchoolCycle,
  SchoolLevel,
  SchoolLevelCatalog,
} from "./school-directory-manager";

type AcademicYear = {
  id: string;
  name: string;
};

type SchoolClass = {
  id: string;
  academic_year_id: string;
  level_id: string | null;
  name: string;
};

type AcademicTerm = {
  id: string;
  academic_year_id: string;
  name: string;
  starts_on: string;
  ends_on: string;
};

type Subject = {
  id: string;
  name: string;
  code: string | null;
  catalog_code: string | null;
};

type SubjectCatalog = {
  code: string;
  name: string;
  applicable_cycles: SchoolCycle[];
  counts_for_average: boolean;
  sort_order: number;
};

type ClassSubject = {
  id: string;
  academic_year_id: string;
  class_id: string;
  subject_id: string;
  coefficient: number;
};

function formatSchoolDate(value: string) {
  const [year, month, day] = value.split("-");
  return `${day}/${month}/${year}`;
}

function ClassSubjectCoefficientForm({
  assignment,
  organizationId,
}: {
  assignment: ClassSubject;
  organizationId: string;
}) {
  const [state, formAction] = useActionState(
    updateClassSubjectCoefficient,
    {},
  );
  const inputId = `class-subject-coefficient-${assignment.id}`;

  return (
    <form action={formAction} className="school-catalog-coefficient-form">
      <input name="organizationId" type="hidden" value={organizationId} />
      <input name="classSubjectId" type="hidden" value={assignment.id} />
      <label className="visually-hidden" htmlFor={inputId}>
        Coefficient
      </label>
      <input
        defaultValue={assignment.coefficient}
        id={inputId}
        max="100"
        min="0.01"
        name="coefficient"
        required
        step="0.01"
        type="number"
      />
      <SchoolFormSubmitButton pendingLabel="Mise à jour…">
        Enregistrer
      </SchoolFormSubmitButton>
      <SchoolFormMessage state={state} />
    </form>
  );
}

function AcademicTermForm({
  academicYears,
  organizationId,
}: {
  academicYears: AcademicYear[];
  organizationId: string;
}) {
  const [state, formAction] = useActionState(createAcademicTerm, {});
  const disabled = academicYears.length === 0;

  return (
    <form action={formAction} className="school-form">
      <h5>Ajouter une période</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`term-year-${organizationId}`}>Année scolaire</label>
      <select
        defaultValue={academicYears[0]?.id ?? ""}
        disabled={disabled}
        id={`term-year-${organizationId}`}
        name="academicYearId"
        required
      >
        {academicYears.map((year) => (
          <option key={year.id} value={year.id}>
            {year.name}
          </option>
        ))}
      </select>
      <label htmlFor={`term-name-${organizationId}`}>Nom de la période</label>
      <input
        disabled={disabled}
        id={`term-name-${organizationId}`}
        maxLength={80}
        name="name"
        placeholder="Premier trimestre"
        required
      />
      <label htmlFor={`term-start-${organizationId}`}>Date de début</label>
      <input
        disabled={disabled}
        id={`term-start-${organizationId}`}
        name="startsOn"
        required
        type="date"
      />
      <label htmlFor={`term-end-${organizationId}`}>Date de fin</label>
      <input
        disabled={disabled}
        id={`term-end-${organizationId}`}
        name="endsOn"
        required
        type="date"
      />
      {disabled && (
        <p className="auth-hint">Créez d’abord une année scolaire.</p>
      )}
      <SchoolFormMessage state={state} />
      <SchoolFormSubmitButton pendingLabel="Création…" disabled={disabled}>
        Créer la période
      </SchoolFormSubmitButton>
    </form>
  );
}

function ClassSubjectForm({
  academicYears,
  classes,
  classSubjects,
  catalogLevels,
  levels,
  organizationId,
  catalogSubjects,
  subjects,
}: {
  academicYears: AcademicYear[];
  classes: SchoolClass[];
  classSubjects: ClassSubject[];
  catalogLevels: SchoolLevelCatalog[];
  levels: SchoolLevel[];
  organizationId: string;
  catalogSubjects: SubjectCatalog[];
  subjects: Subject[];
}) {
  const [state, formAction] = useActionState(assignSubjectToClass, {});
  const [selectedYearId, setSelectedYearId] = useState(
    academicYears[0]?.id ?? "",
  );
  const [selectedClassId, setSelectedClassId] = useState(
    classes[0]?.id ?? "",
  );
  const yearId = academicYears.some((year) => year.id === selectedYearId)
    ? selectedYearId
    : (academicYears[0]?.id ?? "");
  const classesForYear = useMemo(
    () => classes.filter((schoolClass) => schoolClass.academic_year_id === yearId),
    [classes, yearId],
  );
  const classId = classesForYear.some(
    (schoolClass) => schoolClass.id === selectedClassId,
  )
    ? selectedClassId
    : (classesForYear[0]?.id ?? "");
  const selectedClass = classesForYear.find(
    (schoolClass) => schoolClass.id === classId,
  );
  const selectedLevel = levels.find(
    (level) => level.id === selectedClass?.level_id,
  );
  const selectedCatalogLevel = catalogLevels.find(
    (level) => level.code === selectedLevel?.catalog_code,
  );
  const subjectById = useMemo(
    () => new Map(subjects.map((subject) => [subject.id, subject])),
    [subjects],
  );
  const assignedCatalogCodes = new Set(
    classSubjects
      .filter((assignment) => assignment.class_id === classId)
      .map((assignment) => subjectById.get(assignment.subject_id)?.catalog_code)
      .filter((code): code is string => code !== null && code !== undefined),
  );
  const cycleSubjects = catalogSubjects.filter((subject) =>
    selectedCatalogLevel
      ? subject.applicable_cycles.includes(selectedCatalogLevel.cycle)
      : false,
  );
  const subjectsForClass = cycleSubjects.filter(
    (subject) => !assignedCatalogCodes.has(subject.code),
  );
  const disabled =
    academicYears.length === 0 ||
    classesForYear.length === 0 ||
    subjectsForClass.length === 0;

  return (
    <form action={formAction} className="school-form">
      <h5>Associer une matière à une classe</h5>
      <input name="organizationId" type="hidden" value={organizationId} />
      <label htmlFor={`class-subject-year-${organizationId}`}>
        Année scolaire
      </label>
      <select
        disabled={academicYears.length === 0}
        id={`class-subject-year-${organizationId}`}
        onChange={(event) => setSelectedYearId(event.target.value)}
        value={yearId}
      >
        {academicYears.map((year) => (
          <option key={year.id} value={year.id}>
            {year.name}
          </option>
        ))}
      </select>
      <input name="academicYearId" type="hidden" value={yearId} />
      <label htmlFor={`class-subject-class-${organizationId}`}>Classe</label>
      <select
        disabled={disabled}
        id={`class-subject-class-${organizationId}`}
        name="classId"
        onChange={(event) => setSelectedClassId(event.target.value)}
        required
        value={classId}
      >
        {classesForYear.map((schoolClass) => (
          <option key={schoolClass.id} value={schoolClass.id}>
            {schoolClass.name}
          </option>
        ))}
      </select>
      <label htmlFor={`class-subject-subject-${organizationId}`}>
        Matière
      </label>
      <select
        disabled={disabled}
        id={`class-subject-subject-${organizationId}`}
        name="subjectCode"
        required
      >
        {subjectsForClass.map((subject) => (
          <option key={subject.code} value={subject.code}>
            {subject.name}
          </option>
        ))}
      </select>
      <label htmlFor={`class-subject-coefficient-${organizationId}`}>
        Coefficient
      </label>
      <input
        disabled={disabled}
        id={`class-subject-coefficient-${organizationId}`}
        max="100"
        min="0.01"
        name="coefficient"
        required
        step="0.01"
        type="number"
      />
      <p className="auth-hint">
        Confirmez le coefficient applicable pour l’année et la série. Aucun
        barème historique n’est prérempli.
      </p>
      {academicYears.length === 0 && (
        <p className="auth-hint">Créez d’abord une année scolaire.</p>
      )}
      {academicYears.length > 0 && classesForYear.length === 0 && (
        <p className="auth-hint">Créez d’abord une classe pour cette année.</p>
      )}
      {classesForYear.length > 0 && subjectsForClass.length === 0 && (
        <p className="auth-hint">
          {cycleSubjects.length === 0
            ? "Aucune matière du référentiel n’est disponible pour cette classe."
            : "Toutes les matières disponibles sont déjà associées à cette classe."}
        </p>
      )}
      <SchoolFormMessage state={state} />
      <SchoolFormSubmitButton
        disabled={disabled}
        pendingLabel="Association…"
      >
        Associer
      </SchoolFormSubmitButton>
    </form>
  );
}

export function SchoolAcademicCatalogManager({
  academicYears,
  classes,
  classSubjects,
  catalogLevels,
  catalogSubjects,
  levels,
  organizationId,
  subjects,
  terms,
  truncated,
}: {
  academicYears: AcademicYear[];
  classes: SchoolClass[];
  classSubjects: ClassSubject[];
  catalogLevels: SchoolLevelCatalog[];
  catalogSubjects: SubjectCatalog[];
  levels: SchoolLevel[];
  organizationId: string;
  subjects: Subject[];
  terms: AcademicTerm[];
  truncated: boolean;
}) {
  const classesById = new Map(
    classes.map((schoolClass) => [schoolClass.id, schoolClass]),
  );
  const subjectsById = new Map(
    subjects.map((subject) => [subject.id, subject]),
  );
  const yearsById = new Map(academicYears.map((year) => [year.id, year]));
  const stageLabels = {
    primary: "Primaire",
    secondary: "Secondaire",
  } as const;
  const cycleLabels: Record<SchoolCycle, string> = {
    primary: "Primaire",
    secondary_first: "Secondaire — premier cycle",
    secondary_second: "Secondaire — second cycle",
  };

  return (
    <section
      aria-labelledby={`school-catalog-title-${organizationId}`}
      className="school-directory"
    >
      <h4 id={`school-catalog-title-${organizationId}`}>
        Référentiel pédagogique
      </h4>
      <div className="school-directory-forms">
        <AcademicTermForm
          academicYears={academicYears}
          organizationId={organizationId}
        />
        <ClassSubjectForm
          academicYears={academicYears}
          classes={classes}
          classSubjects={classSubjects}
          catalogLevels={catalogLevels}
          levels={levels}
          organizationId={organizationId}
          catalogSubjects={catalogSubjects}
          subjects={subjects}
        />
      </div>
      <div className="school-class-list school-catalog-summary">
        <article className="school-class-card">
          <h5>Niveaux configurés</h5>
          {levels.length === 0 ? (
            <p className="auth-hint">Aucun niveau pour le moment.</p>
          ) : (
            <ul>
              {levels.map((level) => {
                const catalogLevel = catalogLevels.find(
                  ({ code }) => code === level.catalog_code,
                );

                return (
                  <li key={level.id}>
                    <span>{level.name}</span>
                    <span className="school-enrollment-status">
                      {catalogLevel
                          ? cycleLabels[catalogLevel.cycle]
                          : stageLabels[level.stage]}
                    </span>
                  </li>
                );
              })}
            </ul>
          )}
        </article>
        <article className="school-class-card">
          <h5>Périodes scolaires</h5>
          {terms.length === 0 ? (
            <p className="auth-hint">Aucune période pour le moment.</p>
          ) : (
            <ul>
              {terms.map((term) => (
                <li key={term.id}>
                  <span>{term.name}</span>
                  <span className="school-enrollment-status">
                    {yearsById.get(term.academic_year_id)?.name ?? ""} ·{" "}
                    {formatSchoolDate(term.starts_on)} –{" "}
                    {formatSchoolDate(term.ends_on)}
                  </span>
                </li>
              ))}
            </ul>
          )}
        </article>
        <article className="school-class-card">
          <h5>Matières du référentiel national</h5>
          {catalogSubjects.length === 0 ? (
            <p className="auth-hint">Aucune matière n’est disponible.</p>
          ) : (
            <ul>
              {catalogSubjects.map((subject) => (
                <li key={subject.code}>
                  <span>{subject.name}</span>
                  <span className="school-enrollment-status">
                    {subject.code}
                  </span>
                </li>
              ))}
            </ul>
          )}
        </article>
        <article className="school-class-card">
          <h5>Matières par classe</h5>
          {classSubjects.length === 0 ? (
            <p className="auth-hint">Aucune matière associée.</p>
          ) : (
            <ul>
              {classSubjects.map((assignment) => {
                const schoolClass = classesById.get(assignment.class_id);
                const subject = subjectsById.get(assignment.subject_id);

                return (
                  <li key={assignment.id}>
                    <span>
                      {schoolClass?.name ?? "Classe"} ·{" "}
                      {subject?.name ?? "Matière"}
                      <span className="school-number">
                        {yearsById.get(assignment.academic_year_id)?.name ?? ""}
                      </span>
                    </span>
                    <ClassSubjectCoefficientForm
                      assignment={assignment}
                      organizationId={organizationId}
                    />
                  </li>
                );
              })}
            </ul>
          )}
        </article>
      </div>
      {truncated && (
        <p className="auth-hint" role="status">
          L’affichage du référentiel est limité aux premiers résultats.
        </p>
      )}
    </section>
  );
}
