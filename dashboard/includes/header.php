<?php
if (!defined('APP_NAME')) {
    require_once __DIR__ . '/../config.php';
}
$page_title = ($page_title ?? '') ? h($page_title) . ' — ' . APP_NAME : APP_NAME;
$current    = basename($_SERVER['PHP_SELF'], '.php');
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= $page_title ?></title>
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="assets/style.css">
</head>
<body>

<nav class="navbar navbar-expand-lg navbar-dark bg-primary shadow-sm sticky-top">
    <div class="container-fluid">
        <a class="navbar-brand fw-bold" href="index.php">
            <i class="bi bi-mortarboard-fill me-2"></i><?= APP_NAME ?>
        </a>
        <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#mainNav">
            <span class="navbar-toggler-icon"></span>
        </button>
        <div class="collapse navbar-collapse" id="mainNav">
            <ul class="navbar-nav me-auto mb-2 mb-lg-0">
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'index'    ? 'active' : '' ?>" href="index.php">
                        <i class="bi bi-speedometer2 me-1"></i>Dashboard
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'students' ? 'active' : '' ?>" href="students.php">
                        <i class="bi bi-people me-1"></i>Students
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'courses'  ? 'active' : '' ?>" href="courses.php">
                        <i class="bi bi-book me-1"></i>Courses
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'grades'   ? 'active' : '' ?>" href="grades.php">
                        <i class="bi bi-bar-chart me-1"></i>Grades
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'attendance' ? 'active' : '' ?>" href="attendance.php">
                        <i class="bi bi-calendar-check me-1"></i>Attendance
                    </a>
                </li>
                <li class="nav-item">
                    <a class="nav-link <?= $current === 'reports'  ? 'active' : '' ?>" href="reports.php">
                        <i class="bi bi-file-earmark-bar-graph me-1"></i>Reports
                    </a>
                </li>
            </ul>
            <span class="navbar-text text-light opacity-75 small">
                <i class="bi bi-circle-fill text-success me-1" style="font-size:.5rem;vertical-align:middle;"></i>
                Spring 2026
            </span>
        </div>
    </div>
</nav>

<main class="container-fluid py-4 px-4">
