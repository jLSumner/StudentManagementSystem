-- Disable FK checks so we can DROP tables in any order without worrying about
-- dependency order. Re-enabled at the very end.
SET FOREIGN_KEY_CHECKS = 0;
SET SQL_MODE = 'STRICT_TRANS_TABLES,NO_ZERO_DATE,NO_ZERO_IN_DATE,ERROR_FOR_DIVISION_BY_ZERO';

CREATE DATABASE IF NOT EXISTS student_mgmt
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE student_mgmt;

-- grade_scale has to come first because the triggers that run on grades/enrollments
-- look up letter grades from it. If it's missing, those triggers will fail silently.
DROP TABLE IF EXISTS grade_scale;
CREATE TABLE grade_scale (
    scale_id      TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    letter_grade  VARCHAR(2)       NOT NULL,
    min_pct       DECIMAL(5,2)     NOT NULL,
    max_pct       DECIMAL(5,2)     NOT NULL,
    gpa_points    DECIMAL(3,2)     NOT NULL,
    PRIMARY KEY (scale_id),
    UNIQUE KEY uq_letter (letter_grade),
    CONSTRAINT chk_gs_range CHECK (min_pct <= max_pct)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
  COMMENT='Letter-grade scale used to derive GPA points from percentage';

DROP TABLE IF EXISTS departments;
CREATE TABLE departments (
    dept_id       SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    dept_code     VARCHAR(10)       NOT NULL,
    dept_name     VARCHAR(100)      NOT NULL,
    head_staff_id INT UNSIGNED      NULL,   -- FK to staff added below after staff is created
    created_at    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (dept_id),
    UNIQUE KEY uq_dept_code (dept_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS staff;
CREATE TABLE staff (
    staff_id      INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    staff_number  VARCHAR(20)       NOT NULL,
    first_name    VARCHAR(50)       NOT NULL,
    last_name     VARCHAR(50)       NOT NULL,
    email         VARCHAR(120)      NOT NULL,
    phone         VARCHAR(20)       NULL,
    dept_id       SMALLINT UNSIGNED NULL,
    role          ENUM('teacher','admin','advisor','department_head')
                                    NOT NULL DEFAULT 'teacher',
    hire_date     DATE              NOT NULL,
    is_active     TINYINT(1)        NOT NULL DEFAULT 1,
    created_at    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (staff_id),
    UNIQUE KEY uq_staff_number (staff_number),
    UNIQUE KEY uq_staff_email  (email),
    KEY idx_staff_dept (dept_id),
    CONSTRAINT fk_staff_dept
        FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- departments.head_staff_id references staff, but staff.dept_id references departments —
-- classic circular dependency. We create both tables first, then add this FK after.
ALTER TABLE departments
    ADD CONSTRAINT fk_dept_head
        FOREIGN KEY (head_staff_id) REFERENCES staff(staff_id)
        ON UPDATE CASCADE ON DELETE SET NULL;

DROP TABLE IF EXISTS courses;
CREATE TABLE courses (
    course_id     INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    course_code   VARCHAR(15)       NOT NULL,
    title         VARCHAR(150)      NOT NULL,
    description   TEXT              NULL,
    credits       TINYINT UNSIGNED  NOT NULL DEFAULT 3,
    dept_id       SMALLINT UNSIGNED NOT NULL,
    is_active     TINYINT(1)        NOT NULL DEFAULT 1,
    created_at    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (course_id),
    UNIQUE KEY uq_course_code (course_code),
    KEY idx_course_dept (dept_id),
    CONSTRAINT fk_course_dept
        FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS semesters;
CREATE TABLE semesters (
    semester_id   SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    semester_name VARCHAR(50)       NOT NULL,
    start_date    DATE              NOT NULL,
    end_date      DATE              NOT NULL,
    is_active     TINYINT(1)        NOT NULL DEFAULT 0,
    created_at    DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (semester_id),
    UNIQUE KEY uq_sem_name (semester_name),
    CONSTRAINT chk_sem_dates CHECK (start_date < end_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- A section is one delivery of a course in a specific semester by a specific teacher.
-- The same course can have multiple sections (e.g. CS101/01 and CS101/02).
DROP TABLE IF EXISTS sections;
CREATE TABLE sections (
    section_id      INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    course_id       INT UNSIGNED      NOT NULL,
    semester_id     SMALLINT UNSIGNED NOT NULL,
    staff_id        INT UNSIGNED      NULL,
    section_number  VARCHAR(5)        NOT NULL DEFAULT '01',
    room            VARCHAR(30)       NULL,
    max_capacity    TINYINT UNSIGNED  NOT NULL DEFAULT 30,
    schedule_days   SET('Mon','Tue','Wed','Thu','Fri','Sat','Sun') NULL,
    start_time      TIME              NULL,
    end_time        TIME              NULL,
    created_at      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (section_id),
    UNIQUE KEY uq_section (course_id, semester_id, section_number),
    KEY idx_sec_course  (course_id),
    KEY idx_sec_sem     (semester_id),
    CONSTRAINT fk_sec_course
        FOREIGN KEY (course_id)   REFERENCES courses(course_id)      ON UPDATE CASCADE,
    CONSTRAINT fk_sec_sem
        FOREIGN KEY (semester_id) REFERENCES semesters(semester_id)  ON UPDATE CASCADE,
    CONSTRAINT fk_sec_staff
        FOREIGN KEY (staff_id)    REFERENCES staff(staff_id)          ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS students;
CREATE TABLE students (
    student_id      INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    student_number  VARCHAR(20)       NOT NULL,
    first_name      VARCHAR(50)       NOT NULL,
    last_name       VARCHAR(50)       NOT NULL,
    email           VARCHAR(120)      NOT NULL,
    phone           VARCHAR(20)       NULL,
    date_of_birth   DATE              NULL,
    gender          ENUM('M','F','Other','Prefer not to say') NULL,
    address         TEXT              NULL,
    enrollment_date DATE              NOT NULL,
    graduation_date DATE              NULL,
    status          ENUM('active','inactive','graduated','suspended','withdrawn')
                                      NOT NULL DEFAULT 'active',
    cumulative_gpa  DECIMAL(4,3)      NOT NULL DEFAULT 0.000,
    total_credits   SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    advisor_id      INT UNSIGNED      NULL,
    created_at      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (student_id),
    UNIQUE KEY uq_student_number (student_number),
    UNIQUE KEY uq_student_email  (email),
    KEY idx_stu_status (status),
    KEY idx_stu_name   (last_name, first_name),
    CONSTRAINT fk_stu_advisor
        FOREIGN KEY (advisor_id) REFERENCES staff(staff_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- final_pct and final_grade are intentionally NULL until grades exist —
-- a 0% is a real grade; NULL means "not graded yet". Both are maintained by triggers.
DROP TABLE IF EXISTS enrollments;
CREATE TABLE enrollments (
    enrollment_id   INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    student_id      INT UNSIGNED  NOT NULL,
    section_id      INT UNSIGNED  NOT NULL,
    enrollment_date DATE          NOT NULL,
    status          ENUM('enrolled','dropped','withdrawn','completed')
                                  NOT NULL DEFAULT 'enrolled',
    final_pct       DECIMAL(5,2)  NULL COMMENT 'Weighted percentage, updated by trigger',
    final_grade     VARCHAR(2)    NULL COMMENT 'Letter grade derived from grade_scale',
    drop_date       DATE          NULL,
    drop_reason     VARCHAR(200)  NULL,
    created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (enrollment_id),
    UNIQUE KEY uq_enrollment (student_id, section_id),
    KEY idx_enr_student (student_id),
    KEY idx_enr_section (section_id),
    CONSTRAINT fk_enr_student
        FOREIGN KEY (student_id) REFERENCES students(student_id) ON UPDATE CASCADE,
    CONSTRAINT fk_enr_section
        FOREIGN KEY (section_id) REFERENCES sections(section_id) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS assessment_types;
CREATE TABLE assessment_types (
    type_id       TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    type_name     VARCHAR(50)      NOT NULL,
    description   VARCHAR(200)     NULL,
    PRIMARY KEY (type_id),
    UNIQUE KEY uq_type_name (type_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS assessments;
CREATE TABLE assessments (
    assessment_id   INT UNSIGNED      NOT NULL AUTO_INCREMENT,
    section_id      INT UNSIGNED      NOT NULL,
    type_id         TINYINT UNSIGNED  NOT NULL,
    title           VARCHAR(150)      NOT NULL,
    description     TEXT              NULL,
    max_score       DECIMAL(6,2)      NOT NULL DEFAULT 100.00,
    weight          DECIMAL(5,2)      NOT NULL DEFAULT 0.00
                    COMMENT 'Percentage weight in final grade (0-100)',
    due_date        DATE              NULL,
    created_at      DATETIME          NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (assessment_id),
    KEY idx_asmt_section (section_id),
    CONSTRAINT fk_asmt_section
        FOREIGN KEY (section_id) REFERENCES sections(section_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_asmt_type
        FOREIGN KEY (type_id) REFERENCES assessment_types(type_id)
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS grades;
CREATE TABLE grades (
    grade_id        INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    enrollment_id   INT UNSIGNED  NOT NULL,
    assessment_id   INT UNSIGNED  NOT NULL,
    score           DECIMAL(6,2)  NULL,
    submitted_date  DATE          NULL,
    graded_date     DATE          NULL,
    comments        TEXT          NULL,
    created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (grade_id),
    UNIQUE KEY uq_grade (enrollment_id, assessment_id),
    KEY idx_grd_enrollment (enrollment_id),
    CONSTRAINT fk_grd_enrollment
        FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_grd_assessment
        FOREIGN KEY (assessment_id) REFERENCES assessments(assessment_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DROP TABLE IF EXISTS attendance;
CREATE TABLE attendance (
    attendance_id   INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    enrollment_id   INT UNSIGNED  NOT NULL,
    attend_date     DATE          NOT NULL,
    status          ENUM('present','absent','late','excused')
                                  NOT NULL DEFAULT 'present',
    notes           VARCHAR(200)  NULL,
    recorded_by     INT UNSIGNED  NULL,
    created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (attendance_id),
    UNIQUE KEY uq_attendance (enrollment_id, attend_date),
    KEY idx_att_date   (attend_date),
    KEY idx_att_status (status),
    CONSTRAINT fk_att_enrollment
        FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_att_staff
        FOREIGN KEY (recorded_by) REFERENCES staff(staff_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- BIGINT here because audit tables tend to grow faster than you expect —
-- every grade change, every status update lands here.
DROP TABLE IF EXISTS audit_log;
CREATE TABLE audit_log (
    log_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    table_name  VARCHAR(50)     NOT NULL,
    record_id   INT UNSIGNED    NOT NULL,
    action      ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    old_data    JSON            NULL,
    new_data    JSON            NULL,
    changed_by  VARCHAR(100)    NULL,
    changed_at  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id),
    KEY idx_audit_table (table_name, record_id),
    KEY idx_audit_time  (changed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;
