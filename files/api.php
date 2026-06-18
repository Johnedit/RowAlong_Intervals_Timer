<?php
// RowAlong Timer Workouts — simple flat-file backend.
// No database required: workouts are stored as a JSON array in
// data/workouts.json. Suitable for standard PHP-only shared hosting.

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

$dataDir = __DIR__ . '/data';
$dataFile = $dataDir . '/workouts.json';

if (!is_dir($dataDir)) {
    mkdir($dataDir, 0775, true);
}
if (!file_exists($dataFile)) {
    file_put_contents($dataFile, json_encode([]));
}

function loadWorkouts($dataFile) {
    $raw = file_get_contents($dataFile);
    $data = json_decode($raw, true);
    return is_array($data) ? $data : [];
}

function saveWorkouts($dataFile, $workouts) {
    file_put_contents($dataFile, json_encode($workouts, JSON_PRETTY_PRINT));
}

function respond($data, $code = 200) {
    http_response_code($code);
    echo json_encode($data);
    exit;
}

$action = $_GET['action'] ?? '';
$method = $_SERVER['REQUEST_METHOD'];

// --- List all workouts (id, name, updated_at only) ---
if ($method === 'GET' && $action === 'list') {
    $workouts = loadWorkouts($dataFile);
    $summary = array_map(function ($w) {
        return [
            'id' => $w['id'],
            'name' => $w['name'],
            'updated_at' => $w['updated_at'],
        ];
    }, $workouts);
    usort($summary, function ($a, $b) {
        return strcmp($b['updated_at'], $a['updated_at']);
    });
    respond(['workouts' => $summary]);
}

// --- Get one full workout, including its CSV body ---
if ($method === 'GET' && $action === 'get') {
    $id = $_GET['id'] ?? '';
    $workouts = loadWorkouts($dataFile);
    foreach ($workouts as $w) {
        if ($w['id'] === $id) {
            respond($w);
        }
    }
    respond(['error' => 'Workout not found'], 404);
}

// --- Create or update a workout ---
if ($method === 'POST' && $action === 'save') {
    $body = json_decode(file_get_contents('php://input'), true);
    if (!$body || empty($body['name']) || !isset($body['csv'])) {
        respond(['error' => 'name and csv are required'], 400);
    }

    $workouts = loadWorkouts($dataFile);
    $id = $body['id'] ?? '';
    $now = date('c');

    if ($id) {
        $found = false;
        foreach ($workouts as &$w) {
            if ($w['id'] === $id) {
                $w['name'] = $body['name'];
                $w['csv'] = $body['csv'];
                $w['updated_at'] = $now;
                $found = true;
                break;
            }
        }
        unset($w);
        if (!$found) {
            respond(['error' => 'Workout not found'], 404);
        }
    } else {
        $id = uniqid('w_', true);
        $workouts[] = [
            'id' => $id,
            'name' => $body['name'],
            'csv' => $body['csv'],
            'updated_at' => $now,
        ];
    }

    saveWorkouts($dataFile, $workouts);
    respond(['id' => $id, 'name' => $body['name'], 'updated_at' => $now]);
}

// --- Delete a workout ---
if ($method === 'POST' && $action === 'delete') {
    $body = json_decode(file_get_contents('php://input'), true);
    $id = $body['id'] ?? '';
    $workouts = loadWorkouts($dataFile);
    $remaining = array_values(array_filter($workouts, function ($w) use ($id) {
        return $w['id'] !== $id;
    }));
    saveWorkouts($dataFile, $remaining);
    respond(['success' => true]);
}

respond(['error' => 'Unknown action'], 400);
