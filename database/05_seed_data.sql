USE student_mgmt;

INSERT INTO grade_scale (letter_grade, min_pct, max_pct, gpa_points) VALUES
('A+', 97.00, 100.00, 4.00),
('A',  93.00,  96.99, 4.00),
('A-', 90.00,  92.99, 3.70),
('B+', 87.00,  89.99, 3.30),
('B',  83.00,  86.99, 3.00),
('B-', 80.00,  82.99, 2.70),
('C+', 77.00,  79.99, 2.30),
('C',  73.00,  76.99, 2.00),
('C-', 70.00,  72.99, 1.70),
('D+', 67.00,  69.99, 1.30),
('D',  63.00,  66.99, 1.00),
('D-', 60.00,  62.99, 0.70),
('F',   0.00,  59.99, 0.00);

INSERT INTO assessment_types (type_name, description) VALUES
('Quiz',         'Short in-class test'),
('Midterm Exam', 'Mid-semester examination'),
('Final Exam',   'End-of-semester examination'),
('Assignment',   'Take-home or lab assignment'),
('Project',      'Group or individual project'),
('Participation','Class participation grade');

INSERT INTO departments (dept_code, dept_name) VALUES
('CS',   'Computer Science'),
('MATH', 'Mathematics'),
('ENG',  'English & Literature'),
('BUS',  'Business Administration'),
('SCI',  'Natural Sciences');

INSERT INTO staff (staff_number, first_name, last_name, email, phone, dept_id, role, hire_date) VALUES
('STF-001', 'Alice',   'Thornton',  'a.thornton@college.edu',   '555-0101', 1, 'department_head', '2015-08-01'),
('STF-002', 'Robert',  'Galvez',    'r.galvez@college.edu',     '555-0102', 1, 'teacher',         '2017-01-15'),
('STF-003', 'Diana',   'Pemberton', 'd.pemberton@college.edu',  '555-0103', 2, 'department_head', '2013-09-01'),
('STF-004', 'Marcus',  'Holloway',  'm.holloway@college.edu',   '555-0104', 2, 'teacher',         '2018-02-20'),
('STF-005', 'Sarah',   'Navarro',   's.navarro@college.edu',    '555-0105', 3, 'department_head', '2014-07-15'),
('STF-006', 'James',   'Whitfield', 'j.whitfield@college.edu',  '555-0106', 3, 'teacher',         '2020-09-01'),
('STF-007', 'Elena',   'Vasquez',   'e.vasquez@college.edu',    '555-0107', 4, 'department_head', '2012-01-10'),
('STF-008', 'Kevin',   'Okafor',    'k.okafor@college.edu',     '555-0108', 4, 'teacher',         '2019-08-15'),
('STF-009', 'Patricia','Chen',      'p.chen@college.edu',       '555-0109', 5, 'department_head', '2016-03-01'),
('STF-010', 'Daniel',  'Foster',    'd.foster@college.edu',     '555-0110', 5, 'teacher',         '2021-01-05'),
('STF-011', 'Grace',   'Simmons',   'g.simmons@college.edu',    '555-0111', 1, 'advisor',         '2018-06-01'),
('STF-012', 'Thomas',  'Reid',      't.reid@college.edu',       '555-0112', 2, 'advisor',         '2019-06-01');

-- departments.head_staff_id has a FK to staff, so we can only set it now that
-- staff rows exist. Trying to put it in the INSERT above would fail.
UPDATE departments SET head_staff_id = 1  WHERE dept_id = 1;
UPDATE departments SET head_staff_id = 3  WHERE dept_id = 2;
UPDATE departments SET head_staff_id = 5  WHERE dept_id = 3;
UPDATE departments SET head_staff_id = 7  WHERE dept_id = 4;
UPDATE departments SET head_staff_id = 9  WHERE dept_id = 5;

INSERT INTO courses (course_code, title, description, credits, dept_id) VALUES
('CS101',  'Introduction to Programming',     'Python fundamentals and problem-solving.',                3, 1),
('CS201',  'Data Structures & Algorithms',    'Arrays, linked lists, trees, sorting, searching.',       3, 1),
('CS301',  'Database Systems',                'Relational model, SQL, normalisation, transactions.',     3, 1),
('CS401',  'Software Engineering',            'SDLC, Agile, design patterns, version control.',         3, 1),
('MATH101','Calculus I',                       'Limits, derivatives, applications.',                     4, 2),
('MATH201','Linear Algebra',                  'Vectors, matrices, eigenvalues.',                        3, 2),
('MATH301','Discrete Mathematics',            'Logic, sets, graph theory, combinatorics.',               3, 2),
('ENG101', 'Academic Writing',                'Essay structure, research writing, APA citation.',        3, 3),
('ENG201', 'Literature Survey',               'Genres and movements in world literature.',               3, 3),
('BUS101', 'Principles of Management',        'Planning, organising, leading, controlling.',             3, 4),
('BUS201', 'Financial Accounting',            'Journal entries, ledgers, balance sheets.',               3, 4),
('SCI101', 'General Biology',                 'Cell biology, genetics, ecology.',                        4, 5),
('SCI201', 'Chemistry Fundamentals',          'Atomic structure, bonding, reactions.',                   4, 5);

INSERT INTO semesters (semester_name, start_date, end_date, is_active) VALUES
('Fall 2024',   '2024-09-02', '2024-12-20', 0),
('Spring 2025', '2025-01-13', '2025-05-09', 0),
('Fall 2025',   '2025-09-01', '2025-12-19', 0),
('Spring 2026', '2026-01-12', '2026-05-08', 1);

-- Spring 2026 is semester_id = 4
INSERT INTO sections (course_id, semester_id, staff_id, section_number, room, max_capacity, schedule_days, start_time, end_time) VALUES
(1, 4, 2,  '01', 'Room 101', 30, 'Mon,Wed,Fri', '09:00:00', '09:50:00'),
(1, 4, 2,  '02', 'Room 101', 30, 'Tue,Thu',     '10:00:00', '11:15:00'),
(2, 4, 1,  '01', 'Room 102', 28, 'Mon,Wed',     '11:00:00', '12:15:00'),
(3, 4, 1,  '01', 'Lab 201',  25, 'Tue,Thu',     '14:00:00', '15:15:00'),
(4, 4, 2,  '01', 'Room 103', 30, 'Mon,Wed,Fri', '13:00:00', '13:50:00'),
(5, 4, 4,  '01', 'Room 201', 35, 'Mon,Wed,Fri', '08:00:00', '08:50:00'),
(6, 4, 3,  '01', 'Room 202', 30, 'Tue,Thu',     '09:00:00', '10:15:00'),
(7, 4, 4,  '01', 'Room 203', 30, 'Mon,Wed',     '14:00:00', '15:15:00'),
(8, 4, 6,  '01', 'Room 301', 25, 'Mon,Wed,Fri', '10:00:00', '10:50:00'),
(9, 4, 5,  '01', 'Room 302', 25, 'Tue,Thu',     '11:00:00', '12:15:00'),
(10, 4, 8, '01', 'Room 401', 35, 'Mon,Wed,Fri', '11:00:00', '11:50:00'),
(11, 4, 7, '01', 'Room 402', 30, 'Tue,Thu',     '13:00:00', '14:15:00'),
(12, 4, 10,'01', 'Lab 501',  28, 'Mon,Wed,Fri', '14:00:00', '14:50:00'),
(13, 4, 9, '01', 'Lab 502',  25, 'Tue,Thu',     '15:00:00', '16:15:00');

INSERT INTO students (student_number, first_name, last_name, email, phone, date_of_birth, gender, address, enrollment_date, status, advisor_id) VALUES
('STU2024000001','Emma',      'Johnson',    'emma.johnson@student.edu',    '555-1001','2002-03-15','F','123 Maple St, Springfield',  '2024-09-02','active',11),
('STU2024000002','Liam',      'Williams',   'liam.williams@student.edu',   '555-1002','2001-07-22','M','456 Oak Ave, Springfield',    '2024-09-02','active',11),
('STU2024000003','Olivia',    'Brown',      'olivia.brown@student.edu',    '555-1003','2003-01-10','F','789 Pine Rd, Springfield',    '2024-09-02','active',11),
('STU2024000004','Noah',      'Jones',      'noah.jones@student.edu',      '555-1004','2002-11-05','M','321 Elm St, Springfield',     '2024-09-02','active',12),
('STU2024000005','Ava',       'Garcia',     'ava.garcia@student.edu',      '555-1005','2003-06-18','F','654 Cedar Ave, Springfield',  '2024-09-02','active',12),
('STU2024000006','William',   'Martinez',   'william.martinez@student.edu','555-1006','2001-09-30','M','987 Birch Ln, Springfield',   '2024-09-02','active',11),
('STU2024000007','Sophia',    'Davis',      'sophia.davis@student.edu',    '555-1007','2002-04-12','F','246 Walnut Dr, Springfield',  '2024-09-02','active',12),
('STU2024000008','James',     'Rodriguez',  'james.rodriguez@student.edu', '555-1008','2001-12-28','M','135 Ash St, Springfield',     '2024-09-02','active',11),
('STU2024000009','Isabella',  'Wilson',     'isabella.wilson@student.edu', '555-1009','2003-08-14','F','579 Chestnut Rd, Springfield', '2024-09-02','active',12),
('STU2024000010','Benjamin',  'Anderson',   'ben.anderson@student.edu',    '555-1010','2002-02-20','M','864 Spruce Ct, Springfield',   '2024-09-02','active',11),
('STU2025000001','Mia',       'Thomas',     'mia.thomas@student.edu',      '555-1011','2003-05-07','F','11 Riverside Dr, Springfield', '2025-01-13','active',12),
('STU2025000002','Ethan',     'Taylor',     'ethan.taylor@student.edu',    '555-1012','2002-10-01','M','22 Lakewood Ln, Springfield',  '2025-01-13','active',11),
('STU2025000003','Charlotte', 'Moore',      'charlotte.moore@student.edu', '555-1013','2004-03-25','F','33 Hilltop Ave, Springfield',  '2025-01-13','active',12),
('STU2025000004','Alexander', 'Jackson',    'alex.jackson@student.edu',    '555-1014','2003-07-19','M','44 Valley Rd, Springfield',    '2025-01-13','active',11),
('STU2025000005','Amelia',    'White',      'amelia.white@student.edu',    '555-1015','2002-12-08','F','55 Summit Blvd, Springfield',  '2025-01-13','active',12),
('STU2025000006','Michael',   'Harris',     'michael.harris@student.edu',  '555-1016','2001-04-16','M','66 Park Place, Springfield',   '2025-01-13','active',11),
('STU2025000007','Harper',    'Martin',     'harper.martin@student.edu',   '555-1017','2003-09-03','F','77 Forest Way, Springfield',   '2025-01-13','active',12),
('STU2025000008','Daniel',    'Thompson',   'daniel.thompson@student.edu', '555-1018','2002-06-27','M','88 Meadow Ct, Springfield',    '2025-01-13','active',11),
('STU2025000009','Evelyn',    'Garcia',     'evelyn.garcia@student.edu',   '555-1019','2003-11-13','F','99 Orchard Ln, Springfield',   '2025-01-13','active',12),
('STU2025000010','Matthew',   'Martinez',   'matthew.martinez@student.edu','555-1020','2001-01-31','M','10 Garden St, Springfield',    '2025-01-13','active',11),
('STU2025000011','Abigail',   'Robinson',   'abigail.robinson@student.edu','555-1021','2002-08-09','F','12 Bluebell Rd, Springfield',  '2025-01-13','active',12),
('STU2025000012','Henry',     'Clark',      'henry.clark@student.edu',     '555-1022','2003-04-22','M','14 Redwood Dr, Springfield',   '2025-01-13','active',11),
('STU2025000013','Sofia',     'Lewis',      'sofia.lewis@student.edu',     '555-1023','2001-10-17','F','16 Pinecrest Ct, Springfield', '2025-01-13','active',12),
('STU2025000014','Jackson',   'Lee',        'jackson.lee@student.edu',     '555-1024','2002-07-04','M','18 Willowbrook, Springfield',  '2025-01-13','active',11),
('STU2025000015','Scarlett',  'Walker',     'scarlett.walker@student.edu', '555-1025','2003-02-14','F','20 Fernwood Ln, Springfield',  '2025-01-13','active',12),
('STU2025000016','Sebastian', 'Hall',       'sebastian.hall@student.edu',  '555-1026','2001-06-11','M','22 Briarwood Ct, Springfield', '2025-01-13','active',11),
('STU2025000017','Victoria',  'Allen',      'victoria.allen@student.edu',  '555-1027','2002-09-29','F','24 Cedarbrook Ave, Springfield','2025-01-13','active',12),
('STU2025000018','Owen',      'Young',      'owen.young@student.edu',      '555-1028','2003-12-06','M','26 Maplewood Rd, Springfield', '2025-01-13','active',11),
('STU2025000019','Luna',      'Hernandez',  'luna.hernandez@student.edu',  '555-1029','2001-03-18','F','28 Oakdale St, Springfield',   '2025-01-13','active',12),
('STU2025000020','Elijah',    'King',       'elijah.king@student.edu',     '555-1030','2002-05-23','M','30 Aspen Way, Springfield',    '2025-01-13','active',11);

INSERT INTO assessments (section_id, type_id, title, max_score, weight, due_date) VALUES
(1, 1, 'Quiz 1: Variables & Types',     20, 10, '2026-02-06'),
(1, 1, 'Quiz 2: Control Flow',          20, 10, '2026-02-27'),
(1, 4, 'Assignment 1: Calculator App',  100, 15, '2026-03-13'),
(1, 2, 'Midterm Exam',                  100, 25, '2026-03-20'),
(1, 4, 'Assignment 2: File I/O',        100, 15, '2026-04-17'),
(1, 3, 'Final Exam',                    100, 25, '2026-05-01');

INSERT INTO assessments (section_id, type_id, title, max_score, weight, due_date) VALUES
(6, 1, 'Quiz 1: Limits',                25, 10, '2026-02-09'),
(6, 1, 'Quiz 2: Derivatives',           25, 10, '2026-03-02'),
(6, 2, 'Midterm Exam',                  100, 30, '2026-03-23'),
(6, 4, 'Problem Set 1',                 50, 10, '2026-04-06'),
(6, 3, 'Final Exam',                    100, 40, '2026-05-04');

INSERT INTO assessments (section_id, type_id, title, max_score, weight, due_date) VALUES
(11, 1, 'Quiz 1: Management Theories',   20, 10, '2026-02-10'),
(11, 4, 'Case Study Report',             100, 20, '2026-03-10'),
(11, 2, 'Midterm Exam',                  100, 25, '2026-03-24'),
(11, 5, 'Group Project: Business Plan',  100, 25, '2026-04-21'),
(11, 3, 'Final Exam',                    100, 20, '2026-05-05');

INSERT INTO enrollments (student_id, section_id, enrollment_date, status) VALUES
(1,  1,  '2026-01-12', 'enrolled'),
(1,  6,  '2026-01-12', 'enrolled'),
(1,  9,  '2026-01-12', 'enrolled'),
(2,  1,  '2026-01-12', 'enrolled'),
(2,  7,  '2026-01-12', 'enrolled'),
(2,  11, '2026-01-12', 'enrolled'),
(3,  2,  '2026-01-12', 'enrolled'),
(3,  6,  '2026-01-12', 'enrolled'),
(3,  8,  '2026-01-12', 'enrolled'),
(4,  1,  '2026-01-12', 'enrolled'),
(4,  6,  '2026-01-12', 'enrolled'),
(4,  11, '2026-01-12', 'enrolled'),
(5,  2,  '2026-01-12', 'enrolled'),
(5,  7,  '2026-01-12', 'enrolled'),
(5,  9,  '2026-01-12', 'enrolled'),
(6,  3,  '2026-01-12', 'enrolled'),
(6,  6,  '2026-01-12', 'enrolled'),
(6,  13, '2026-01-12', 'enrolled'),
(7,  1,  '2026-01-12', 'enrolled'),
(7,  8,  '2026-01-12', 'enrolled'),
(7,  11, '2026-01-12', 'enrolled'),
(8,  4,  '2026-01-12', 'enrolled'),
(8,  6,  '2026-01-12', 'enrolled'),
(8,  12, '2026-01-12', 'enrolled'),
(9,  2,  '2026-01-12', 'enrolled'),
(9,  8,  '2026-01-12', 'enrolled'),
(9,  13, '2026-01-12', 'enrolled'),
(10, 1,  '2026-01-12', 'enrolled'),
(10, 7,  '2026-01-12', 'enrolled'),
(10, 12, '2026-01-12', 'enrolled'),
(11, 5,  '2026-01-12', 'enrolled'),
(11, 11, '2026-01-12', 'enrolled'),
(12, 1,  '2026-01-12', 'enrolled'),
(12, 6,  '2026-01-12', 'enrolled'),
(13, 3,  '2026-01-12', 'enrolled'),
(13, 8,  '2026-01-12', 'enrolled'),
(14, 4,  '2026-01-12', 'enrolled'),
(14, 11, '2026-01-12', 'enrolled'),
(15, 2,  '2026-01-12', 'enrolled'),
(15, 9,  '2026-01-12', 'enrolled'),
(16, 1,  '2026-01-12', 'enrolled'),
(16, 6,  '2026-01-12', 'enrolled'),
(16, 14, '2026-01-12', 'enrolled'),
(17, 2,  '2026-01-12', 'enrolled'),
(17, 7,  '2026-01-13', 'dropped'),
(18, 5,  '2026-01-12', 'enrolled'),
(18, 6,  '2026-01-12', 'enrolled'),
(19, 1,  '2026-01-12', 'enrolled'),
(19, 8,  '2026-01-12', 'enrolled'),
(20, 3,  '2026-01-12', 'enrolled'),
(20, 11, '2026-01-12', 'enrolled');

UPDATE enrollments SET drop_date = '2026-01-13', drop_reason = 'Schedule conflict'
WHERE student_id = 17 AND section_id = 7;

-- We can't do `INSERT INTO grades VALUES ((SELECT enrollment_id FROM enrollments ...), ...)`
-- because MySQL won't let a subquery reference the same table that a trigger on grades is
-- also modifying (the grade trigger updates enrollments, which references enrollments in the
-- subquery — MySQL sees this as a circular dependency and errors out with 1442).
-- Pre-fetching the IDs into session variables sidesteps the issue entirely.
SET @e1_1  = (SELECT enrollment_id FROM enrollments WHERE student_id=1  AND section_id=1);
SET @e2_1  = (SELECT enrollment_id FROM enrollments WHERE student_id=2  AND section_id=1);
SET @e4_1  = (SELECT enrollment_id FROM enrollments WHERE student_id=4  AND section_id=1);
SET @e7_1  = (SELECT enrollment_id FROM enrollments WHERE student_id=7  AND section_id=1);
SET @e10_1 = (SELECT enrollment_id FROM enrollments WHERE student_id=10 AND section_id=1);
SET @e12_1 = (SELECT enrollment_id FROM enrollments WHERE student_id=12 AND section_id=1);
SET @e16_1 = (SELECT enrollment_id FROM enrollments WHERE student_id=16 AND section_id=1);
SET @e19_1 = (SELECT enrollment_id FROM enrollments WHERE student_id=19 AND section_id=1);

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e1_1, 1, 18, '2026-02-07'), (@e1_1, 2, 17, '2026-02-28'),
(@e1_1, 3, 91, '2026-03-15'), (@e1_1, 4, 88, '2026-03-22');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e2_1, 1, 15, '2026-02-07'), (@e2_1, 2, 14, '2026-02-28'),
(@e2_1, 3, 75, '2026-03-15'), (@e2_1, 4, 72, '2026-03-22');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e4_1, 1, 20, '2026-02-07'), (@e4_1, 2, 19, '2026-02-28'),
(@e4_1, 3, 97, '2026-03-15'), (@e4_1, 4, 95, '2026-03-22');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e7_1, 1, 16, '2026-02-07'), (@e7_1, 2, 15, '2026-02-28'),
(@e7_1, 3, 82, '2026-03-15');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e10_1, 1, 12, '2026-02-07'), (@e10_1, 2, 11, '2026-02-28'),
(@e10_1, 3, 65, '2026-03-15');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e12_1, 1, 19, '2026-02-07'), (@e12_1, 2, 18, '2026-02-28');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e16_1, 1, 17, '2026-02-07');

INSERT INTO grades (enrollment_id, assessment_id, score, graded_date) VALUES
(@e19_1, 1, 14, '2026-02-07'), (@e19_1, 2, 13, '2026-02-28');

-- Same session-variable trick for attendance — the attendance table itself doesn't
-- have the trigger issue, but we keep the pattern consistent for clarity.
INSERT INTO attendance (enrollment_id, attend_date, status, recorded_by) VALUES
(@e1_1, '2026-01-14','present',2), (@e1_1, '2026-01-16','present',2),
(@e1_1, '2026-01-21','present',2), (@e1_1, '2026-01-23','present',2),
(@e1_1, '2026-01-28','present',2), (@e1_1, '2026-02-04','present',2),
(@e1_1, '2026-02-11','present',2),
(@e2_1, '2026-01-14','present',2), (@e2_1, '2026-01-16','absent', 2),
(@e2_1, '2026-01-21','present',2), (@e2_1, '2026-01-28','present',2),
(@e2_1, '2026-02-04','present',2),
(@e4_1, '2026-01-14','present',2), (@e4_1, '2026-01-16','present',2),
(@e4_1, '2026-01-21','present',2), (@e4_1, '2026-01-28','present',2),
(@e4_1, '2026-02-04','present',2), (@e4_1, '2026-02-11','present',2),
-- Benjamin has three absences in the first few weeks — he'll show as at-risk
(@e10_1, '2026-01-14','absent', 2), (@e10_1, '2026-01-16','absent', 2),
(@e10_1, '2026-01-21','present',2), (@e10_1, '2026-01-28','late',   2),
(@e10_1, '2026-02-04','absent', 2);
