<?php
// Shows an uploaded image that is stored in private Azure Blob Storage.
//   media.php?f=posts&n=<file name>     any logged-in user (posts are visible to all users)
//   media.php?f=messages&n=<file name>  only the two students in that chat
// Used when UPLOAD_STORAGE=blob (see includes/storage.php).

require_once 'includes/auth.php';
require_login(['student', 'admin']);
require_once 'config/db.php';

$folder = get_text('f', 20);
$name = get_text('n', 80);
$user_id = (int) $_SESSION['user_id'];
session_write_close(); // nothing to save: let other requests from this user run in parallel

function not_found()
{
    http_response_code(404);
    header('Content-Type: text/plain; charset=utf-8');
    exit('Not found');
}

if (!in_array($folder, UPLOAD_FOLDERS, true) || !valid_upload_name($name)) {
    not_found();
}

// The file must belong to existing content the user may see
if ($folder === 'posts') {
    $stmt = $conn->prepare('SELECT 1 FROM post_images WHERE image_path = ?');
    $stmt->execute([$name]);
} else {
    $stmt = $conn->prepare('SELECT 1 FROM messages WHERE image_path = ?
                            AND ((sender_id = ? AND sender_deleted = 0) OR (receiver_id = ? AND receiver_deleted = 0))');
    $stmt->execute([$name, $user_id, $user_id]);
}
if (!$stmt->fetch()) {
    not_found();
}

$file = storage_get($folder, $name);
if ($file['status'] !== 200) {
    if ($file['status'] !== 404) {
        error_log("media.php: could not read $folder/$name (HTTP {$file['status']})");
    }
    not_found();
}

// Only ever send real image types
if (!in_array($file['type'], array_keys(IMAGE_TYPES), true)) {
    not_found();
}
header('Content-Type: ' . $file['type']);
header('Content-Length: ' . strlen($file['body']));
header('Cache-Control: private, max-age=86400');
header('X-Content-Type-Options: nosniff');
echo $file['body'];
