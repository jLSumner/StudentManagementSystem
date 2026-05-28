USE student_mgmt;

DELIMITER $$

-- Only count 'enrolled' students against capacity — dropped students shouldn't
-- hold a seat. This fires before the INSERT, so if the section is full it raises
-- an error and the INSERT never happens.
DROP TRIGGER IF EXISTS trg_enrollment_before_insert$$
CREATE TRIGGER trg_enrollment_before_insert
    BEFORE INSERT ON enrollments
    FOR EACH ROW
BEGIN
    DECLARE v_enrolled   INT DEFAULT 0;
    DECLARE v_capacity   INT DEFAULT 0;

    SELECT max_capacity
    INTO   v_capacity
    FROM   sections
    WHERE  section_id = NEW.section_id;

    SELECT COUNT(*)
    INTO   v_enrolled
    FROM   enrollments
    WHERE  section_id = NEW.section_id
      AND  status = 'enrolled';

    IF v_enrolled >= v_capacity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot enroll: section has reached maximum capacity';
    END IF;
END$$

-- After any grade is inserted, recalculate the enrollment's weighted percentage.
-- Formula: SUM( (score/max_score) * weight ) / SUM(weight) * 100
-- We skip the update entirely when score is NULL — a placeholder row with no score
-- shouldn't drag the average down.
DROP TRIGGER IF EXISTS trg_grade_after_insert$$
CREATE TRIGGER trg_grade_after_insert
    AFTER INSERT ON grades
    FOR EACH ROW
BEGIN
    DECLARE v_pct        DECIMAL(5,2);
    DECLARE v_letter     VARCHAR(2);
    DECLARE v_total_wt   DECIMAL(7,2);

    IF NEW.score IS NOT NULL THEN
        SELECT SUM(a.weight)
        INTO   v_total_wt
        FROM   assessments a
        WHERE  a.section_id = (SELECT section_id FROM enrollments WHERE enrollment_id = NEW.enrollment_id);

        IF v_total_wt > 0 THEN
            SELECT ROUND(
                       SUM((g.score / a.max_score) * a.weight) / v_total_wt * 100,
                   2)
            INTO   v_pct
            FROM   grades g
            JOIN   assessments a ON g.assessment_id = a.assessment_id
            WHERE  g.enrollment_id = NEW.enrollment_id
              AND  g.score IS NOT NULL;
        END IF;

        SELECT letter_grade
        INTO   v_letter
        FROM   grade_scale
        WHERE  v_pct BETWEEN min_pct AND max_pct
        ORDER BY min_pct DESC
        LIMIT  1;

        UPDATE enrollments
        SET    final_pct   = v_pct,
               final_grade = v_letter
        WHERE  enrollment_id = NEW.enrollment_id;
    END IF;
END$$

-- Same recalculation as above, but triggered on grade updates (e.g. re-grading).
-- Unlike the INSERT version we always recalculate — if a score gets corrected we
-- need the new weighted average regardless of whether the new value is NULL.
DROP TRIGGER IF EXISTS trg_grade_after_update$$
CREATE TRIGGER trg_grade_after_update
    AFTER UPDATE ON grades
    FOR EACH ROW
BEGIN
    DECLARE v_pct       DECIMAL(5,2);
    DECLARE v_letter    VARCHAR(2);
    DECLARE v_total_wt  DECIMAL(7,2);

    SELECT SUM(a.weight)
    INTO   v_total_wt
    FROM   assessments a
    WHERE  a.section_id = (SELECT section_id FROM enrollments WHERE enrollment_id = NEW.enrollment_id);

    IF v_total_wt > 0 THEN
        SELECT ROUND(
                   SUM((g.score / a.max_score) * a.weight) / v_total_wt * 100,
               2)
        INTO   v_pct
        FROM   grades g
        JOIN   assessments a ON g.assessment_id = a.assessment_id
        WHERE  g.enrollment_id = NEW.enrollment_id
          AND  g.score IS NOT NULL;
    END IF;

    SELECT letter_grade
    INTO   v_letter
    FROM   grade_scale
    WHERE  v_pct BETWEEN min_pct AND max_pct
    ORDER BY min_pct DESC
    LIMIT  1;

    UPDATE enrollments
    SET    final_pct   = v_pct,
           final_grade = v_letter
    WHERE  enrollment_id = NEW.enrollment_id;
END$$

-- When an enrollment's grade or status changes, recalculate the student's cumulative GPA.
-- We only count enrollments with status='completed' — an in-progress course shouldn't
-- affect the official GPA yet. NULLIF prevents division-by-zero when a student has
-- no completed credits.
DROP TRIGGER IF EXISTS trg_enrollment_after_update$$
CREATE TRIGGER trg_enrollment_after_update
    AFTER UPDATE ON enrollments
    FOR EACH ROW
BEGIN
    DECLARE v_gpa     DECIMAL(4,3);
    DECLARE v_credits SMALLINT UNSIGNED;

    IF (COALESCE(NEW.final_grade, '') <> COALESCE(OLD.final_grade, ''))
        OR (NEW.status <> OLD.status) THEN

        SELECT ROUND(SUM(gs.gpa_points * c.credits) / NULLIF(SUM(c.credits), 0), 3),
               COALESCE(SUM(c.credits), 0)
        INTO   v_gpa, v_credits
        FROM   enrollments  e
        JOIN   sections     s  ON e.section_id   = s.section_id
        JOIN   courses      c  ON s.course_id     = c.course_id
        JOIN   grade_scale  gs ON e.final_grade   = gs.letter_grade
        WHERE  e.student_id  = NEW.student_id
          AND  e.status       = 'completed'
          AND  e.final_grade  IS NOT NULL;

        UPDATE students
        SET    cumulative_gpa = COALESCE(v_gpa, 0.000),
               total_credits  = COALESCE(v_credits, 0)
        WHERE  student_id = NEW.student_id;
    END IF;
END$$

-- Log every new student to the audit trail. We store a JSON snapshot so we know
-- exactly what was created, even if the record is later modified.
DROP TRIGGER IF EXISTS trg_student_after_insert$$
CREATE TRIGGER trg_student_after_insert
    AFTER INSERT ON students
    FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, record_id, action, new_data)
    VALUES (
        'students',
        NEW.student_id,
        'INSERT',
        JSON_OBJECT(
            'student_number', NEW.student_number,
            'first_name',     NEW.first_name,
            'last_name',      NEW.last_name,
            'email',          NEW.email,
            'status',         NEW.status
        )
    );
END$$

-- Only log meaningful changes — status, email, and advisor reassignments.
-- Logging every field on every UPDATE would make the audit table huge and hard to read.
DROP TRIGGER IF EXISTS trg_student_after_update$$
CREATE TRIGGER trg_student_after_update
    AFTER UPDATE ON students
    FOR EACH ROW
BEGIN
    IF (NEW.status     <> OLD.status)
    OR (NEW.email      <> OLD.email)
    OR (COALESCE(NEW.advisor_id, 0) <> COALESCE(OLD.advisor_id, 0)) THEN
        INSERT INTO audit_log (table_name, record_id, action, old_data, new_data)
        VALUES (
            'students',
            NEW.student_id,
            'UPDATE',
            JSON_OBJECT(
                'status',     OLD.status,
                'email',      OLD.email,
                'advisor_id', OLD.advisor_id
            ),
            JSON_OBJECT(
                'status',     NEW.status,
                'email',      NEW.email,
                'advisor_id', NEW.advisor_id
            )
        );
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_enrollment_after_update_audit$$
CREATE TRIGGER trg_enrollment_after_update_audit
    AFTER UPDATE ON enrollments
    FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status THEN
        INSERT INTO audit_log (table_name, record_id, action, old_data, new_data)
        VALUES (
            'enrollments',
            NEW.enrollment_id,
            'UPDATE',
            JSON_OBJECT('status', OLD.status, 'final_grade', OLD.final_grade),
            JSON_OBJECT('status', NEW.status, 'final_grade', NEW.final_grade,
                        'drop_reason', NEW.drop_reason)
        );
    END IF;
END$$

-- Enforce the one-active-semester rule. You can't accidentally activate a new semester
-- while the previous one is still open — that would cause all the active-semester
-- queries in stored procs and views to return doubled results.
DROP TRIGGER IF EXISTS trg_semester_before_update$$
CREATE TRIGGER trg_semester_before_update
    BEFORE UPDATE ON semesters
    FOR EACH ROW
BEGIN
    DECLARE v_count INT;

    IF NEW.is_active = 1 AND OLD.is_active = 0 THEN
        SELECT COUNT(*)
        INTO   v_count
        FROM   semesters
        WHERE  is_active = 1
          AND  semester_id <> NEW.semester_id;

        IF v_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Another semester is already active. Deactivate it first.';
        END IF;
    END IF;
END$$

DELIMITER ;
