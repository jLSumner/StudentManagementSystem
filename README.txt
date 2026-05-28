====================================================
  Student Management System  v1.0.0
====================================================

REQUIREMENTS
------------
  - Windows 10 / 11  (64-bit)
  - MySQL 8.x  OR  MariaDB 10.x  (must be running)
  - PHP 8.x  (bundled in the php\ folder — no install needed)

The php\ folder contains a portable PHP 8.3 build.
No installation is required; it runs directly from this folder.


FIRST-TIME SETUP
----------------
  1. Make sure your MySQL server is running.

  2. Double-click  setup.bat
     You will be prompted for:
       - MySQL host    (default: localhost)
       - MySQL port    (default: 3306)
       - MySQL user    (default: root)
       - MySQL password

     The setup script will:
       * Create the student_mgmt database
       * Load all tables, triggers, stored procedures, views
       * Insert 30 sample students with grades and attendance
       * Update dashboard\config.php with your credentials

  3. Double-click  start.bat
     This starts the PHP web server and opens your browser at:
       http://localhost:4500


DAILY USE
---------
  Start the dashboard:   start.bat
  Stop  the dashboard:   stop.bat  (or close the terminal window)


DASHBOARD PAGES
---------------
  /               Dashboard with KPI cards and charts
  /students.php   Student list with search and filters
  /student_detail Student profile, transcript, grades, attendance
  /courses.php    Course and section browser
  /grades.php     Grade book per section
  /attendance.php Attendance tracker and grid
  /reports.php    6 built-in reports (at-risk, top students, etc.)


DATABASE OBJECTS
----------------
  Tables        : 13  (fully normalised, 3NF)
  Triggers      :  8  (capacity check, auto-grade, auto-GPA, audit log)
  Stored Procs  : 12  (enroll, drop, transcript, at-risk, KPIs, ...)
  Views         :  6  (student summary, enrollment detail, attendance, ...)


FOLDER STRUCTURE
----------------
  database\       SQL scripts (run in order by setup.bat)
  dashboard\      PHP web application
  php\            Portable PHP 8.3 runtime
  setup.bat       First-time setup wizard
  setup.ps1       Setup logic (called by setup.bat)
  start.bat       Start the web server + open browser
  stop.bat        Stop the web server
  ERD.md          Entity-relationship diagram and schema reference


RE-RUNNING SETUP
----------------
  If you need to re-install the database (e.g. on a new MySQL server),
  run setup.bat again.  It will DROP and recreate student_mgmt.


CHANGING PORT
-------------
  Edit start.bat and change 4500 to your preferred port.
  Then update dashboard\config.php if needed.

====================================================
