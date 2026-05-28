<?php
require_once __DIR__ . '/includes/db.php';

$num = trim($_GET['num'] ?? '');
if ($num === '') {
    header('Location: students.php');
    exit;
}

$student = db_one("SELECT * FROM v_student_summary WHERE student_number = ?", [$num]);
if (!$student) {
    http_response_code(404);
    die('<div class="container mt-5"><div class="alert alert-danger">Student not found.</div></div>');
}

$sid = (int)$student['student_id'];
$page_title = $student['full_name'];

// sp_get_transcript returns two result sets: the student header row, then transcript rows.
// We already have the header data from v_student_summary, so we skip the first result set
// and go straight for the transcript. After fetching, we drain any trailing empty result
// sets that MySQL appends after a CALL — failing to do this causes a "pending result sets"
// error on the next query that reuses this PDO connection.
$pdo  = db();
$stmt = $pdo->prepare("CALL sp_get_transcript(?)");
$stmt->execute([$sid]);
$stmt->nextRowset();
$transcript = $stmt->fetchAll(PDO::FETCH_ASSOC);
while ($stmt->nextRowset()) { /* drain trailing empty sets */ }
$stmt->closeCursor();

$attendance = db_all("
    SELECT * FROM v_attendance_summary
    WHERE student_id = ?
    ORDER BY semester_name DESC, course_code
", [$sid]);

$grades = db_all("
    SELECT * FROM v_grade_detail
    WHERE student_id = ?
    ORDER BY semester_name DESC, course_code, assessment_type
", [$sid]);

$grade_labels = json_encode(array_column($transcript, 'course_code'));
$grade_pcts   = json_encode(array_map(fn($r) => $r['final_pct'] ?? 0, $transcript));

ob_start();
?>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const ctx = document.getElementById('gradeLineChart');
    if (!ctx) return;
    new Chart(ctx, {
        type: 'bar',
        data: {
            labels: <?= $grade_labels ?>,
            datasets: [{
                label: 'Grade %',
                data: <?= $grade_pcts ?>,
                backgroundColor: <?= $grade_pcts ?>.map(v =>
                    v >= 90 ? '#198754' : v >= 80 ? '#0d6efd' : v >= 70 ? '#0dcaf0' : v >= 60 ? '#ffc107' : '#dc3545'
                ),
                borderRadius: 4
            }]
        },
        options: {
            scales: { y: { beginAtZero: true, max: 100, ticks: { callback: v => v + '%' } } },
            plugins: { legend: { display: false } }
        }
    });
});
</script>
<?php
$page_scripts = ob_get_clean();
include __DIR__ . '/includes/header.php';
?>

<nav aria-label="breadcrumb" class="mb-3">
    <ol class="breadcrumb">
        <li class="breadcrumb-item"><a href="students.php">Students</a></li>
        <li class="breadcrumb-item active"><?= h($student['full_name']) ?></li>
    </ol>
</nav>

<div class="card border-0 shadow-sm mb-4">
    <div class="card-body">
        <div class="row align-items-center g-3">
            <div class="col-auto">
                <div class="avatar-circle bg-primary text-white fs-3">
                    <?= strtoupper(substr($student['first_name'],0,1) . substr($student['last_name'],0,1)) ?>
                </div>
            </div>
            <div class="col">
                <h2 class="h4 fw-bold mb-1"><?= h($student['full_name']) ?></h2>
                <div class="text-muted small"><?= h($student['student_number']) ?> &mdash; <?= h($student['email']) ?></div>
                <div class="mt-1">
                    <?php
                    $sc = ['active'=>'success','graduated'=>'info','suspended'=>'danger','withdrawn'=>'secondary','inactive'=>'warning'];
                    $sc = $sc[$student['status']] ?? 'secondary';
                    ?>
                    <span class="badge bg-<?= $sc ?>"><?= ucfirst(h($student['status'])) ?></span>
                    <span class="badge bg-light text-dark border ms-1"><?= h($student['standing']) ?></span>
                </div>
            </div>
            <div class="col-auto d-flex flex-wrap gap-3 text-center">
                <div>
                    <div class="fs-4 fw-bold text-<?= gpa_class((float)$student['cumulative_gpa']) ?>">
                        <?= number_format((float)$student['cumulative_gpa'], 3) ?>
                    </div>
                    <div class="text-muted small">GPA</div>
                </div>
                <div>
                    <div class="fs-4 fw-bold"><?= (int)$student['total_credits'] ?></div>
                    <div class="text-muted small">Credits</div>
                </div>
                <div>
                    <div class="fs-4 fw-bold text-primary"><?= (int)$student['active_enrollments'] ?></div>
                    <div class="text-muted small">Active</div>
                </div>
                <div>
                    <div class="fs-4 fw-bold text-success"><?= (int)$student['completed_courses'] ?></div>
                    <div class="text-muted small">Completed</div>
                </div>
            </div>
        </div>
    </div>
</div>

<ul class="nav nav-tabs mb-4" id="studentTabs">
    <li class="nav-item"><a class="nav-link active" data-bs-toggle="tab" href="#tab-profile">Profile</a></li>
    <li class="nav-item"><a class="nav-link" data-bs-toggle="tab" href="#tab-transcript">Transcript</a></li>
    <li class="nav-item"><a class="nav-link" data-bs-toggle="tab" href="#tab-grades">Grades</a></li>
    <li class="nav-item"><a class="nav-link" data-bs-toggle="tab" href="#tab-attendance">Attendance</a></li>
</ul>

<div class="tab-content">
<div class="tab-pane fade show active" id="tab-profile">
    <div class="row g-3">
        <div class="col-md-6">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-header bg-transparent fw-semibold">Personal Information</div>
                <ul class="list-group list-group-flush">
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Date of Birth</span>
                        <span class="small"><?= $student['date_of_birth'] ? h(date('F j, Y', strtotime($student['date_of_birth']))) : '—' ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Age</span>
                        <span class="small"><?= $student['age'] ? h($student['age']) . ' years' : '—' ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Gender</span>
                        <span class="small"><?= h($student['gender'] ?? '—') ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Phone</span>
                        <span class="small"><?= h($student['phone'] ?? '—') ?></span>
                    </li>
                    <li class="list-group-item py-2">
                        <div class="text-muted small mb-1">Address</div>
                        <div class="small"><?= nl2br(h($student['address'] ?? '—')) ?></div>
                    </li>
                </ul>
            </div>
        </div>
        <div class="col-md-6">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-header bg-transparent fw-semibold">Academic Information</div>
                <ul class="list-group list-group-flush">
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Enrollment Date</span>
                        <span class="small"><?= h(date('F j, Y', strtotime($student['enrollment_date']))) ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Advisor</span>
                        <span class="small"><?= h($student['advisor_name'] ?? '—') ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Standing</span>
                        <span class="small fw-medium"><?= h($student['standing']) ?></span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Cumulative GPA</span>
                        <span class="small fw-bold text-<?= gpa_class((float)$student['cumulative_gpa']) ?>">
                            <?= number_format((float)$student['cumulative_gpa'], 3) ?>
                        </span>
                    </li>
                    <li class="list-group-item d-flex justify-content-between py-2">
                        <span class="text-muted small">Credits Earned</span>
                        <span class="small"><?= (int)$student['total_credits'] ?></span>
                    </li>
                </ul>
            </div>
        </div>
    </div>
</div>

<div class="tab-pane fade" id="tab-transcript">
    <?php if (!empty($transcript)): ?>
    <div class="card border-0 shadow-sm mb-4">
        <div class="card-body">
            <canvas id="gradeLineChart" height="100"></canvas>
        </div>
    </div>
    <?php endif; ?>
    <div class="card border-0 shadow-sm">
        <div class="table-responsive">
            <table class="table table-sm table-hover mb-0">
                <thead class="table-light">
                    <tr>
                        <th>Semester</th>
                        <th>Code</th>
                        <th>Course</th>
                        <th class="text-center">Credits</th>
                        <th>Instructor</th>
                        <th class="text-center">%</th>
                        <th class="text-center">Grade</th>
                        <th class="text-center">GPA Pts</th>
                        <th>Status</th>
                    </tr>
                </thead>
                <tbody>
                <?php if (empty($transcript)): ?>
                    <tr><td colspan="9" class="text-center text-muted py-4">No transcript data available.</td></tr>
                <?php else: ?>
                <?php
                $last_sem = '';
                $sem_credits = 0; $sem_points = 0;
                ?>
                <?php foreach ($transcript as $t): ?>
                    <?php if ($t['semester_name'] !== $last_sem && $last_sem !== ''): ?>
                    <tr class="table-secondary text-muted small">
                        <td colspan="3" class="fw-semibold">Semester Total</td>
                        <td class="text-center fw-semibold"><?= $sem_credits ?></td>
                        <td colspan="4" class="text-center fw-semibold">
                            Semester GPA: <?= $sem_credits > 0 ? number_format($sem_points/$sem_credits,2) : '—' ?>
                        </td>
                        <td></td>
                    </tr>
                    <?php $sem_credits = 0; $sem_points = 0; ?>
                    <?php endif; ?>
                    <?php $last_sem = $t['semester_name']; ?>
                    <?php
                    $sem_credits += (int)$t['credits'];
                    $sem_points  += (float)($t['gpa_points'] ?? 0) * (int)$t['credits'];
                    ?>
                    <tr>
                        <td class="small text-muted"><?= h($t['semester_name']) ?></td>
                        <td class="font-monospace small"><?= h($t['course_code']) ?></td>
                        <td><?= h($t['course_title']) ?></td>
                        <td class="text-center"><?= h($t['credits']) ?></td>
                        <td class="small text-muted"><?= h($t['instructor'] ?? '—') ?></td>
                        <td class="text-center"><?= $t['final_pct'] ? h(number_format($t['final_pct'],1)).'%' : '—' ?></td>
                        <td class="text-center"><?= grade_badge($t['final_grade'] ?? '') ?></td>
                        <td class="text-center"><?= $t['gpa_points'] !== null ? h(number_format($t['gpa_points'],2)) : '—' ?></td>
                        <td><span class="badge bg-light text-dark border"><?= ucfirst(h($t['enrollment_status'])) ?></span></td>
                    </tr>
                <?php endforeach; ?>
                <?php endif; ?>
                </tbody>
                <?php if (!empty($transcript)): ?>
                <tfoot class="table-dark">
                    <tr>
                        <td colspan="3" class="fw-bold">Cumulative</td>
                        <td class="text-center fw-bold"><?= (int)$student['total_credits'] ?></td>
                        <td colspan="3" class="text-center fw-bold">
                            Cumulative GPA: <?= number_format((float)$student['cumulative_gpa'],3) ?>
                        </td>
                        <td colspan="2"></td>
                    </tr>
                </tfoot>
                <?php endif; ?>
            </table>
        </div>
    </div>
</div>

<div class="tab-pane fade" id="tab-grades">
    <div class="card border-0 shadow-sm">
        <div class="table-responsive">
            <table class="table table-sm table-hover mb-0">
                <thead class="table-light">
                    <tr>
                        <th>Semester</th>
                        <th>Course</th>
                        <th>Assessment</th>
                        <th>Type</th>
                        <th class="text-center">Score</th>
                        <th class="text-center">Max</th>
                        <th class="text-center">%</th>
                        <th class="text-center">Weight</th>
                        <th>Graded</th>
                    </tr>
                </thead>
                <tbody>
                <?php if (empty($grades)): ?>
                    <tr><td colspan="9" class="text-center text-muted py-4">No grades recorded yet.</td></tr>
                <?php else: ?>
                <?php foreach ($grades as $g): ?>
                    <tr>
                        <td class="small text-muted"><?= h($g['semester_name']) ?></td>
                        <td class="font-monospace small"><?= h($g['course_code']) ?></td>
                        <td><?= h($g['assessment_title']) ?></td>
                        <td><span class="badge bg-light text-dark border small"><?= h($g['assessment_type']) ?></span></td>
                        <td class="text-center fw-medium"><?= h($g['score'] ?? '—') ?></td>
                        <td class="text-center text-muted"><?= h($g['max_score']) ?></td>
                        <td class="text-center">
                            <?php $pct = (float)($g['score_pct'] ?? 0); ?>
                            <span class="fw-bold text-<?= $pct>=90?'success':($pct>=70?'primary':($pct>=60?'warning':'danger')) ?>">
                                <?= $g['score'] !== null ? number_format($pct,1).'%' : '—' ?>
                            </span>
                        </td>
                        <td class="text-center text-muted small"><?= h($g['weight']) ?>%</td>
                        <td class="small text-muted"><?= $g['graded_date'] ? h(date('M j', strtotime($g['graded_date']))) : '—' ?></td>
                    </tr>
                <?php endforeach; ?>
                <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<div class="tab-pane fade" id="tab-attendance">
    <div class="row g-3">
    <?php foreach ($attendance as $a): ?>
        <div class="col-md-6 col-xl-4">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-header bg-transparent d-flex justify-content-between align-items-center">
                    <div>
                        <span class="fw-semibold"><?= h($a['course_code']) ?></span>
                        <span class="text-muted small ms-1"><?= h($a['semester_name']) ?></span>
                    </div>
                    <span class="badge bg-<?= att_class((float)$a['attendance_pct']) ?>">
                        <?= number_format((float)$a['attendance_pct'], 1) ?>%
                    </span>
                </div>
                <div class="card-body py-2">
                    <div class="progress mb-2" style="height:6px;">
                        <div class="progress-bar bg-<?= att_class((float)$a['attendance_pct']) ?>"
                             style="width:<?= min(100, (float)$a['attendance_pct']) ?>%"></div>
                    </div>
                    <div class="row text-center g-0 small">
                        <div class="col"><div class="text-success fw-bold"><?= (int)$a['present_count'] ?></div><div class="text-muted">Present</div></div>
                        <div class="col"><div class="text-danger fw-bold"><?= (int)$a['absent_count'] ?></div><div class="text-muted">Absent</div></div>
                        <div class="col"><div class="text-warning fw-bold"><?= (int)$a['late_count'] ?></div><div class="text-muted">Late</div></div>
                        <div class="col"><div class="text-info fw-bold"><?= (int)$a['excused_count'] ?></div><div class="text-muted">Excused</div></div>
                        <div class="col"><div class="fw-bold"><?= (int)$a['total_sessions'] ?></div><div class="text-muted">Total</div></div>
                    </div>
                </div>
            </div>
        </div>
    <?php endforeach; ?>
    <?php if (empty($attendance)): ?>
        <div class="col-12">
            <div class="card border-0 shadow-sm">
                <div class="card-body text-center text-muted py-5">No attendance records yet.</div>
            </div>
        </div>
    <?php endif; ?>
    </div>
</div>
</div>

<?php include __DIR__ . '/includes/footer.php'; ?>
