<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Grades';

$section_id = (int)($_GET['section'] ?? 0);
$sem_filter = (int)($_GET['sem']     ?? 0);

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
    ORDER BY c.course_code, sec.section_number
", [$sem_filter]);

if (!$section_id && !empty($sections)) {
    $section_id = (int)$sections[0]['section_id'];
}

$section_info = $section_id ? db_one("
    SELECT sec.section_id, sec.section_number, c.course_code, c.title, c.credits,
           CONCAT(st.first_name,' ',st.last_name) AS instructor,
           sm.semester_name
    FROM sections sec
    JOIN courses c ON sec.course_id = c.course_id
    JOIN semesters sm ON sec.semester_id = sm.semester_id
    LEFT JOIN staff st ON sec.staff_id = st.staff_id
    WHERE sec.section_id = ?
", [$section_id]) : null;

$roster      = $section_id ? db_call('sp_get_section_roster',    [$section_id]) : [];
$dist        = $section_id ? db_call('sp_get_grade_distribution', [$section_id]) : [];

$assessments = $section_id ? db_all("
    SELECT a.assessment_id, a.title, a.max_score, a.weight, a.due_date,
           at2.type_name
    FROM assessments a JOIN assessment_types at2 ON a.type_id = at2.type_id
    WHERE a.section_id = ?
    ORDER BY a.due_date, a.title
", [$section_id]) : [];

$dist_labels = json_encode(array_column($dist, 'letter_grade'));
$dist_counts = json_encode(array_column($dist, 'student_count'));
$dist_avgs   = json_encode(array_column($dist, 'avg_pct'));

ob_start();
?>
<script>
document.addEventListener('DOMContentLoaded', () => {
    <?php if (!empty($dist)): ?>
    new Chart(document.getElementById('distChart'), {
        type: 'bar',
        data: {
            labels: <?= $dist_labels ?>,
            datasets: [{
                label: 'Students',
                data: <?= $dist_counts ?>,
                backgroundColor: '#0d6efd',
                borderRadius: 4
            }]
        },
        options: {
            scales: { y: { beginAtZero: true, ticks: { stepSize: 1 } } },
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
    <h1 class="h3 fw-bold mb-0">Grade Book</h1>
</div>

<form method="get" class="card border-0 shadow-sm mb-4">
    <div class="card-body">
        <div class="row g-2 align-items-end">
            <div class="col-md-3">
                <label class="form-label small fw-semibold mb-1">Semester</label>
                <select name="sem" class="form-select form-select-sm" onchange="this.form.submit()">
                    <?php foreach ($semesters as $s): ?>
                    <option value="<?= $s['semester_id'] ?>" <?= $sem_filter==$s['semester_id']?'selected':'' ?>>
                        <?= h($s['semester_name']) ?><?= $s['is_active'] ? ' (Active)' : '' ?>
                    </option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-5">
                <label class="form-label small fw-semibold mb-1">Section</label>
                <select name="section" class="form-select form-select-sm">
                    <option value="0">— Select a section —</option>
                    <?php foreach ($sections as $sec): ?>
                    <option value="<?= $sec['section_id'] ?>" <?= $section_id==$sec['section_id']?'selected':'' ?>>
                        <?= h($sec['label']) ?>
                    </option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-2">
                <button type="submit" class="btn btn-primary btn-sm">Load</button>
            </div>
        </div>
    </div>
</form>

<?php if ($section_info): ?>
<div class="alert alert-primary d-flex align-items-center mb-4" role="alert">
    <i class="bi bi-book me-2 fs-5"></i>
    <div>
        <strong><?= h($section_info['course_code']) ?> / <?= h($section_info['section_number']) ?></strong>
        — <?= h($section_info['title']) ?>
        &nbsp;&middot;&nbsp;
        <span class="text-muted"><?= h($section_info['semester_name']) ?></span>
        &nbsp;&middot;&nbsp;
        <span class="text-muted"><?= h($section_info['credits']) ?> credits</span>
        &nbsp;&middot;&nbsp;
        <span class="text-muted"><i class="bi bi-person me-1"></i><?= h($section_info['instructor'] ?? 'TBA') ?></span>
    </div>
</div>

<div class="row g-3 mb-4">
    <div class="col-md-5">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">Grade Distribution</div>
            <div class="card-body">
                <?php if (!empty($dist)): ?>
                <canvas id="distChart" height="180"></canvas>
                <?php else: ?>
                <div class="text-center text-muted py-4">No grades recorded yet.</div>
                <?php endif; ?>
            </div>
        </div>
    </div>

    <div class="col-md-7">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">Assessments &amp; Weights</div>
            <div class="table-responsive">
                <table class="table table-sm mb-0">
                    <thead class="table-light">
                        <tr><th>Title</th><th>Type</th><th class="text-end">Max</th><th class="text-end">Weight</th><th>Due</th></tr>
                    </thead>
                    <tbody>
                    <?php if (empty($assessments)): ?>
                        <tr><td colspan="5" class="text-center text-muted py-3">No assessments defined.</td></tr>
                    <?php else: ?>
                    <?php
                    $total_weight = array_sum(array_column($assessments, 'weight'));
                    foreach ($assessments as $a):
                    ?>
                        <tr>
                            <td><?= h($a['title']) ?></td>
                            <td><span class="badge bg-light text-dark border"><?= h($a['type_name']) ?></span></td>
                            <td class="text-end"><?= h($a['max_score']) ?></td>
                            <td class="text-end fw-medium"><?= h($a['weight']) ?>%</td>
                            <td class="small text-muted"><?= $a['due_date'] ? h(date('M j', strtotime($a['due_date']))) : '—' ?></td>
                        </tr>
                    <?php endforeach; ?>
                        <tr class="table-secondary fw-semibold">
                            <td colspan="3">Total Weight</td>
                            <td class="text-end <?= $total_weight==100?'text-success':'text-danger' ?>"><?= $total_weight ?>%</td>
                            <td></td>
                        </tr>
                    <?php endif; ?>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>

<div class="card border-0 shadow-sm">
    <div class="card-header bg-transparent fw-semibold d-flex justify-content-between align-items-center">
        <span><i class="bi bi-people me-1"></i>Student Roster (<?= count($roster) ?>)</span>
    </div>
    <div class="table-responsive">
        <table class="table table-sm table-hover mb-0 align-middle">
            <thead class="table-light">
                <tr>
                    <th>Student #</th>
                    <th>Name</th>
                    <th class="text-center">%</th>
                    <th class="text-center">Grade</th>
                    <th class="text-center">Attendance %</th>
                    <th class="text-center">Present</th>
                    <th class="text-center">Absent</th>
                    <th>Status</th>
                    <th></th>
                </tr>
            </thead>
            <tbody>
            <?php if (empty($roster)): ?>
                <tr><td colspan="9" class="text-center text-muted py-4">No enrolled students.</td></tr>
            <?php else: ?>
            <?php foreach ($roster as $r): ?>
                <tr>
                    <td class="font-monospace small"><?= h($r['student_number']) ?></td>
                    <td class="fw-medium"><?= h($r['student_name']) ?></td>
                    <td class="text-center">
                        <?php if ($r['final_pct'] !== null): ?>
                        <?php $p = (float)$r['final_pct']; ?>
                        <span class="fw-bold text-<?= $p>=90?'success':($p>=70?'primary':($p>=60?'warning':'danger')) ?>">
                            <?= number_format($p,1) ?>%
                        </span>
                        <?php else: ?>—<?php endif; ?>
                    </td>
                    <td class="text-center"><?= grade_badge($r['final_grade'] ?? '') ?></td>
                    <td class="text-center">
                        <?php $ap = (float)($r['attendance_pct'] ?? 0); ?>
                        <div class="d-flex align-items-center justify-content-center gap-1">
                            <div class="progress flex-grow-1" style="height:6px;width:60px;">
                                <div class="progress-bar bg-<?= att_class($ap) ?>" style="width:<?= min(100,$ap) ?>%"></div>
                            </div>
                            <span class="small text-<?= att_class($ap) ?>"><?= number_format($ap,1) ?>%</span>
                        </div>
                    </td>
                    <td class="text-center text-success"><?= (int)($r['days_present'] ?? 0) ?></td>
                    <td class="text-center text-danger"><?= (int)($r['days_absent'] ?? 0) ?></td>
                    <td><span class="badge bg-light text-dark border"><?= ucfirst(h($r['enrollment_status'])) ?></span></td>
                    <td>
                        <a href="student_detail.php?num=<?= urlencode($r['student_number']) ?>" class="btn btn-sm btn-outline-secondary py-0">
                            <i class="bi bi-person"></i>
                        </a>
                    </td>
                </tr>
            <?php endforeach; ?>
            <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>

<?php else: ?>
<div class="text-center py-5 text-muted">
    <i class="bi bi-journal-text fs-2 mb-2 d-block"></i>
    Select a semester and section to view grades.
</div>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
