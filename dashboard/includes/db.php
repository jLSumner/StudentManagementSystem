<?php
require_once __DIR__ . '/../config.php';

// Singleton PDO connection — one connection per request, shared across all helpers.
function db(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        $dsn = sprintf(
            'mysql:host=%s;port=%s;dbname=%s;charset=%s',
            DB_HOST, DB_PORT, DB_NAME, DB_CHARSET
        );
        $options = [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ];
        try {
            $pdo = new PDO($dsn, DB_USER, DB_PASS, $options);
        } catch (PDOException $e) {
            http_response_code(500);
            die('<div style="font-family:sans-serif;padding:2rem;color:#dc2626;">'
                . '<h2>Database Connection Error</h2>'
                . '<p>' . htmlspecialchars($e->getMessage()) . '</p>'
                . '<p>Check <code>config.php</code> and ensure MySQL is running.</p>'
                . '</div>');
        }
    }
    return $pdo;
}

function db_all(string $sql, array $params = []): array {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchAll();
}

function db_one(string $sql, array $params = []): ?array {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    $row = $stmt->fetch();
    return $row ?: null;
}

function db_scalar(string $sql, array $params = []): mixed {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchColumn();
}

function db_exec(string $sql, array $params = []): int {
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt->rowCount();
}

// For stored procedures that return a single result set. If the proc returns
// multiple result sets (like sp_get_transcript), handle it manually with nextRowset().
function db_call(string $proc, array $params = []): array {
    $placeholders = implode(',', array_fill(0, count($params), '?'));
    $sql  = "CALL {$proc}(" . ($placeholders ?: '') . ")";
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchAll();
}

function h(mixed $val, int $max = 0): string {
    $str = htmlspecialchars((string)$val, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    return ($max > 0 && mb_strlen($str) > $max) ? mb_substr($str, 0, $max) . '…' : $str;
}

function grade_badge(string $grade = ''): string {
    $map = [
        'A+' => 'success', 'A' => 'success', 'A-' => 'success',
        'B+' => 'primary', 'B' => 'primary', 'B-' => 'primary',
        'C+' => 'info',    'C' => 'info',    'C-' => 'info',
        'D+' => 'warning', 'D' => 'warning', 'D-' => 'warning',
        'F'  => 'danger',
    ];
    $cls = $map[$grade] ?? 'secondary';
    return '<span class="badge bg-' . $cls . '">' . h($grade ?: '—') . '</span>';
}

function att_class(float $pct): string {
    if ($pct >= 90) return 'success';
    if ($pct >= 75) return 'warning';
    return 'danger';
}

function gpa_class(float $gpa): string {
    if ($gpa >= 3.0) return 'success';
    if ($gpa >= 2.0) return 'warning';
    return 'danger';
}
