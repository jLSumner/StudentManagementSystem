<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Reports';

$run     = trim($_GET['run'] ?? '');
$results = [];
$report_title = '';
$error   = '';

$reports = [
    'at_risk' => [
        'title'  => 'At-Risk Students',
        'desc'   => 'Students with GPA below 2.0 or attendance below 75% in the active semester.',
        'icon'   => 'bi-exclamation-triangle',
        'color'  => 'danger',
        'params' => [],
    ],
    'dept_summary' => [
        'title'  => 'Department Summary',
        'desc'   => 'Course count, staff count, enrolled students, and average GPA per department.',
        'icon'   => 'bi-building',
        'color'  => 'primary',
        'params' => [],
    ],
    'section_stats' => [
        'title'  => 'Section Statistics',
        'desc'   => 'Enrollment fill rate, average grade, and attendance rate for every section in the active semester.',
        'icon'   => 'bi-bar-chart-steps',
        'color'  => 'info',
        'params' => [],
    ],
    'top_students' => [
        'title'  => 'Top Performing Students',
        'desc'   => 'Active students ranked by cumulative GPA (top 20).',
        'icon'   => 'bi-trophy',
        'color'  => 'warning',
        'params' => [],
    ],
    'grade_dist_all' => [
        'title'  => 'Grade Distribution — All Active Sections',
        'desc'   => 'Letter-grade breakdown across every section in the current semester.',
        'icon'   => 'bi-pie-chart',
        'color'  => 'success',
        'params' => [],
    ],
    'attendance_low' => [
        'title'  => 'Low Attendance (< 75%)',
        'desc'   => 'Enrollment rows where attendance falls below 75% in the active semester.',
        'icon'   => 'bi-calendar-x',
        'color'  => 'secondary',
        'params' => [],
    ],
];

if ($run && isset($reports[$run])) {
    $report_title = $reports[$run]['title'];
    try {
        switch ($run) {
            case 'at_risk':
                $results = db_call('sp_get_at_risk_students', [null, null]);
                break;

            case 'dept_summary':
                $results = db_all("SELECT * FROM v_department_report ORDER BY dept_name");
                break;

            case 'section_stats':
                $results = db_all("
                    SELECT * FROM v_section_stats
                    WHERE is_active = 1
                    ORDER BY dept_name, course_code, section_number
                ");
                break;

            case 'top_students':
                $results = db_all("
                    SELECT student_number, full_name, email,
                           cumulative_gpa, total_credits, standing,
                           active_enrollments, completed_courses
                    FROM v_student_summary
                    WHERE status = 'active' AND cumulative_gpa > 0
                    ORDER BY cumulative_gpa DESC, total_credits DESC
                    LIMIT 20
                ");
                break;

            case 'grade_dist_all':
                $results = db_all("
                    SELECT c.course_code, sec.section_number, e.final_grade,
                           COUNT(*) AS student_count,
                           ROUND(AVG(e.final_pct),1) AS avg_pct
                    FROM enrollments e
                    JOIN sections sec ON e.section_id = sec.section_id
                    JOIN courses c ON sec.course_id = c.course_id
                    JOIN semesters sm ON sec.semester_id = sm.semester_id
                    WHERE sm.is_active = 1
                      AND e.status IN ('enrolled','completed')
                      AND e.final_grade IS NOT NULL
                    GROUP BY c.course_id, sec.section_id, e.final_grade
                    ORDER BY c.course_code, sec.section_number,
                             FIELD(e.final_grade,'A+','A','A-','B+','B','B-','C+','C','C-','D+','D','D-','F')
                ");
                break;

            case 'attendance_low':
                $results = db_all("
                    SELECT * FROM v_attendance_summary
                    WHERE attendance_pct < 75
                      AND semester_name = (SELECT semester_name FROM semesters WHERE is_active=1 LIMIT 1)
                    ORDER BY attendance_pct ASC, student_name
                ");
                break;
        }
    } catch (PDOException $e) {
        $error = $e->getMessage();
    }
}

include __DIR__ . '/includes/header.php';
?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <h1 class="h3 fw-bold mb-0">Reports</h1>
</div>

<div class="row g-3 mb-4">
<?php foreach ($reports as $key => $r): ?>
<div class="col-md-6 col-xl-4">
    <div class="card border-0 shadow-sm h-100 <?= $run===$key ? 'border border-'.$r['color'] : '' ?>">
        <div class="card-body">
            <div class="d-flex align-items-start gap-3">
                <div class="rounded-circle p-2 bg-<?= $r['color'] ?>-subtle text-<?= $r['color'] ?>">
                    <i class="bi <?= $r['icon'] ?> fs-5"></i>
                </div>
                <div>
                    <h6 class="fw-bold mb-1"><?= h($r['title']) ?></h6>
                    <p class="text-muted small mb-2"><?= h($r['desc']) ?></p>
                    <a href="?run=<?= urlencode($key) ?>" class="btn btn-sm btn-<?= $run===$key ? $r['color'] : 'outline-'.$r['color'] ?>">
                        <i class="bi bi-play-circle me-1"></i><?= $run===$key ? 'Showing' : 'Run Report' ?>
                    </a>
                </div>
            </div>
        </div>
    </div>
</div>
<?php endforeach; ?>
</div>

<?php if ($error): ?>
<div class="alert alert-danger"><i class="bi bi-bug me-2"></i><?= h($error) ?></div>
<?php endif; ?>

<?php if ($run && !empty($results)): ?>
<div class="card border-0 shadow-sm">
    <div class="card-header bg-transparent d-flex justify-content-between align-items-center">
        <span class="fw-semibold"><i class="bi bi-table me-1"></i><?= h($report_title) ?></span>
        <span class="badge bg-secondary"><?= count($results) ?> rows</span>
    </div>
    <div class="table-responsive">
        <table class="table table-sm table-hover mb-0">
            <thead class="table-light">
                <tr>
                <?php foreach (array_keys($results[0]) as $col): ?>
                    <th><?= h(ucwords(str_replace('_', ' ', $col))) ?></th>
                <?php endforeach; ?>
                </tr>
            </thead>
            <tbody>
            <?php foreach ($results as $row): ?>
                <tr>
                <?php foreach ($row as $col => $val): ?>
                    <td class="small">
                    <?php
                    if (str_ends_with($col, '_gpa') || $col === 'avg_gpa' || $col === 'cumulative_gpa') {
                        $g = (float)$val;
                        echo '<span class="fw-bold text-' . gpa_class($g) . '">' . number_format($g, 3) . '</span>';
                    } elseif (str_ends_with($col, '_pct')) {
                        $p = (float)$val;
                        echo $p > 0 ? '<span class="text-' . att_class($p) . '">' . number_format($p,1) . '%</span>' : '—';
                    } elseif ($col === 'final_grade' || $col === 'letter_grade') {
                        echo grade_badge((string)$val);
                    } elseif ($col === 'risk_reason') {
                        echo '<span class="badge bg-danger-subtle text-danger border border-danger-subtle">' . h($val) . '</span>';
                    } elseif ($col === 'standing') {
                        $bc = ['Distinction'=>'success','Merit'=>'primary','Pass'=>'info','At Risk'=>'danger','No Grades Yet'=>'secondary'];
                        $bc = $bc[$val] ?? 'secondary';
                        echo '<span class="badge bg-'.$bc.'">' . h($val) . '</span>';
                    } elseif ($col === 'student_number') {
                        echo '<a href="student_detail.php?num=' . urlencode($val) . '" class="font-monospace">' . h($val) . '</a>';
                    } else {
                        echo h((string)($val ?? '—'));
                    }
                    ?>
                    </td>
                <?php endforeach; ?>
                </tr>
            <?php endforeach; ?>
            </tbody>
        </table>
    </div>
</div>
<?php elseif ($run && empty($results) && !$error): ?>
<div class="alert alert-success">
    <i class="bi bi-check-circle me-2"></i>No records match the criteria for "<?= h($report_title) ?>".
</div>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
