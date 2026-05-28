# Entity–Relationship Diagram — Student Management System

## Schema Overview

```
┌──────────────┐      ┌──────────────────┐      ┌──────────────┐
│  departments │      │      staff       │      │  grade_scale │
├──────────────┤      ├──────────────────┤      ├──────────────┤
│ dept_id  PK  │◄─┐   │ staff_id    PK   │      │ scale_id  PK │
│ dept_code    │  │   │ staff_number     │      │ letter_grade │
│ dept_name    │  └───│ dept_id     FK   │      │ min_pct      │
│ head_staff_id│◄──── │ role             │      │ max_pct      │
└──────┬───────┘      │ hire_date        │      │ gpa_points   │
       │              └──────┬───────────┘      └──────────────┘
       │                     │
       │              ┌──────▼───────┐
       │              │   students   │
       │              ├──────────────┤
       │              │ student_id PK│
       │              │ student_number│
       └─────────────►│ advisor_id FK│
                      │ cumulative_gpa│
                      │ total_credits │
                      │ status        │
                      └──────┬───────┘
                             │ 1:M
                      ┌──────▼───────┐
                      │ enrollments  │
                      ├──────────────┤
           ┌─────────►│enrollment_id │◄──────────────────────┐
           │          │ student_id FK│                        │
           │          │ section_id FK├────────────┐           │
           │          │ status        │            │           │
           │          │ final_pct     │            │           │
           │          │ final_grade   │            │           │
           │          └──────────────┘            │           │
           │                                      │           │
    ┌──────┴─────┐                         ┌──────▼───────┐  │
    │  grades    │                         │   sections   │  │
    ├────────────┤                         ├──────────────┤  │
    │ grade_id PK│                         │ section_id PK│  │
    │enrollment  │                         │ course_id  FK├──┼──►┌──────────┐
    │  _id FK    │                         │ semester_id  │  │   │ courses  │
    │assessment  │                         │  FK          │  │   ├──────────┤
    │  _id FK    │                         │ staff_id FK  │  │   │course_id │
    │ score      │                         │ max_capacity │  │   │course_code│
    └────────────┘                         └──────────────┘  │   │ credits   │
           ▲                                      │           │   │ dept_id FK│
           │                              ┌───────▼──────┐   │   └──────────┘
    ┌──────┴──────┐                       │  semesters   │   │
    │ assessments │                       ├──────────────┤   │
    ├─────────────┤                       │semester_id PK│   │
    │assessment_id│                       │semester_name │   │
    │ section_id  │                       │ start_date   │   │
    │  FK         │                       │ end_date     │   │
    │ type_id FK  │                       │ is_active    │   │
    │ title       │                       └──────────────┘   │
    │ max_score   │                                           │
    │ weight      │                                   ┌───────┘
    └─────────────┘                            ┌──────┴──────┐
           ▲                                   │ attendance  │
    ┌──────┴──────┐                            ├─────────────┤
    │assessment   │                            │attendance_id│
    │   _types    │                            │enrollment   │
    ├─────────────┤                            │  _id FK     │
    │ type_id  PK │                            │ attend_date │
    │ type_name   │                            │ status      │
    └─────────────┘                            │recorded_by  │
                                               │  FK→staff   │
                                               └─────────────┘

                              ┌─────────────┐
                              │  audit_log  │
                              ├─────────────┤
                              │ log_id PK   │
                              │ table_name  │
                              │ record_id   │
                              │ action      │
                              │ old_data    │
                              │ new_data    │
                              │ changed_at  │
                              └─────────────┘
```

---

## Table Descriptions

| Table              | Purpose                                                    | Rows (seed) |
|--------------------|------------------------------------------------------------|-------------|
| `grade_scale`      | Letter grades with min/max % and GPA points                | 13          |
| `departments`      | Academic departments (CS, Math, English, Business, Science)| 5           |
| `staff`            | Teachers, admins, advisors, department heads               | 12          |
| `courses`          | Course catalogue (code, title, credits)                    | 13          |
| `semesters`        | Academic terms with start/end dates; one may be `active`   | 4           |
| `sections`         | A course offered in a semester by a teacher in a room      | 14          |
| `students`         | Student profiles; `cumulative_gpa` auto-maintained         | 30          |
| `enrollments`      | Student–section junction; `final_grade` auto-maintained    | ~60         |
| `assessment_types` | Quiz, Midterm, Final, Assignment, Project, Participation   | 6           |
| `assessments`      | Graded items within a section (with weight)                | 17          |
| `grades`           | Student score per assessment; triggers recalculate grade   | varies      |
| `attendance`       | Per-session attendance record (present/absent/late/excused)| varies      |
| `audit_log`        | JSON change history for students and enrollments           | auto        |

---

## Key Relationships

| Relationship                        | Cardinality | Notes                                        |
|-------------------------------------|-------------|----------------------------------------------|
| Department → Staff                  | 1 : M       | Staff belong to one department               |
| Department → Courses                | 1 : M       | Courses belong to one department             |
| Course + Semester → Section         | M : M       | Via `sections` (unique per course+sem+num)   |
| Section → Enrollments               | 1 : M       | Capacity enforced by trigger                 |
| Student → Enrollments               | 1 : M       | One enrollment per section per student       |
| Enrollment → Grades                 | 1 : M       | One grade per assessment per enrollment      |
| Assessment → Grades                 | 1 : M       | —                                            |
| Enrollment → Attendance             | 1 : M       | One record per date per enrollment           |
| Staff → Sections (instructor)       | 1 : M       | Nullable (TBA sections allowed)              |
| Staff → Students (advisor)          | 1 : M       | Nullable                                     |
| Department → Department head (staff)| M : 1       | Circular FK; head_staff_id nullable          |

---

## Triggers (7)

| Trigger                         | Event                    | Effect                                                   |
|---------------------------------|--------------------------|----------------------------------------------------------|
| `trg_enrollment_before_insert`  | BEFORE INSERT enrollments| SIGNAL if section is at capacity                         |
| `trg_grade_after_insert`        | AFTER INSERT grades      | Recalculate `enrollments.final_pct` / `final_grade`      |
| `trg_grade_after_update`        | AFTER UPDATE grades      | Same recalculation                                       |
| `trg_enrollment_after_update`   | AFTER UPDATE enrollments | Recalculate `students.cumulative_gpa` / `total_credits`  |
| `trg_student_after_insert`      | AFTER INSERT students    | Write INSERT row to `audit_log`                          |
| `trg_student_after_update`      | AFTER UPDATE students    | Write UPDATE row to `audit_log` on status/email changes  |
| `trg_enrollment_after_update_audit` | AFTER UPDATE enrollments | Write status changes to `audit_log`               |
| `trg_semester_before_update`    | BEFORE UPDATE semesters  | Prevent two active semesters simultaneously              |

---

## Stored Procedures (11)

| Procedure                    | Purpose                                               |
|------------------------------|-------------------------------------------------------|
| `sp_add_student`             | Create student with auto-generated student number     |
| `sp_enroll_student`          | Enroll (validates active status + active semester)    |
| `sp_drop_enrollment`         | Drop with reason; enforces enrolled-only rule         |
| `sp_record_grade`            | Upsert a grade; validates score range                 |
| `sp_record_attendance`       | Upsert an attendance record                           |
| `sp_get_transcript`          | Full academic transcript (2 result sets)              |
| `sp_get_section_roster`      | Roster with grades + attendance stats                 |
| `sp_get_attendance_summary`  | Attendance totals by student/course for a semester    |
| `sp_get_at_risk_students`    | Low-GPA or low-attendance students                    |
| `sp_get_grade_distribution`  | Letter-grade frequency for a section                  |
| `sp_close_semester`          | Batch-complete all enrollments and deactivate semester|
| `sp_dashboard_kpis`          | Single-row KPI summary for the dashboard              |

---

## Views (6)

| View                    | Description                                                 |
|-------------------------|-------------------------------------------------------------|
| `v_student_summary`     | Student + advisor + enrollment counts + standing band       |
| `v_enrollment_detail`   | Full enrollment context (student + section + course + term) |
| `v_grade_detail`        | Every graded item with score percentage                     |
| `v_attendance_summary`  | Aggregated attendance per enrollment                        |
| `v_section_stats`       | Fill rate, avg grade, attendance rate per section           |
| `v_department_report`   | Department-level rollup                                     |
