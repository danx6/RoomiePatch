<?php
// Where uploaded images are kept.
//
//   UPLOAD_STORAGE=local (default): files in the uploads/ folder, as before (Laragon, local Docker).
//   UPLOAD_STORAGE=blob           : files in Azure Blob Storage (private container), used in production.
//
// In Blob mode the server signs in with the Azure VM's managed identity: it asks the Azure
// Instance Metadata Service (IMDS) for a short-lived token. No storage keys are stored anywhere.
// Blob names are "<folder>/<file name>", e.g. "posts/3f9c...a1.png", so the database keeps
// storing just the file name, exactly as before.

const UPLOAD_FOLDERS = ['posts', 'messages'];

function storage_driver()
{
    return getenv('UPLOAD_STORAGE') === 'blob' ? 'blob' : 'local';
}

// A safe stored file name: our random names (32 hex chars) or the demo screenshots
function valid_upload_name($name)
{
    return is_string($name)
        && preg_match('/^([0-9a-f]{32}|demo-[a-z0-9-]{1,60})\.(jpg|png|gif|webp)$/', $name) === 1;
}

// Address the browser uses to show an uploaded image
function upload_url($folder, $name)
{
    if (storage_driver() === 'blob') {
        return BASE_URL . 'media.php?' . http_build_query(['f' => $folder, 'n' => $name]);
    }
    return BASE_URL . 'uploads/' . $folder . '/' . rawurlencode($name);
}

// Save a checked upload (from check_image_uploads) under a new random name. Returns the name.
// Throws RuntimeException if the file could not be stored.
function storage_put($folder, $tmp_file, $ext)
{
    $name = bin2hex(random_bytes(16)) . '.' . $ext;

    if (storage_driver() === 'local') {
        if (!move_uploaded_file($tmp_file, __DIR__ . '/../uploads/' . $folder . '/' . $name)) {
            throw new RuntimeException('Could not save the uploaded file.');
        }
        return $name;
    }

    $body = file_get_contents($tmp_file);
    $type = (new finfo(FILEINFO_MIME_TYPE))->buffer($body);
    $res = blob_request('PUT', "$folder/$name", $body, [
        'x-ms-blob-type: BlockBlob',
        'x-ms-blob-content-type: ' . $type,
        'Content-Type: ' . $type,
        'Content-MD5: ' . base64_encode(md5($body, true)),
    ]);
    if ($res['status'] !== 201) {
        error_log("blob upload failed: $folder/$name HTTP {$res['status']}");
        throw new RuntimeException('Could not save the uploaded file.');
    }
    return $name;
}

// Delete a stored file. Missing files are fine (already gone).
function storage_delete($folder, $name)
{
    if (!valid_upload_name($name)) {
        return;
    }
    if (storage_driver() === 'local') {
        $file = __DIR__ . '/../uploads/' . $folder . '/' . $name;
        if (is_file($file)) {
            unlink($file);
        }
        return;
    }
    $res = blob_request('DELETE', "$folder/$name");
    if ($res['status'] !== 202 && $res['status'] !== 404) {
        error_log("blob delete failed: $folder/$name HTTP {$res['status']}");
    }
}

// Read a stored file: ['status' => 200, 'type' => 'image/png', 'body' => ...]
function storage_get($folder, $name)
{
    if (storage_driver() === 'local') {
        $file = __DIR__ . '/../uploads/' . $folder . '/' . $name;
        if (!is_file($file)) {
            return ['status' => 404, 'type' => '', 'body' => ''];
        }
        return ['status' => 200, 'type' => (new finfo(FILEINFO_MIME_TYPE))->file($file), 'body' => file_get_contents($file)];
    }
    $res = blob_request('GET', "$folder/$name");
    return ['status' => $res['status'], 'type' => $res['type'], 'body' => $res['body']];
}

// ---------- Azure Blob REST API with a managed-identity token ----------

function blob_request($method, $blob_name, $body = null, $headers = [])
{
    $account = getenv('AZURE_STORAGE_ACCOUNT');
    $container = getenv('AZURE_STORAGE_CONTAINER') ?: 'uploads';
    $url = 'https://' . $account . '.blob.core.windows.net/' . rawurlencode($container) . '/'
        . implode('/', array_map('rawurlencode', explode('/', $blob_name)));

    $token = azure_storage_token();
    if ($token === null) {
        return ['status' => 0, 'type' => '', 'body' => ''];
    }

    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST  => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT        => 30,
        CURLOPT_HTTPHEADER     => array_merge([
            'Authorization: Bearer ' . $token,
            'x-ms-version: 2023-11-03',
            'x-ms-date: ' . gmdate('D, d M Y H:i:s') . ' GMT',
            'Content-Length: ' . strlen((string) $body),
        ], $headers),
    ]);
    if ($body !== null) {
        curl_setopt($ch, CURLOPT_POSTFIELDS, $body);
    }
    $response = curl_exec($ch);
    $result = [
        'status' => $response === false ? 0 : curl_getinfo($ch, CURLINFO_RESPONSE_CODE),
        'type'   => (string) curl_getinfo($ch, CURLINFO_CONTENT_TYPE),
        'body'   => $response === false ? '' : $response,
    ];
    curl_close($ch);
    return $result;
}

// Token for https://storage.azure.com/ from the VM's managed identity, cached until shortly
// before it expires (tokens last about 24 hours). The cache file is readable only by PHP.
function azure_storage_token()
{
    $cache = sys_get_temp_dir() . '/roomiepatch-blob-token.json';
    $data = is_file($cache) ? json_decode((string) file_get_contents($cache), true) : null;
    if (is_array($data) && ($data['expires_on'] ?? 0) > time() + 300) {
        return $data['access_token'];
    }

    $ch = curl_init('http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource='
        . rawurlencode('https://storage.azure.com/'));
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT        => 5,
        CURLOPT_HTTPHEADER     => ['Metadata: true'],
        CURLOPT_PROXY          => '',   // IMDS must never go through a proxy
    ]);
    $response = curl_exec($ch);
    $status = curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    curl_close($ch);

    $data = json_decode((string) $response, true);
    if ($status !== 200 || empty($data['access_token'])) {
        error_log("managed identity token request failed: HTTP $status");
        return null;
    }
    $saved = ['access_token' => $data['access_token'], 'expires_on' => (int) $data['expires_on']];
    $old = umask(077);
    file_put_contents($cache, json_encode($saved), LOCK_EX);
    umask($old);
    return $saved['access_token'];
}
