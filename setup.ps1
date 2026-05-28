# Student Management System — Setup Script
# Tested on Windows 10/11 with MySQL 8.x / MariaDB 10.x

$ErrorActionPreference = 'Stop'
$root    = $PSScriptRoot
$dbDir   = "$root\database"
$dashDir = "$root\dashboard"
$phpExe  = "$root\php\php.exe"

Write-Host ""
Write-Host "=== Student Management System Setup ===" -ForegroundColor Cyan
Write-Host ""

# Try to find mysql.exe automatically before bothering the user
$mysqlExe = $null
$candidates = @(
    (Get-Command mysql -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
    "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 8.3\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe",
    "C:\Program Files\MySQL\MySQL Server 5.7\bin\mysql.exe",
    "C:\xampp\mysql\bin\mysql.exe",
    "C:\wamp64\bin\mysql\mysql8.0.31\bin\mysql.exe",
    "C:\laragon\bin\mysql\mysql-8.0.30-winx64\bin\mysql.exe"
) | Where-Object { $_ -and (Test-Path $_) }

$mysqlExe = $candidates | Select-Object -First 1

if (-not $mysqlExe) {
    Write-Host "MySQL not found automatically." -ForegroundColor Yellow
    $mysqlExe = Read-Host "Enter full path to mysql.exe (e.g. C:\MySQL\bin\mysql.exe)"
    if (-not (Test-Path $mysqlExe)) {
        Write-Host "File not found: $mysqlExe" -ForegroundColor Red
        exit 1
    }
}
Write-Host "Using MySQL: $mysqlExe" -ForegroundColor Green

Write-Host ""
Write-Host "MySQL Connection Details (press Enter to use defaults):" -ForegroundColor Yellow
$dbHost = Read-Host "  Host   [localhost]"
$dbPort = Read-Host "  Port   [3306]"
$dbUser = Read-Host "  User   [root]"
$dbPass = Read-Host "  Password"

if (-not $dbHost) { $dbHost = "localhost" }
if (-not $dbPort) { $dbPort = "3306" }
if (-not $dbUser) { $dbUser = "root" }

# Write credentials to a temp file so the password never appears on the command line.
# The file is deleted at the end of the script regardless of success or failure.
$optFile = "$env:TEMP\sms_setup_$PID.cnf"
@"
[client]
host=$dbHost
port=$dbPort
user=$dbUser
password=$dbPass
"@ | Out-File $optFile -Encoding ascii

Write-Host ""
Write-Host "Testing connection..." -NoNewline

$test = & $mysqlExe "--defaults-file=$optFile" --connect-timeout=8 -e "SELECT 1;" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host " FAILED" -ForegroundColor Red
    Write-Host $test -ForegroundColor Red
    Remove-Item $optFile -Force
    exit 1
}
Write-Host " OK" -ForegroundColor Green

Write-Host ""
$scripts = @(
    @{ File = "01_schema.sql";       DB = $null;          Label = "Schema (tables, indexes)" },
    @{ File = "02_triggers.sql";     DB = "student_mgmt"; Label = "Triggers" },
    @{ File = "03_stored_procs.sql"; DB = "student_mgmt"; Label = "Stored Procedures" },
    @{ File = "04_views.sql";        DB = "student_mgmt"; Label = "Views" },
    @{ File = "05_seed_data.sql";    DB = "student_mgmt"; Label = "Seed Data" }
)

foreach ($s in $scripts) {
    $filePath = "$dbDir\$($s.File)"
    Write-Host "  Loading $($s.Label)..." -NoNewline
    $args = @("--defaults-file=$optFile")
    if ($s.DB) { $args += $s.DB }
    $out = & $mysqlExe @args -e "SOURCE $filePath;" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host " FAILED" -ForegroundColor Red
        Write-Host $out -ForegroundColor Red
        Remove-Item $optFile -Force
        exit 1
    }
    Write-Host " done" -ForegroundColor Green
}

Write-Host ""
Write-Host "  Configuring dashboard..." -NoNewline

$configPath = "$dashDir\config.php"
$config = Get-Content $configPath -Raw -Encoding UTF8
$config = $config -replace "define\('DB_HOST',\s*'[^']*'\);", "define('DB_HOST',    '$dbHost');"
$config = $config -replace "define\('DB_PORT',\s*'[^']*'\);", "define('DB_PORT',    '$dbPort');"
$config = $config -replace "define\('DB_USER',\s*'[^']*'\);", "define('DB_USER',    '$dbUser');"
$config = $config -replace "define\('DB_PASS',\s*'[^']*'\);", "define('DB_PASS',    '$dbPass');"
[System.IO.File]::WriteAllText($configPath, $config, [System.Text.Encoding]::UTF8)

Write-Host " done" -ForegroundColor Green

Remove-Item $optFile -Force

if (-not (Test-Path $phpExe)) {
    Write-Host ""
    Write-Host "WARNING: Bundled PHP not found at $phpExe" -ForegroundColor Yellow
    Write-Host "Install PHP 8.x and update start.bat to point to your php.exe" -ForegroundColor Yellow
} else {
    $phpVer = & $phpExe -r "echo PHP_VERSION;" 2>&1
    Write-Host "  PHP version: $phpVer" -ForegroundColor Green
}

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "  Setup complete!" -ForegroundColor Green
Write-Host "  Run start.bat to launch the dashboard." -ForegroundColor Cyan
Write-Host "  Then open: http://localhost:4500"         -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""
