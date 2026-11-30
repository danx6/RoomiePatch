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

// Use Malaysia time (UTC+8) in both PHP and PostgreSQL so timestamps match.
date_default_timezone_set('Asia/Kuala_Lumpur');

$conn = new PDO("pgsql:host=$db_host;port=$db_port;dbname=$db_name", $db_user, $db_pass, [
    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,  // throw errors instead of failing silently
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,        // rows come back as ['column' => value]
    PDO::ATTR_EMULATE_PREPARES   => false,                   // real prepared statements
]);
$conn->exec("SET TIME ZONE 'Asia/Kuala_Lumpur'");
$conn->exec("SET client_encoding = 'UTF8'");
