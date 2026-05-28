<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Courses & Sections';

$sem_filter = (int)($_GET['sem']  ?? 0);
$dept_filter= (int)($_GET['dept'] ?? 0);

$semesters = db_all("SELECT semester_id, semester_name, is_active FROM semesters ORDER BY start_date DESC");
$depts     = db_all("SELECT dept_id, dept_name FROM departments ORDER BY dept_name");

// Default to the active semester so users don't land on an empty page
if (!$sem_filter) {
    foreach ($semesters as $s) {
        if ($s['is_active']) { $sem_filter = (int)$s['semester_id']; break; }
    }
}

$where  = ['1=1'];
$params = [];
if ($sem_filter)  { $where[] = "ss.semester_id = ?"; $params[] = $sem_filter; }
if ($dept_filter) { $where[] = "c.dept_id = ?";      $params[] = $dept_filter; }

$whereStr = implode(' AND ', $where);

$sections = db_all("
    SELECT ss.section_id, ss.section_number, ss.room, ss.max_capacity,
           ss.schedule_days, ss.start_time, ss.end_time,
           c.course_code, c.title AS course_title, c.credits,
           d.dept_name, sm.semester_name, sm.is_active,
           CONCAT(st.first_name,' ',st.last_name) AS instructor,
           COUNT(DISTINCT CASE WHEN e.status='enrolled' THEN e.enrollment_id END)  AS enrolled,
           COUNT(DISTINCT CASE WHEN e.status='dropped'  THEN e.enrollment_id END)  AS dropped,
           ROUND(AVG(CASE WHEN e.status IN ('enrolled','completed') THEN e.final_pct END),1) AS avg_grade
    FROM sections ss
    JOIN courses c ON ss.course_id = c.course_id
    JOIN semesters sm ON ss.semester_id = sm.semester_id
    JOIN departments d ON c.dept_id = d.dept_id
    LEFT JOIN staff st ON ss.staff_id = st.staff_id
    LEFT JOIN enrollments e ON e.section_id = ss.section_id
    WHERE {$whereStr}
    GROUP BY ss.section_id, st.staff_id, c.course_id, d.dept_id, sm.semester_id
    ORDER BY d.dept_name, c.course_code, ss.section_number
", $params);

include __DIR__ . '/includes/header.php';
?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <h1 class="h3 fw-bold mb-0">Courses &amp; Sections</h1>
</div>

<form method="get" class="card border-0 shadow-sm mb-4">
    <div class="card-body">
        <div class="row g-2 align-items-end">
            <div class="col-md-4">
                <label class="form-label small fw-semibold mb-1">Semester</label>
                <select name="sem" class="form-select form-select-sm">
                    <?php foreach ($semesters as $s): ?>
                    <option value="<?= $s['semester_id'] ?>" <?= $sem_filter==$s['semester_id']?'selected':'' ?>>
                        <?= h($s['semester_name']) ?><?= $s['is_active'] ? ' (Active)' : '' ?>
                    </option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-3">
                <label class="form-label small fw-semibold mb-1">Department</label>
                <select name="dept" class="form-select form-select-sm">
                    <option value="0">All Departments</option>
                    <?php foreach ($depts as $d): ?>
                    <option value="<?= $d['dept_id'] ?>" <?= $dept_filter==$d['dept_id']?'selected':'' ?>><?= h($d['dept_name']) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-2">
                <button type="submit" class="btn btn-primary btn-sm">
                    <i class="bi bi-search me-1"></i>Filter
                </button>
            </div>
        </div>
    </div>
</form>

<?php
$current_dept = '';
foreach ($sections as $sec):
    if ($sec['dept_name'] !== $current_dept):
        if ($current_dept !== '') echo '</div>';
        $current_dept = $sec['dept_name'];
?>
<h5 class="fw-semibold text-secondary mt-4 mb-3">
    <i class="bi bi-building me-1"></i><?= h($sec['dept_name']) ?>
</h5>
<div class="row g-3">
<?php endif; ?>
    <div class="col-md-6 col-xl-4">
        <div class="card border-0 shadow-sm h-100 <?= $sec['is_active'] ? 'border-start border-3 border-primary' : '' ?>">
            <div class="card-header bg-transparent d-flex justify-content-between align-items-start">
                <div>
                    <span class="fw-bold font-monospace"><?= h($sec['course_code']) ?></span>
                    <span class="text-muted small ms-1">/ <?= h($sec['section_number']) ?></span>
                    <div class="small text-muted"><?= h($sec['course_title']) ?></div>
                </div>
                <span class="badge bg-light text-dark border"><?= (int)$sec['credits'] ?> cr</span>
            </div>
            <div class="card-body py-2">
                <div class="row g-0 small text-center mb-2">
                    <div class="col border-end">
                        <div class="fw-bold text-primary"><?= (int)$sec['enrolled'] ?></div>
                        <div class="text-muted">Enrolled</div>
                    </div>
                    <div class="col border-end">
                        <div class="fw-bold"><?= (int)$sec['max_capacity'] ?></div>
                        <div class="text-muted">Capacity</div>
                    </div>
                    <div class="col border-end">
                        <div class="fw-bold text-<?= ($sec['max_capacity']-(int)$sec['enrolled'])>0?'success':'danger' ?>">
                            <?= $sec['max_capacity'] - (int)$sec['enrolled'] ?>
                        </div>
                        <div class="text-muted">Open</div>
                    </div>
                    <div class="col">
                        <div class="fw-bold text-<?= $sec['avg_grade']>=70?'success':'danger' ?>">
                            <?= $sec['avg_grade'] ? h($sec['avg_grade']).'%' : '—' ?>
                        </div>
                        <div class="text-muted">Avg Grade</div>
                    </div>
                </div>
                <?php $fill = $sec['max_capacity'] > 0 ? round(100*$sec['enrolled']/$sec['max_capacity']) : 0; ?>
                <div class="progress mb-2" style="height:4px;">
                    <div class="progress-bar bg-<?= $fill>=100?'danger':($fill>=80?'warning':'primary') ?>"
                         style="width:<?= $fill ?>%"></div>
                </div>
                <div class="small text-muted">
                    <i class="bi bi-person-badge me-1"></i><?= h($sec['instructor'] ?? 'TBA') ?>
                </div>
                <?php if ($sec['room']): ?>
                <div class="small text-muted">
                    <i class="bi bi-geo-alt me-1"></i><?= h($sec['room']) ?>
                </div>
                <?php endif; ?>
                <?php if ($sec['schedule_days']): ?>
                <div class="small text-muted">
                    <i class="bi bi-clock me-1"></i><?= h($sec['schedule_days']) ?>
                    <?php if ($sec['start_time']): ?>
                    &nbsp;<?= h(date('g:iA', strtotime($sec['start_time']))) ?>–<?= h(date('g:iA', strtotime($sec['end_time']))) ?>
                    <?php endif; ?>
                </div>
                <?php endif; ?>
            </div>
            <div class="card-footer bg-transparent pt-0 pb-2">
                <a href="grades.php?section=<?= $sec['section_id'] ?>" class="btn btn-sm btn-outline-primary">
                    <i class="bi bi-bar-chart me-1"></i>Grades
                </a>
                <a href="attendance.php?section=<?= $sec['section_id'] ?>" class="btn btn-sm btn-outline-secondary ms-1">
                    <i class="bi bi-calendar-check me-1"></i>Attendance
                </a>
            </div>
        </div>
    </div>
<?php endforeach; ?>
</div>

<?php if (empty($sections)): ?>
<div class="text-center py-5 text-muted">
    <i class="bi bi-calendar-x fs-2 mb-2 d-block"></i>
    No sections found for the selected filters.
</div>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
