<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Dashboard';

$kpi = db_one('CALL sp_dashboard_kpis()');
if (!$kpi) {
    $kpi = ['active_students'=>0,'current_enrollments'=>0,'avg_gpa'=>0,
            'active_sections'=>0,'overall_attendance_pct'=>0,'graduates_total'=>0];
}

$gpa_dist = db_all("
    SELECT
        CASE
            WHEN cumulative_gpa >= 3.7 THEN 'A (3.7-4.0)'
            WHEN cumulative_gpa >= 3.0 THEN 'B (3.0-3.69)'
            WHEN cumulative_gpa >= 2.0 THEN 'C (2.0-2.99)'
            WHEN cumulative_gpa >  0   THEN 'At Risk (<2.0)'
            ELSE 'No Grades'
        END AS band,
        COUNT(*) AS cnt
    FROM students WHERE status = 'active'
    GROUP BY band ORDER BY MIN(cumulative_gpa) DESC
");

$enr_dept = db_all("
    SELECT d.dept_name, COUNT(DISTINCT e.enrollment_id) AS cnt
    FROM enrollments e
    JOIN sections sec ON e.section_id = sec.section_id
    JOIN courses c ON sec.course_id = c.course_id
    JOIN departments d ON c.dept_id = d.dept_id
    JOIN semesters sm ON sec.semester_id = sm.semester_id
    WHERE sm.is_active = 1 AND e.status = 'enrolled'
    GROUP BY d.dept_id ORDER BY cnt DESC
");

$att_breakdown = db_all("
    SELECT a.status AS att_status, COUNT(*) AS cnt
    FROM attendance a
    JOIN enrollments e ON a.enrollment_id = e.enrollment_id
    JOIN sections sec ON e.section_id = sec.section_id
    JOIN semesters sm ON sec.semester_id = sm.semester_id
    WHERE sm.is_active = 1
    GROUP BY a.status
");

$recent = db_all("
    SELECT al.changed_at, al.table_name, al.action, al.record_id,
           CASE al.table_name
               WHEN 'students'    THEN CONCAT(JSON_UNQUOTE(JSON_EXTRACT(al.new_data,'$.first_name')),' ',
                                              JSON_UNQUOTE(JSON_EXTRACT(al.new_data,'$.last_name')))
               ELSE CONCAT('Record #', al.record_id)
           END AS subject
    FROM audit_log al
    ORDER BY al.changed_at DESC
    LIMIT 10
");

$at_risk_cnt = db_scalar("
    SELECT COUNT(DISTINCT s.student_id)
    FROM students s
    JOIN enrollments e ON e.student_id = s.student_id AND e.status = 'enrolled'
    JOIN sections sec ON e.section_id = sec.section_id
    JOIN semesters sm ON sec.semester_id = sm.semester_id AND sm.is_active = 1
    WHERE s.status = 'active' AND s.cumulative_gpa < 2.0
");

$gpa_labels  = json_encode(array_column($gpa_dist,  'band'));
$gpa_data    = json_encode(array_column($gpa_dist,  'cnt'));
$dept_labels = json_encode(array_column($enr_dept,  'dept_name'));
$dept_data   = json_encode(array_column($enr_dept,  'cnt'));
$att_labels  = json_encode(array_column($att_breakdown, 'att_status'));
$att_data    = json_encode(array_column($att_breakdown, 'cnt'));

// Chart JS is loaded in the footer, so we buffer the script and pass it via
// $page_scripts so footer.php can echo it after the JS libraries are included.
ob_start();
?>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const pieColors = ['#198754','#0d6efd','#0dcaf0','#ffc107','#6c757d'];

    new Chart(document.getElementById('gpaChart'), {
        type: 'doughnut',
        data: { labels: <?= $gpa_labels ?>, datasets: [{ data: <?= $gpa_data ?>, backgroundColor: pieColors }] },
        options: { plugins: { legend: { position: 'bottom' } }, cutout: '60%' }
    });

    new Chart(document.getElementById('deptChart'), {
        type: 'bar',
        data: {
            labels: <?= $dept_labels ?>,
            datasets: [{ label: 'Enrollments', data: <?= $dept_data ?>,
                backgroundColor: '#0d6efd', borderRadius: 4 }]
        },
        options: { indexAxis: 'y', plugins: { legend: { display: false } },
                   scales: { x: { beginAtZero: true, ticks: { stepSize: 1 } } } }
    });

    new Chart(document.getElementById('attChart'), {
        type: 'pie',
        data: {
            labels: <?= $att_labels ?>,
            datasets: [{ data: <?= $att_data ?>,
                backgroundColor: ['#198754','#dc3545','#ffc107','#0dcaf0'] }]
        },
        options: { plugins: { legend: { position: 'bottom' } } }
    });
});
</script>
<?php
$page_scripts = ob_get_clean();
include __DIR__ . '/includes/header.php';
?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <div>
        <h1 class="h3 mb-0 fw-bold">Dashboard</h1>
        <p class="text-muted mb-0 small">Overview — Spring 2026</p>
    </div>
    <span class="badge bg-success fs-6 px-3 py-2">
        <i class="bi bi-circle-fill me-1" style="font-size:.5rem;vertical-align:middle;"></i>Active Semester
    </span>
</div>

<div class="row g-3 mb-4">
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-primary-subtle text-primary"><i class="bi bi-people-fill"></i></div>
                <div class="kpi-value"><?= number_format((int)$kpi['active_students']) ?></div>
                <div class="kpi-label">Active Students</div>
            </div>
        </div>
    </div>
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-success-subtle text-success"><i class="bi bi-journal-check"></i></div>
                <div class="kpi-value"><?= number_format((int)$kpi['current_enrollments']) ?></div>
                <div class="kpi-label">Enrollments</div>
            </div>
        </div>
    </div>
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-warning-subtle text-warning"><i class="bi bi-star-fill"></i></div>
                <div class="kpi-value text-<?= gpa_class((float)$kpi['avg_gpa']) ?>">
                    <?= number_format((float)$kpi['avg_gpa'], 2) ?>
                </div>
                <div class="kpi-label">Avg GPA</div>
            </div>
        </div>
    </div>
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-info-subtle text-info"><i class="bi bi-calendar3"></i></div>
                <div class="kpi-value"><?= (int)$kpi['active_sections'] ?></div>
                <div class="kpi-label">Sections</div>
            </div>
        </div>
    </div>
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-<?= att_class((float)$kpi['overall_attendance_pct']) ?>-subtle text-<?= att_class((float)$kpi['overall_attendance_pct']) ?>">
                    <i class="bi bi-check2-circle"></i>
                </div>
                <div class="kpi-value"><?= number_format((float)$kpi['overall_attendance_pct'], 1) ?>%</div>
                <div class="kpi-label">Attendance</div>
            </div>
        </div>
    </div>
    <div class="col-6 col-md-4 col-xl-2">
        <div class="card kpi-card border-0 shadow-sm h-100">
            <div class="card-body">
                <div class="kpi-icon bg-danger-subtle text-danger"><i class="bi bi-exclamation-triangle-fill"></i></div>
                <div class="kpi-value text-danger"><?= (int)$at_risk_cnt ?></div>
                <div class="kpi-label">At-Risk Students</div>
            </div>
        </div>
    </div>
</div>

<div class="row g-3 mb-4">
    <div class="col-md-4">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">
                <i class="bi bi-pie-chart me-1 text-primary"></i>GPA Distribution
            </div>
            <div class="card-body d-flex align-items-center justify-content-center" style="min-height:240px;">
                <canvas id="gpaChart"></canvas>
            </div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">
                <i class="bi bi-bar-chart me-1 text-success"></i>Enrollment by Department
            </div>
            <div class="card-body d-flex align-items-center" style="min-height:240px;">
                <canvas id="deptChart"></canvas>
            </div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">
                <i class="bi bi-calendar-check me-1 text-warning"></i>Attendance Breakdown
            </div>
            <div class="card-body d-flex align-items-center justify-content-center" style="min-height:240px;">
                <canvas id="attChart"></canvas>
            </div>
        </div>
    </div>
</div>

<div class="row g-3">
    <div class="col-lg-7">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent d-flex justify-content-between align-items-center">
                <span class="fw-semibold"><i class="bi bi-exclamation-triangle me-1 text-danger"></i>At-Risk Students</span>
                <a href="reports.php?run=at_risk" class="btn btn-sm btn-outline-danger">View All</a>
            </div>
            <div class="card-body p-0">
                <?php
                $at_risk = db_call('sp_get_at_risk_students', [null, null]);
                if (empty($at_risk)):
                ?>
                <div class="p-4 text-center text-muted">
                    <i class="bi bi-check-circle-fill text-success fs-3"></i>
                    <p class="mt-2 mb-0">No at-risk students this semester.</p>
                </div>
                <?php else: ?>
                <div class="table-responsive">
                    <table class="table table-sm table-hover mb-0">
                        <thead class="table-light">
                            <tr>
                                <th>Student</th>
                                <th>GPA</th>
                                <th>Attendance</th>
                                <th>Risk</th>
                                <th></th>
                            </tr>
                        </thead>
                        <tbody>
                        <?php foreach (array_slice($at_risk, 0, 8) as $r): ?>
                            <tr>
                                <td class="fw-medium"><?= h($r['student_name']) ?></td>
                                <td><span class="text-<?= gpa_class((float)$r['cumulative_gpa']) ?> fw-bold"><?= h($r['cumulative_gpa']) ?></span></td>
                                <td><span class="text-<?= att_class((float)$r['overall_attendance_pct']) ?>"><?= h($r['overall_attendance_pct']) ?>%</span></td>
                                <td><span class="badge bg-danger-subtle text-danger border border-danger-subtle"><?= h($r['risk_reason']) ?></span></td>
                                <td><a href="student_detail.php?num=<?= urlencode($r['student_number']) ?>" class="btn btn-xs btn-outline-secondary btn-sm py-0 px-1">View</a></td>
                            </tr>
                        <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
                <?php endif; ?>
            </div>
        </div>
    </div>

    <div class="col-lg-5">
        <div class="card border-0 shadow-sm h-100">
            <div class="card-header bg-transparent fw-semibold">
                <i class="bi bi-clock-history me-1 text-secondary"></i>Recent Activity
            </div>
            <ul class="list-group list-group-flush">
            <?php if (empty($recent)): ?>
                <li class="list-group-item text-muted text-center py-4">No activity yet.</li>
            <?php else: ?>
                <?php foreach ($recent as $log): ?>
                <li class="list-group-item py-2">
                    <div class="d-flex justify-content-between align-items-start">
                        <div>
                            <span class="badge bg-<?= $log['action']==='INSERT'?'success':($log['action']==='UPDATE'?'warning':'danger') ?> me-1"><?= h($log['action']) ?></span>
                            <span class="small fw-medium"><?= h($log['subject']) ?></span>
                            <div class="text-muted" style="font-size:.75rem;"><?= h(ucfirst($log['table_name'])) ?></div>
                        </div>
                        <small class="text-muted text-nowrap ms-2"><?= h(date('M j, H:i', strtotime($log['changed_at']))) ?></small>
                    </div>
                </li>
                <?php endforeach; ?>
            <?php endif; ?>
            </ul>
        </div>
    </div>
</div>

<?php include __DIR__ . '/includes/footer.php'; ?>
