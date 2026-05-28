<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Attendance';

$section_id = (int)($_GET['section'] ?? 0);
$sem_filter = (int)($_GET['sem']     ?? 0);
$date_from  = trim($_GET['from'] ?? '');
$date_to    = trim($_GET['to']   ?? '');

$semesters = db_all("SELECT semester_id, semester_name, is_active FROM semesters ORDER BY start_date DESC");
if (!$sem_filter) {
    foreach ($semesters as $s) {
        if ($s['is_active']) { $sem_filter = (int)$s['semester_id']; break; }
    }
}

$sections = db_all("
    SELECT sec.section_id,
           CONCAT(c.course_code,' / ',sec.section_number,' — ',c.title) AS label
    FROM sections sec
    JOIN courses c ON sec.course_id = c.course_id
    WHERE sec.semester_id = ?
    ORDER BY c.course_code
", [$sem_filter]);

$section_info = null;
if ($section_id) {
    $section_info = db_one("
        SELECT sec.section_id, sec.section_number, c.course_code, c.title,
               CONCAT(st.first_name,' ',st.last_name) AS instructor, sm.semester_name
        FROM sections sec
        JOIN courses c ON sec.course_id = c.course_id
        JOIN semesters sm ON sec.semester_id = sm.semester_id
        LEFT JOIN staff st ON sec.staff_id = st.staff_id
        WHERE sec.section_id = ?
    ", [$section_id]);
}

// Build the attendance grid: pivot attendance rows into student→date→status lookup
$att_data    = [];
$dates       = [];
$student_map = [];

if ($section_id) {
    $extra = '';
    $ep    = [$section_id];

    if ($date_from) { $extra .= ' AND a.attend_date >= ?'; $ep[] = $date_from; }
    if ($date_to)   { $extra .= ' AND a.attend_date <= ?'; $ep[] = $date_to; }

    $raw = db_all("
        SELECT s.student_number, CONCAT(s.first_name,' ',s.last_name) AS student_name,
               a.attend_date, a.status
        FROM enrollments e
        JOIN students s ON e.student_id = s.student_id
        LEFT JOIN attendance a ON a.enrollment_id = e.enrollment_id {$extra}
        WHERE e.section_id = ? AND e.status = 'enrolled'
        ORDER BY s.last_name, s.first_name, a.attend_date
    ", array_merge([$section_id], array_slice($ep, 1)));

    foreach ($raw as $row) {
        if ($row['attend_date']) {
            $dates[$row['attend_date']] = true;
            $att_data[$row['student_number']][$row['attend_date']] = $row['status'];
        }
        if (!isset($student_map[$row['student_number']])) {
            $student_map[$row['student_number']] = $row['student_name'];
        }
    }
    ksort($dates);
}

$summary = $section_id ? db_all("
    SELECT s.student_number,
           CONCAT(s.first_name,' ',s.last_name) AS student_name,
           SUM(CASE WHEN a.status='present' THEN 1 ELSE 0 END) AS present,
           SUM(CASE WHEN a.status='absent'  THEN 1 ELSE 0 END) AS absent,
           SUM(CASE WHEN a.status='late'    THEN 1 ELSE 0 END) AS late,
           SUM(CASE WHEN a.status='excused' THEN 1 ELSE 0 END) AS excused,
           COUNT(a.attendance_id) AS total,
           ROUND(100.0*SUM(CASE WHEN a.status IN ('present','late') THEN 1 ELSE 0 END)
               /NULLIF(COUNT(a.attendance_id),0),1) AS att_pct
    FROM enrollments e
    JOIN students s ON e.student_id = s.student_id
    LEFT JOIN attendance a ON a.enrollment_id = e.enrollment_id
    WHERE e.section_id = ? AND e.status = 'enrolled'
    GROUP BY s.student_id
    ORDER BY s.last_name, s.first_name
", [$section_id]) : [];

$sum_labels = json_encode(array_column($summary, 'student_name'));
$sum_pcts   = json_encode(array_column($summary, 'att_pct'));

ob_start();
?>
<script>
document.addEventListener('DOMContentLoaded', () => {
    <?php if (!empty($summary)): ?>
    new Chart(document.getElementById('attBarChart'), {
        type: 'bar',
        data: {
            labels: <?= $sum_labels ?>,
            datasets: [{
                label: 'Attendance %',
                data: <?= $sum_pcts ?>,
                backgroundColor: <?= $sum_pcts ?>.map(v => v >= 90 ? '#198754' : v >= 75 ? '#ffc107' : '#dc3545'),
                borderRadius: 3
            }]
        },
        options: {
            scales: {
                y: { beginAtZero: true, max: 100, ticks: { callback: v => v + '%' } },
                x: { ticks: { maxRotation: 45 } }
            },
            plugins: { legend: { display: false } }
        }
    });
    <?php endif; ?>
});
</script>
<?php
$page_scripts = ob_get_clean();
include __DIR__ . '/includes/header.php';
?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <h1 class="h3 fw-bold mb-0">Attendance Tracker</h1>
</div>

<form method="get" class="card border-0 shadow-sm mb-4">
    <div class="card-body">
        <div class="row g-2 align-items-end">
            <div class="col-md-2">
                <label class="form-label small fw-semibold mb-1">Semester</label>
                <select name="sem" class="form-select form-select-sm" onchange="this.form.submit()">
                    <?php foreach ($semesters as $s): ?>
                    <option value="<?= $s['semester_id'] ?>" <?= $sem_filter==$s['semester_id']?'selected':'' ?>>
                        <?= h($s['semester_name']) ?><?= $s['is_active']?' (Active)':'' ?>
                    </option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-4">
                <label class="form-label small fw-semibold mb-1">Section</label>
                <select name="section" class="form-select form-select-sm">
                    <option value="0">— Select section —</option>
                    <?php foreach ($sections as $sec): ?>
                    <option value="<?= $sec['section_id'] ?>" <?= $section_id==$sec['section_id']?'selected':'' ?>>
                        <?= h($sec['label']) ?>
                    </option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-2">
                <label class="form-label small fw-semibold mb-1">From</label>
                <input type="date" name="from" value="<?= h($date_from) ?>" class="form-control form-control-sm">
            </div>
            <div class="col-md-2">
                <label class="form-label small fw-semibold mb-1">To</label>
                <input type="date" name="to" value="<?= h($date_to) ?>" class="form-control form-control-sm">
            </div>
            <div class="col-md-2">
                <button type="submit" class="btn btn-primary btn-sm">Load</button>
            </div>
        </div>
    </div>
</form>

<?php if ($section_info): ?>
<div class="alert alert-info d-flex align-items-center mb-4">
    <i class="bi bi-calendar-check me-2 fs-5"></i>
    <div>
        <strong><?= h($section_info['course_code']) ?> / <?= h($section_info['section_number']) ?></strong>
        — <?= h($section_info['title']) ?>
        &middot; <span class="text-muted"><?= h($section_info['semester_name']) ?></span>
        &middot; <span class="text-muted"><?= h($section_info['instructor'] ?? 'TBA') ?></span>
    </div>
</div>

<div class="row g-3 mb-4">
    <div class="col-lg-8">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">Attendance by Student</div>
            <div class="card-body">
                <?php if (!empty($summary)): ?>
                <canvas id="attBarChart" height="100"></canvas>
                <?php else: ?>
                <div class="text-center text-muted py-4">No attendance recorded yet.</div>
                <?php endif; ?>
            </div>
        </div>
    </div>

    <div class="col-lg-4">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">Summary</div>
            <div class="table-responsive">
                <table class="table table-sm mb-0">
                    <thead class="table-light">
                        <tr><th>Student</th><th class="text-center">%</th><th class="text-center">Abs</th></tr>
                    </thead>
                    <tbody>
                    <?php foreach ($summary as $r): ?>
                        <tr>
                            <td class="small"><?= h($r['student_name']) ?></td>
                            <td class="text-center">
                                <span class="fw-bold text-<?= att_class((float)$r['att_pct']) ?>">
                                    <?= $r['att_pct'] !== null ? h($r['att_pct']).'%' : '—' ?>
                                </span>
                            </td>
                            <td class="text-center text-danger"><?= (int)$r['absent'] ?></td>
                        </tr>
                    <?php endforeach; ?>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>

<?php if (!empty($dates) && !empty($student_map)): ?>
<div class="card border-0 shadow-sm">
    <div class="card-header bg-transparent fw-semibold">
        <i class="bi bi-grid-3x3-gap me-1"></i>Attendance Grid
    </div>
    <div class="table-responsive" style="max-height:500px;overflow:auto;">
        <table class="table table-sm table-bordered mb-0 attendance-grid">
            <thead class="table-light sticky-top">
                <tr>
                    <th class="sticky-col">Student</th>
                    <?php foreach (array_keys($dates) as $d): ?>
                    <th class="text-center small" style="min-width:48px;"><?= h(date('M j', strtotime($d))) ?></th>
                    <?php endforeach; ?>
                    <th class="text-center">Total</th>
                </tr>
            </thead>
            <tbody>
            <?php foreach ($student_map as $num => $name): ?>
                <tr>
                    <td class="sticky-col fw-medium small"><?= h($name) ?></td>
                    <?php
                    $p=0; $a=0; $l=0; $e=0;
                    foreach (array_keys($dates) as $d):
                        $st = $att_data[$num][$d] ?? null;
                        $icon = match($st) {
                            'present' => '<span class="text-success" title="Present">P</span>',
                            'absent'  => '<span class="text-danger"  title="Absent">A</span>',
                            'late'    => '<span class="text-warning" title="Late">L</span>',
                            'excused' => '<span class="text-info"    title="Excused">E</span>',
                            default   => '<span class="text-muted">—</span>',
                        };
                        if ($st === 'present') $p++;
                        if ($st === 'absent')  $a++;
                        if ($st === 'late')    $l++;
                        if ($st === 'excused') $e++;
                    ?>
                    <td class="text-center cell-<?= $st ?? 'none' ?>"><?= $icon ?></td>
                    <?php endforeach; ?>
                    <td class="text-center small">
                        <span class="text-success"><?= $p ?></span>/
                        <span class="text-danger"><?= $a ?></span>/
                        <span class="text-warning"><?= $l ?></span>
                    </td>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
    <div class="card-footer bg-transparent small text-muted">
        <span class="text-success me-3">P = Present</span>
        <span class="text-danger me-3">A = Absent</span>
        <span class="text-warning me-3">L = Late</span>
        <span class="text-info me-3">E = Excused</span>
    </div>
</div>
<?php else: ?>
<div class="card border-0 shadow-sm">
    <div class="card-body text-center text-muted py-5">
        <i class="bi bi-calendar-x fs-2 mb-2 d-block"></i>
        No attendance records found<?= ($date_from || $date_to) ? ' for the selected date range' : '' ?>.
    </div>
</div>
<?php endif; ?>

<?php else: ?>
<div class="text-center py-5 text-muted">
    <i class="bi bi-calendar-check fs-2 mb-2 d-block"></i>
    Select a semester and section to view attendance.
</div>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
