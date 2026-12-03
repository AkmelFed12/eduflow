import { z } from "zod";
import { createServerComponentClient } from "@/lib/supabase/server";
import { SchoolAttendanceManager } from "./school-attendance-manager";

const attendanceStatuses = ["present", "absent", "late", "excused"] as const;
const attendanceStatusSchema = z.enum(attendanceStatuses);
const academicYearsSchema = z.array(
  z.object({
    id: z.string().uuid(),
    name: z.string(),
    starts_on: z.iso.date(),
    ends_on: z.iso.date(),
  }),
);
const schoolClassesSchema = z.array(
  z.object({
    id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    name: z.string(),
  }),
);
const assignableTeachersSchema = z.array(
  z.object({
    user_id: z.string().uuid(),
    display_name: z.string(),
  }),
);
const teacherAssignmentsSchema = z.array(
  z.object({
    assignment_id: z.string().uuid(),
    academic_year_id: z.string().uuid(),
    academic_year_name: z.string(),
    class_id: z.string().uuid(),
    class_name: z.string(),
    teacher_user_id: z.string().uuid(),
    teacher_name: z.string(),
  }),
);
const attendanceRosterSchema = z.array(
  z.object({
    enrollment_id: z.string().uuid(),
    student_name: z.string(),
    recorded_status: attendanceStatusSchema.nullable(),
  }),
);

type AttendanceRole =
  | "director"
  | "secretary"
  | "academic_coordinator"
  | "teacher";

function getAbidjanDate() {
  const parts = new Intl.DateTimeFormat("en-US", {
    day: "2-digit",
    month: "2-digit",
    timeZone: "Africa/Abidjan",
    year: "numeric",
  }).formatToParts(new Date());
  const part = (type: Intl.DateTimeFormatPartTypes) =>
    parts.find((value) => value.type === type)?.value ?? "";

  return `${part("year")}-${part("month")}-${part("day")}`;
}

export async function SchoolAttendance({
  organizationId,
  role,
  requestedClassId,
  requestedDate,
}: {
  organizationId: string;
  role: AttendanceRole;
  requestedClassId?: string;
  requestedDate?: string;
}) {
  const supabase = await createServerComponentClient();
  const [yearsResult, classesResult] = await Promise.all([
    supabase
      .from("academic_years")
      .select("id, name, starts_on, ends_on")
      .eq("organization_id", organizationId)
      .order("starts_on", { ascending: false })
      .limit(100),
    supabase
      .from("school_classes")
      .select("id, academic_year_id, name")
      .eq("organization_id", organizationId)
      .order("name")
      .limit(500),
  ]);

  if (yearsResult.error || classesResult.error) {
    throw new Error("Impossible de charger les classes pour l’appel.");
  }

  const academicYears = academicYearsSchema.safeParse(yearsResult.data);
  const schoolClasses = schoolClassesSchema.safeParse(classesResult.data);
  if (!academicYears.success || !schoolClasses.success) {
    throw new Error("Les classes ou années scolaires ont un format inattendu.");
  }

  const canManageAssignments =
    role === "director" || role === "academic_coordinator";
  let assignableTeachers: z.infer<typeof assignableTeachersSchema> = [];
  let teacherAssignments: z.infer<typeof teacherAssignmentsSchema> = [];

  if (canManageAssignments) {
    const [teachersResult, assignmentsResult] = await Promise.all([
      supabase.rpc("list_assignable_school_teachers", {
        target_organization_id: organizationId,
      }),
      supabase.rpc("list_school_class_teacher_assignments", {
        target_organization_id: organizationId,
      }),
    ]);

    if (teachersResult.error || assignmentsResult.error) {
      throw new Error("Impossible de charger les affectations d’enseignants.");
    }

    const teachers = assignableTeachersSchema.safeParse(teachersResult.data);
    const assignments = teacherAssignmentsSchema.safeParse(
      assignmentsResult.data,
    );
    if (!teachers.success || !assignments.success) {
      throw new Error("Les affectations d’enseignants ont un format inattendu.");
    }

    assignableTeachers = teachers.data;
    teacherAssignments = assignments.data;
  }

  const selectedClassId =
    schoolClasses.data.find(
      (schoolClass) => schoolClass.id === requestedClassId,
    )?.id ??
    schoolClasses.data[0]?.id ??
    "";
  const parsedRequestedDate = z.iso.date().safeParse(requestedDate);
  const selectedDate = parsedRequestedDate.success
    ? parsedRequestedDate.data
    : getAbidjanDate();
  const selectedClass = schoolClasses.data.find(
    (schoolClass) => schoolClass.id === selectedClassId,
  );
  const selectedYear = academicYears.data.find(
    (academicYear) =>
      academicYear.id === selectedClass?.academic_year_id,
  );

  let roster: z.infer<typeof attendanceRosterSchema> = [];
  let attendanceLoadError = "";
  if (selectedClass && selectedYear) {
    if (
      selectedDate < selectedYear.starts_on ||
      selectedDate > selectedYear.ends_on
    ) {
      attendanceLoadError =
        "Choisissez une date comprise dans l’année scolaire de cette classe.";
    } else {
      const rosterResult = await supabase.rpc("list_daily_attendance_roster", {
        target_organization_id: organizationId,
        target_class_id: selectedClass.id,
        target_school_date: selectedDate,
      });

      if (rosterResult.error?.code === "54000") {
        attendanceLoadError =
          "Cette classe dépasse la limite de taille du registre de présences.";
      } else if (rosterResult.error?.code === "22023") {
        attendanceLoadError =
          "Choisissez une date comprise dans l’année scolaire de cette classe.";
      } else if (rosterResult.error) {
        throw new Error("Impossible de charger le registre de présences.");
      } else {
        const parsedRoster = attendanceRosterSchema.safeParse(
          rosterResult.data,
        );
        if (!parsedRoster.success) {
          throw new Error("Le registre de présences a un format inattendu.");
        }
        roster = parsedRoster.data;
      }
    }
  }

  return (
    <SchoolAttendanceManager
      academicYears={academicYears.data}
      assignableTeachers={assignableTeachers}
      attendanceLoadError={attendanceLoadError}
      canManageAssignments={canManageAssignments}
      classes={schoolClasses.data}
      organizationId={organizationId}
      roster={roster}
      selectedClassId={selectedClassId}
      selectedDate={selectedDate}
      teacherAssignments={teacherAssignments}
      truncated={
        academicYears.data.length === 100 ||
        schoolClasses.data.length === 500 ||
        assignableTeachers.length === 1000 ||
        teacherAssignments.length === 1000
      }
    />
  );
}
