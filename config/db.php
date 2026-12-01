<?php
// Database connection settings (PostgreSQL, using PHP's PDO).
// Put your real password in config/db.local.php (not uploaded to GitHub), for example:
//   <?php
//   $db_pass = 'your-password';
$db_host = 'localhost';
$db_port = '5432';
$db_name = 'roomiepatch';
$db_user = 'roomiepatch';
$db_pass = '';

if (is_file(__DIR__ . '/db.local.php')) {
    require __DIR__ . '/db.local.php';
}

// Docker: settings from environment variables (see docker-compose.yml) win over the ones above.
// Without Docker (e.g. Laragon) these variables are not set, so nothing changes.
// (getenv() returns false when a variable is not set; "?:" then keeps the value above.)
$db_host = getenv('DB_HOST') ?: $db_host;
$db_port = getenv('DB_PORT') ?: $db_port;
$db_name = getenv('DB_NAME') ?: $db_name;
$db_user = getenv('DB_USER') ?: $db_user;
$db_pass = getenv('DB_PASSWORD') ?: $db_pass;

// Use Malaysia time (UTC+8) in both PHP and PostgreSQL so timestamps match.
date_default_timezone_set('Asia/Kuala_Lumpur');

// Encrypted connection (Azure Database for PostgreSQL): DB_SSLMODE=verify-full checks the
// server certificate against DB_SSLROOTCERT. Not set locally, so nothing changes there.
$dsn = "pgsql:host=$db_host;port=$db_port;dbname=$db_name";
if (getenv('DB_SSLMODE')) {
    $dsn .= ';sslmode=' . getenv('DB_SSLMODE');
}
if (getenv('DB_SSLROOTCERT')) {
    $dsn .= ';sslrootcert=' . getenv('DB_SSLROOTCERT');
}

$conn = new PDO($dsn, $db_user, $db_pass, [
    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,  // throw errors instead of failing silently
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,        // rows come back as ['column' => value]
    PDO::ATTR_EMULATE_PREPARES   => false,                   // real prepared statements
]);
$conn->exec("SET TIME ZONE 'Asia/Kuala_Lumpur'");
$conn->exec("SET client_encoding = 'UTF8'");
