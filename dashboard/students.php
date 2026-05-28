<?php
require_once __DIR__ . '/includes/db.php';
$page_title = 'Students';

$search  = trim($_GET['q']     ?? '');
$status  = trim($_GET['status'] ?? '');
$dept_f  = (int)($_GET['dept']  ?? 0);
$page    = max(1, (int)($_GET['page'] ?? 1));
$per     = 20;
$offset  = ($page - 1) * $per;

$where   = ['1=1'];
$params  = [];

if ($search !== '') {
    $where[]  = "(s.first_name LIKE ? OR s.last_name LIKE ? OR s.student_number LIKE ? OR s.email LIKE ?)";
    $like     = "%{$search}%";
    $params   = array_merge($params, [$like, $like, $like, $like]);
}
if ($status !== '') {
    $where[]  = "s.status = ?";
    $params[] = $status;
}
if ($dept_f > 0) {
    $where[]  = "EXISTS (SELECT 1 FROM enrollments e2 JOIN sections sec2 ON e2.section_id=sec2.section_id JOIN courses c2 ON sec2.course_id=c2.course_id WHERE e2.student_id=s.student_id AND c2.dept_id=?)";
    $params[] = $dept_f;
}

$whereStr = implode(' AND ', $where);

$total = (int)db_scalar("SELECT COUNT(*) FROM students s WHERE {$whereStr}", $params);
$pages = max(1, (int)ceil($total / $per));

$students = db_all("
    SELECT s.student_id, s.student_number, s.first_name, s.last_name,
           s.email, s.status, s.cumulative_gpa, s.total_credits,
           s.enrollment_date,
           CONCAT(adv.first_name,' ',adv.last_name) AS advisor_name,
           COUNT(DISTINCT CASE WHEN e.status='enrolled' THEN e.enrollment_id END) AS active_courses
    FROM students s
    LEFT JOIN staff adv ON adv.staff_id = s.advisor_id
    LEFT JOIN enrollments e ON e.student_id = s.student_id
    WHERE {$whereStr}
    GROUP BY s.student_id, adv.staff_id
    ORDER BY s.last_name, s.first_name
    LIMIT {$per} OFFSET {$offset}
", $params);

$depts = db_all("SELECT dept_id, dept_name FROM departments ORDER BY dept_name");

$status_opts = ['active','inactive','graduated','suspended','withdrawn'];

include __DIR__ . '/includes/header.php';
?>

<div class="d-flex justify-content-between align-items-center mb-4">
    <div>
        <h1 class="h3 fw-bold mb-0">Students</h1>
        <p class="text-muted small mb-0"><?= number_format($total) ?> record<?= $total != 1 ? 's' : '' ?> found</p>
    </div>
    <a href="student_detail.php?new=1" class="btn btn-primary">
        <i class="bi bi-person-plus me-1"></i>Add Student
    </a>
</div>

<form method="get" class="card border-0 shadow-sm mb-4">
    <div class="card-body">
        <div class="row g-2 align-items-end">
            <div class="col-md-4">
                <label class="form-label small fw-semibold mb-1">Search</label>
                <input type="text" name="q" value="<?= h($search) ?>" class="form-control form-control-sm"
                       placeholder="Name, student number, email…">
            </div>
            <div class="col-md-2">
                <label class="form-label small fw-semibold mb-1">Status</label>
                <select name="status" class="form-select form-select-sm">
                    <option value="">All Statuses</option>
                    <?php foreach ($status_opts as $s): ?>
                    <option value="<?= $s ?>" <?= $status === $s ? 'selected' : '' ?>><?= ucfirst($s) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-3">
                <label class="form-label small fw-semibold mb-1">Department</label>
                <select name="dept" class="form-select form-select-sm">
                    <option value="0">All Departments</option>
                    <?php foreach ($depts as $d): ?>
                    <option value="<?= $d['dept_id'] ?>" <?= $dept_f == $d['dept_id'] ? 'selected' : '' ?>><?= h($d['dept_name']) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div class="col-md-3 d-flex gap-2">
                <button type="submit" class="btn btn-primary btn-sm">
                    <i class="bi bi-search me-1"></i>Search
                </button>
                <a href="students.php" class="btn btn-outline-secondary btn-sm">Clear</a>
            </div>
        </div>
    </div>
</form>

<div class="card border-0 shadow-sm">
    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead class="table-light">
                <tr>
                    <th>Student #</th>
                    <th>Name</th>
                    <th>Email</th>
                    <th class="text-center">Status</th>
                    <th class="text-center">GPA</th>
                    <th class="text-center">Credits</th>
                    <th class="text-center">Active Courses</th>
                    <th>Advisor</th>
                    <th>Enrolled</th>
                    <th></th>
                </tr>
            </thead>
            <tbody>
            <?php if (empty($students)): ?>
                <tr><td colspan="10" class="text-center text-muted py-5">No students found.</td></tr>
            <?php else: ?>
            <?php foreach ($students as $s): ?>
                <tr>
                    <td class="font-monospace small"><?= h($s['student_number']) ?></td>
                    <td>
                        <a href="student_detail.php?num=<?= urlencode($s['student_number']) ?>" class="fw-medium text-decoration-none">
                            <?= h($s['last_name'] . ', ' . $s['first_name']) ?>
                        </a>
                    </td>
                    <td class="small text-muted"><?= h($s['email']) ?></td>
                    <td class="text-center">
                        <?php
                        $sc = ['active'=>'success','graduated'=>'info','suspended'=>'danger','withdrawn'=>'secondary','inactive'=>'warning'];
                        $sc = $sc[$s['status']] ?? 'secondary';
                        ?>
                        <span class="badge bg-<?= $sc ?>-subtle text-<?= $sc ?> border border-<?= $sc ?>-subtle">
                            <?= ucfirst(h($s['status'])) ?>
                        </span>
                    </td>
                    <td class="text-center fw-bold text-<?= gpa_class((float)$s['cumulative_gpa']) ?>">
                        <?= $s['cumulative_gpa'] > 0 ? number_format((float)$s['cumulative_gpa'], 2) : '—' ?>
                    </td>
                    <td class="text-center"><?= (int)$s['total_credits'] ?></td>
                    <td class="text-center"><?= (int)$s['active_courses'] ?></td>
                    <td class="small text-muted"><?= h($s['advisor_name'] ?? '—') ?></td>
                    <td class="small text-muted"><?= h(date('M j, Y', strtotime($s['enrollment_date']))) ?></td>
                    <td>
                        <a href="student_detail.php?num=<?= urlencode($s['student_number']) ?>" class="btn btn-sm btn-outline-primary py-0">
                            <i class="bi bi-eye"></i>
                        </a>
                    </td>
                </tr>
            <?php endforeach; ?>
            <?php endif; ?>
            </tbody>
        </table>
    </div>

    <?php if ($pages > 1): ?>
    <div class="card-footer bg-transparent">
        <nav>
            <ul class="pagination pagination-sm justify-content-center mb-0">
                <li class="page-item <?= $page <= 1 ? 'disabled' : '' ?>">
                    <a class="page-link" href="?<?= http_build_query(array_merge($_GET, ['page'=>$page-1])) ?>">‹</a>
                </li>
                <?php for ($i = max(1,$page-2); $i <= min($pages,$page+2); $i++): ?>
                <li class="page-item <?= $i==$page ? 'active' : '' ?>">
                    <a class="page-link" href="?<?= http_build_query(array_merge($_GET, ['page'=>$i])) ?>"><?= $i ?></a>
                </li>
                <?php endfor; ?>
                <li class="page-item <?= $page >= $pages ? 'disabled' : '' ?>">
                    <a class="page-link" href="?<?= http_build_query(array_merge($_GET, ['page'=>$page+1])) ?>">›</a>
                </li>
            </ul>
        </nav>
    </div>
    <?php endif; ?>
</div>

<?php include __DIR__ . '/includes/footer.php'; ?>
