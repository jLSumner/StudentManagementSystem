USE student_mgmt;

-- GROUP BY is required because the LEFT JOIN on enrollments produces one row per
-- enrollment, so without it we'd get a row per course rather than per student.
CREATE OR REPLACE VIEW v_student_summary AS
SELECT
    s.student_id,
    s.student_number,
    CONCAT(s.first_name, ' ', s.last_name)   AS full_name,
    s.first_name,
    s.last_name,
    s.email,
    s.phone,
    s.date_of_birth,
    TIMESTAMPDIFF(YEAR, s.date_of_birth, CURDATE())  AS age,
    s.gender,
    s.status,
    s.enrollment_date,
    s.cumulative_gpa,
    s.total_credits,
    -- cumulative_gpa > 0 check matters: a student with no grades yet has gpa=0,
    -- and we don't want to label them "At Risk" just because they're brand new.
    CASE
        WHEN s.cumulative_gpa >= 3.7 THEN 'Distinction'
        WHEN s.cumulative_gpa >= 3.0 THEN 'Merit'
        WHEN s.cumulative_gpa >= 2.0 THEN 'Pass'
        WHEN s.cumulative_gpa >  0   THEN 'At Risk'
        ELSE 'No Grades Yet'
    END                                              AS standing,
    CONCAT(adv.first_name, ' ', adv.last_name)       AS advisor_name,
    adv.email                                        AS advisor_email,
    COUNT(DISTINCT CASE WHEN e.status = 'enrolled' THEN e.enrollment_id END) AS active_enrollments,
    COUNT(DISTINCT CASE WHEN e.status = 'completed' THEN e.enrollment_id END) AS completed_courses,
    s.created_at
FROM students s
LEFT JOIN staff adv ON adv.staff_id = s.advisor_id
LEFT JOIN enrollments e ON e.student_id = s.student_id
GROUP BY s.student_id, adv.staff_id;

CREATE OR REPLACE VIEW v_enrollment_detail AS
SELECT
    e.enrollment_id,
    e.student_id,
    s.student_number,
    CONCAT(s.first_name, ' ', s.last_name)          AS student_name,
    e.section_id,
    sec.section_number,
    c.course_id,
    c.course_code,
    c.title                                         AS course_title,
    c.credits,
    sm.semester_id,
    sm.semester_name,
    sm.is_active                                    AS semester_active,
    sec.room,
    sec.schedule_days,
    TIME_FORMAT(sec.start_time,'%h:%i %p')          AS class_start,
    TIME_FORMAT(sec.end_time,  '%h:%i %p')          AS class_end,
    CONCAT(st.first_name, ' ', st.last_name)        AS instructor,
    st.email                                        AS instructor_email,
    d.dept_name,
    e.enrollment_date,
    e.status                                        AS enrollment_status,
    e.final_pct,
    e.final_grade,
    gs.gpa_points,
    e.drop_date,
    e.drop_reason
FROM enrollments e
JOIN students     s   ON e.student_id    = s.student_id
JOIN sections     sec ON e.section_id    = sec.section_id
JOIN courses      c   ON sec.course_id   = c.course_id
JOIN semesters    sm  ON sec.semester_id = sm.semester_id
JOIN departments  d   ON c.dept_id       = d.dept_id
LEFT JOIN staff   st  ON sec.staff_id    = st.staff_id
LEFT JOIN grade_scale gs ON e.final_grade = gs.letter_grade;

CREATE OR REPLACE VIEW v_grade_detail AS
SELECT
    g.grade_id,
    g.enrollment_id,
    e.student_id,
    CONCAT(s.first_name,' ',s.last_name)     AS student_name,
    s.student_number,
    g.assessment_id,
    a.title                                  AS assessment_title,
    at2.type_name                            AS assessment_type,
    a.max_score,
    a.weight,
    g.score,
    ROUND((g.score / NULLIF(a.max_score,0)) * 100, 2) AS score_pct,
    g.graded_date,
    g.comments,
    c.course_code,
    c.title                                  AS course_title,
    sm.semester_name,
    sec.section_number
FROM grades g
JOIN enrollments     e   ON g.enrollment_id  = e.enrollment_id
JOIN students        s   ON e.student_id     = s.student_id
JOIN assessments     a   ON g.assessment_id  = a.assessment_id
JOIN assessment_types at2 ON a.type_id       = at2.type_id
JOIN sections        sec ON a.section_id     = sec.section_id
JOIN courses         c   ON sec.course_id    = c.course_id
JOIN semesters       sm  ON sec.semester_id  = sm.semester_id;

CREATE OR REPLACE VIEW v_attendance_summary AS
SELECT
    e.enrollment_id,
    e.student_id,
    s.student_number,
    CONCAT(s.first_name,' ',s.last_name)                             AS student_name,
    e.section_id,
    c.course_code,
    c.title                                                          AS course_title,
    sm.semester_name,
    COUNT(a.attendance_id)                                           AS total_sessions,
    SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END)           AS present_count,
    SUM(CASE WHEN a.status = 'absent'  THEN 1 ELSE 0 END)           AS absent_count,
    SUM(CASE WHEN a.status = 'late'    THEN 1 ELSE 0 END)           AS late_count,
    SUM(CASE WHEN a.status = 'excused' THEN 1 ELSE 0 END)           AS excused_count,
    ROUND(
        100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
        / NULLIF(COUNT(a.attendance_id), 0),
    1)                                                               AS attendance_pct
FROM enrollments e
JOIN students  s   ON e.student_id    = s.student_id
JOIN sections  sec ON e.section_id    = sec.section_id
JOIN courses   c   ON sec.course_id   = c.course_id
JOIN semesters sm  ON sec.semester_id = sm.semester_id
LEFT JOIN attendance a ON a.enrollment_id = e.enrollment_id
GROUP BY e.enrollment_id, e.student_id, s.student_number, student_name,
         e.section_id, c.course_code, c.title, sm.semester_name;

CREATE OR REPLACE VIEW v_section_stats AS
SELECT
    sec.section_id,
    sec.section_number,
    c.course_code,
    c.title                                          AS course_title,
    c.credits,
    sm.semester_name,
    sm.is_active,
    CONCAT(st.first_name,' ',st.last_name)           AS instructor,
    d.dept_name,
    sec.room,
    sec.max_capacity,
    sec.schedule_days,
    TIME_FORMAT(sec.start_time,'%h:%i %p')           AS class_start,
    TIME_FORMAT(sec.end_time,'%h:%i %p')             AS class_end,
    COUNT(DISTINCT CASE WHEN e.status = 'enrolled'   THEN e.enrollment_id END) AS enrolled_count,
    COUNT(DISTINCT CASE WHEN e.status = 'dropped'    THEN e.enrollment_id END) AS dropped_count,
    COUNT(DISTINCT CASE WHEN e.status = 'completed'  THEN e.enrollment_id END) AS completed_count,
    sec.max_capacity - COUNT(DISTINCT CASE WHEN e.status='enrolled' THEN e.enrollment_id END) AS seats_remaining,
    ROUND(AVG(CASE WHEN e.status IN ('enrolled','completed') THEN e.final_pct END), 2) AS avg_grade_pct,
    ROUND(
        100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
        / NULLIF(COUNT(a.attendance_id), 0),
    1)                                               AS section_attendance_pct
FROM sections    sec
JOIN courses     c   ON sec.course_id   = c.course_id
JOIN semesters   sm  ON sec.semester_id = sm.semester_id
JOIN departments d   ON c.dept_id       = d.dept_id
LEFT JOIN staff  st  ON sec.staff_id    = st.staff_id
LEFT JOIN enrollments e ON e.section_id = sec.section_id
LEFT JOIN attendance  a ON a.enrollment_id = e.enrollment_id
GROUP BY sec.section_id, st.staff_id, d.dept_id;

CREATE OR REPLACE VIEW v_department_report AS
SELECT
    d.dept_id,
    d.dept_code,
    d.dept_name,
    CONCAT(hd.first_name,' ',hd.last_name)           AS dept_head,
    COUNT(DISTINCT c.course_id)                      AS total_courses,
    COUNT(DISTINCT sec.section_id)                   AS total_sections,
    COUNT(DISTINCT st.staff_id)                      AS total_staff,
    COUNT(DISTINCT CASE WHEN e.status = 'enrolled'
          THEN e.student_id END)                     AS currently_enrolled_students,
    ROUND(AVG(s.cumulative_gpa), 3)                  AS avg_student_gpa
FROM departments d
LEFT JOIN staff       hd  ON d.head_staff_id = hd.staff_id
LEFT JOIN courses     c   ON c.dept_id       = d.dept_id AND c.is_active = 1
LEFT JOIN staff       st  ON st.dept_id      = d.dept_id AND st.is_active = 1
LEFT JOIN sections    sec ON sec.course_id   = c.course_id
LEFT JOIN enrollments e   ON e.section_id    = sec.section_id
LEFT JOIN students    s   ON e.student_id    = s.student_id
GROUP BY d.dept_id, hd.staff_id;
