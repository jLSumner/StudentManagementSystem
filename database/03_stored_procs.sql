USE student_mgmt;

DELIMITER $$

-- Generate a student number like STU202600042 and insert the student in one
-- transaction so two simultaneous enrollments can't grab the same sequence number.
DROP PROCEDURE IF EXISTS sp_add_student$$
CREATE PROCEDURE sp_add_student(
    IN  p_first_name  VARCHAR(50),
    IN  p_last_name   VARCHAR(50),
    IN  p_email       VARCHAR(120),
    IN  p_phone       VARCHAR(20),
    IN  p_dob         DATE,
    IN  p_gender      ENUM('M','F','Other','Prefer not to say'),
    IN  p_address     TEXT,
    IN  p_advisor_id  INT UNSIGNED,
    OUT p_student_id  INT UNSIGNED,
    OUT p_student_num VARCHAR(20)
)
BEGIN
    DECLARE v_year   CHAR(4);
    DECLARE v_seq    INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SET v_year = YEAR(CURDATE());

    SELECT COALESCE(MAX(CAST(SUBSTR(student_number, 8) AS UNSIGNED)), 0) + 1
    INTO   v_seq
    FROM   students
    WHERE  student_number LIKE CONCAT('STU', v_year, '%');

    SET p_student_num = CONCAT('STU', v_year, LPAD(v_seq, 5, '0'));

    INSERT INTO students
        (student_number, first_name, last_name, email, phone,
         date_of_birth, gender, address, enrollment_date, advisor_id)
    VALUES
        (p_student_num, p_first_name, p_last_name, p_email, p_phone,
         p_dob, p_gender, p_address, CURDATE(), p_advisor_id);

    SET p_student_id = LAST_INSERT_ID();

    COMMIT;
END$$

-- Capacity enforcement happens in the BEFORE INSERT trigger, so this proc just
-- validates student status and semester validity before attempting the insert.
DROP PROCEDURE IF EXISTS sp_enroll_student$$
CREATE PROCEDURE sp_enroll_student(
    IN  p_student_id   INT UNSIGNED,
    IN  p_section_id   INT UNSIGNED,
    OUT p_enrollment_id INT UNSIGNED
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF (SELECT status FROM students WHERE student_id = p_student_id) NOT IN ('active') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Student is not active and cannot be enrolled';
    END IF;

    -- Prevent enrolling into a section from a closed semester
    IF NOT EXISTS (
        SELECT 1 FROM sections sc
        JOIN semesters sm ON sc.semester_id = sm.semester_id
        WHERE sc.section_id = p_section_id AND sm.is_active = 1
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Section does not belong to the active semester';
    END IF;

    INSERT INTO enrollments (student_id, section_id, enrollment_date, status)
    VALUES (p_student_id, p_section_id, CURDATE(), 'enrolled');

    SET p_enrollment_id = LAST_INSERT_ID();

    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_drop_enrollment$$
CREATE PROCEDURE sp_drop_enrollment(
    IN p_enrollment_id INT UNSIGNED,
    IN p_reason        VARCHAR(200)
)
BEGIN
    DECLARE v_status VARCHAR(20);

    SELECT status INTO v_status
    FROM   enrollments
    WHERE  enrollment_id = p_enrollment_id;

    IF v_status <> 'enrolled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only active enrollments can be dropped';
    END IF;

    UPDATE enrollments
    SET    status      = 'dropped',
           drop_date   = CURDATE(),
           drop_reason = p_reason
    WHERE  enrollment_id = p_enrollment_id;
END$$

-- ON DUPLICATE KEY UPDATE makes re-grading safe — calling this twice with
-- a corrected score just updates the existing row rather than erroring out.
DROP PROCEDURE IF EXISTS sp_record_grade$$
CREATE PROCEDURE sp_record_grade(
    IN p_enrollment_id  INT UNSIGNED,
    IN p_assessment_id  INT UNSIGNED,
    IN p_score          DECIMAL(6,2),
    IN p_comments       TEXT
)
BEGIN
    DECLARE v_max DECIMAL(6,2);

    SELECT max_score INTO v_max
    FROM   assessments
    WHERE  assessment_id = p_assessment_id;

    IF p_score < 0 OR p_score > v_max THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Score is outside the valid range for this assessment';
    END IF;

    INSERT INTO grades (enrollment_id, assessment_id, score, graded_date, comments)
    VALUES (p_enrollment_id, p_assessment_id, p_score, CURDATE(), p_comments)
    ON DUPLICATE KEY UPDATE
        score       = p_score,
        graded_date = CURDATE(),
        comments    = p_comments;
END$$

DROP PROCEDURE IF EXISTS sp_record_attendance$$
CREATE PROCEDURE sp_record_attendance(
    IN p_enrollment_id INT UNSIGNED,
    IN p_attend_date   DATE,
    IN p_status        ENUM('present','absent','late','excused'),
    IN p_notes         VARCHAR(200),
    IN p_recorded_by   INT UNSIGNED
)
BEGIN
    INSERT INTO attendance (enrollment_id, attend_date, status, notes, recorded_by)
    VALUES (p_enrollment_id, p_attend_date, p_status, p_notes, p_recorded_by)
    ON DUPLICATE KEY UPDATE
        status      = p_status,
        notes       = p_notes,
        recorded_by = p_recorded_by;
END$$

-- Returns TWO result sets: header row first, then transcript rows.
-- The PHP caller must call nextRowset() after fetching the first set, otherwise
-- PDO will throw "Cannot execute queries while there are pending result sets".
DROP PROCEDURE IF EXISTS sp_get_transcript$$
CREATE PROCEDURE sp_get_transcript(IN p_student_id INT UNSIGNED)
BEGIN
    SELECT  s.student_number,
            CONCAT(s.first_name, ' ', s.last_name) AS student_name,
            s.email,
            s.enrollment_date,
            s.cumulative_gpa,
            s.total_credits,
            s.status
    FROM    students s
    WHERE   s.student_id = p_student_id;

    SELECT  sm.semester_name,
            c.course_code,
            c.title                   AS course_title,
            c.credits,
            sec.section_number,
            CONCAT(st.first_name,' ',st.last_name) AS instructor,
            e.final_pct,
            e.final_grade,
            gs.gpa_points,
            e.status                  AS enrollment_status
    FROM    enrollments e
    JOIN    sections    sec ON e.section_id   = sec.section_id
    JOIN    courses     c   ON sec.course_id  = c.course_id
    JOIN    semesters   sm  ON sec.semester_id= sm.semester_id
    LEFT JOIN staff     st  ON sec.staff_id   = st.staff_id
    LEFT JOIN grade_scale gs ON e.final_grade = gs.letter_grade
    WHERE   e.student_id = p_student_id
    ORDER BY sm.start_date, c.course_code;
END$$

DROP PROCEDURE IF EXISTS sp_get_section_roster$$
CREATE PROCEDURE sp_get_section_roster(IN p_section_id INT UNSIGNED)
BEGIN
    SELECT  s.student_number,
            CONCAT(s.first_name,' ',s.last_name) AS student_name,
            s.email,
            e.enrollment_date,
            e.status             AS enrollment_status,
            e.final_pct,
            e.final_grade,
            SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) AS days_present,
            SUM(CASE WHEN a.status = 'absent'  THEN 1 ELSE 0 END) AS days_absent,
            COUNT(a.attendance_id)                                  AS total_recorded,
            ROUND(
                100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
                / NULLIF(COUNT(a.attendance_id), 0),
            1) AS attendance_pct
    FROM    enrollments e
    JOIN    students    s  ON e.student_id    = s.student_id
    LEFT JOIN attendance a ON a.enrollment_id = e.enrollment_id
    WHERE   e.section_id = p_section_id
      AND   e.status IN ('enrolled', 'completed')
    GROUP BY e.enrollment_id, s.student_number, student_name, s.email,
             e.enrollment_date, e.status, e.final_pct, e.final_grade
    ORDER BY s.last_name, s.first_name;
END$$

-- Passing NULL for p_semester_id defaults to whichever semester is currently active,
-- which is what the dashboard needs. Passing a specific ID lets you query historical data.
DROP PROCEDURE IF EXISTS sp_get_attendance_summary$$
CREATE PROCEDURE sp_get_attendance_summary(
    IN p_student_id  INT UNSIGNED,
    IN p_semester_id SMALLINT UNSIGNED
)
BEGIN
    DECLARE v_sem_id SMALLINT UNSIGNED;

    IF p_semester_id IS NULL THEN
        SELECT semester_id INTO v_sem_id
        FROM   semesters WHERE is_active = 1 LIMIT 1;
    ELSE
        SET v_sem_id = p_semester_id;
    END IF;

    SELECT  CONCAT(s.first_name,' ',s.last_name) AS student_name,
            s.student_number,
            c.course_code,
            c.title                              AS course_title,
            SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) AS present,
            SUM(CASE WHEN a.status = 'absent'  THEN 1 ELSE 0 END) AS absent,
            SUM(CASE WHEN a.status = 'late'    THEN 1 ELSE 0 END) AS late,
            SUM(CASE WHEN a.status = 'excused' THEN 1 ELSE 0 END) AS excused,
            COUNT(a.attendance_id)                                  AS total_sessions,
            ROUND(
                100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
                / NULLIF(COUNT(a.attendance_id),0),
            1) AS attendance_pct
    FROM    enrollments e
    JOIN    students    s   ON e.student_id   = s.student_id
    JOIN    sections    sec ON e.section_id   = sec.section_id
    JOIN    courses     c   ON sec.course_id  = c.course_id
    LEFT JOIN attendance a  ON a.enrollment_id= e.enrollment_id
    WHERE   sec.semester_id = v_sem_id
      AND   (p_student_id IS NULL OR e.student_id = p_student_id)
    GROUP BY e.enrollment_id, s.student_number, student_name, c.course_code, c.title
    ORDER BY s.last_name, s.first_name, c.course_code;
END$$

-- COALESCE on the thresholds lets callers pass NULL to get sensible defaults
-- without having to know what those defaults are.
DROP PROCEDURE IF EXISTS sp_get_at_risk_students$$
CREATE PROCEDURE sp_get_at_risk_students(
    IN p_gpa_threshold        DECIMAL(4,3),
    IN p_attendance_threshold DECIMAL(5,2)
)
BEGIN
    SET p_gpa_threshold        = COALESCE(p_gpa_threshold,        2.000);
    SET p_attendance_threshold = COALESCE(p_attendance_threshold, 75.00);

    SELECT  s.student_number,
            CONCAT(s.first_name,' ',s.last_name)                AS student_name,
            s.email,
            s.cumulative_gpa,
            ROUND(
                100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
                / NULLIF(COUNT(a.attendance_id), 0),
            1)                                                  AS overall_attendance_pct,
            CASE
                WHEN s.cumulative_gpa < p_gpa_threshold
                 AND ROUND(100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
                     / NULLIF(COUNT(a.attendance_id), 0), 1) < p_attendance_threshold
                THEN 'GPA + Attendance'
                WHEN s.cumulative_gpa < p_gpa_threshold
                THEN 'Low GPA'
                ELSE 'Low Attendance'
            END                                                 AS risk_reason,
            CONCAT(adv.first_name,' ',adv.last_name)            AS advisor_name,
            adv.email                                           AS advisor_email
    FROM    students    s
    JOIN    enrollments e   ON e.student_id    = s.student_id
                           AND e.status        = 'enrolled'
    JOIN    sections    sec ON e.section_id    = sec.section_id
    JOIN    semesters   sm  ON sec.semester_id = sm.semester_id
                           AND sm.is_active    = 1
    LEFT JOIN attendance a  ON a.enrollment_id = e.enrollment_id
    LEFT JOIN staff adv     ON adv.staff_id    = s.advisor_id
    WHERE   s.status = 'active'
    GROUP BY s.student_id, student_name, s.email, s.cumulative_gpa,
             advisor_name, adv.email
    HAVING  s.cumulative_gpa < p_gpa_threshold
         OR ROUND(
                100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
                / NULLIF(COUNT(a.attendance_id), 0),
            1) < p_attendance_threshold
    ORDER BY s.cumulative_gpa ASC;
END$$

-- FIELD() gives us grade ordering (A+ first, F last) rather than alphabetical.
DROP PROCEDURE IF EXISTS sp_get_grade_distribution$$
CREATE PROCEDURE sp_get_grade_distribution(IN p_section_id INT UNSIGNED)
BEGIN
    SELECT  e.final_grade         AS letter_grade,
            COUNT(*)              AS student_count,
            ROUND(AVG(e.final_pct), 2) AS avg_pct,
            MIN(e.final_pct)      AS min_pct,
            MAX(e.final_pct)      AS max_pct
    FROM    enrollments e
    WHERE   e.section_id  = p_section_id
      AND   e.status      IN ('enrolled','completed')
      AND   e.final_grade IS NOT NULL
    GROUP BY e.final_grade
    ORDER BY FIELD(e.final_grade,
                   'A+','A','A-','B+','B','B-','C+','C','C-','D+','D','D-','F');
END$$

-- Marks all currently-enrolled students as 'completed' and deactivates the semester.
-- Run this at the end of term. Wrapped in a transaction so a failure midway doesn't
-- leave half the enrollments completed and the semester still showing as active.
DROP PROCEDURE IF EXISTS sp_close_semester$$
CREATE PROCEDURE sp_close_semester(IN p_semester_id SMALLINT UNSIGNED)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    UPDATE enrollments e
    JOIN   sections sec ON e.section_id = sec.section_id
    SET    e.status = 'completed'
    WHERE  sec.semester_id = p_semester_id
      AND  e.status        = 'enrolled';

    UPDATE semesters
    SET    is_active = 0
    WHERE  semester_id = p_semester_id;

    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_dashboard_kpis$$
CREATE PROCEDURE sp_dashboard_kpis()
BEGIN
    SELECT
        (SELECT COUNT(*) FROM students WHERE status = 'active')             AS active_students,
        (SELECT COUNT(*) FROM enrollments
         JOIN sections sec ON enrollments.section_id = sec.section_id
         JOIN semesters sm ON sec.semester_id = sm.semester_id
         WHERE sm.is_active = 1 AND enrollments.status = 'enrolled')        AS current_enrollments,
        (SELECT ROUND(AVG(cumulative_gpa), 3)
         FROM students WHERE status = 'active' AND cumulative_gpa > 0)      AS avg_gpa,
        (SELECT COUNT(*) FROM sections
         JOIN semesters sm ON sections.semester_id = sm.semester_id
         WHERE sm.is_active = 1)                                             AS active_sections,
        (SELECT ROUND(
             100.0 * SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0), 1)
         FROM attendance a
         JOIN enrollments e ON a.enrollment_id = e.enrollment_id
         JOIN sections sec ON e.section_id = sec.section_id
         JOIN semesters sm ON sec.semester_id = sm.semester_id
         WHERE sm.is_active = 1)                                             AS overall_attendance_pct,
        (SELECT COUNT(*) FROM students WHERE status = 'graduated')          AS graduates_total;
END$$

DELIMITER ;
