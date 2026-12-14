<?php
require __DIR__ . '/config.php';
$q = isset($_GET['q']) ? trim($_GET['q']) : '';
$rows = [];
$error = '';
if ($q !== '') {
    // Spread reads across the primary and the read replica.
    $host = (rand(0, 1) === 1) ? $DB_READ_HOST : $DB_HOST;
    mysqli_report(MYSQLI_REPORT_OFF);
    $db = new mysqli($host, $DB_USER, $DB_PASS, $DB_NAME);
    if ($db->connect_errno) {
        $error = 'Database unavailable.';
    } else {
        $like = '%' . $q . '%';
        $stmt = $db->prepare('SELECT DISTINCT module, command, description, example FROM cheatsheets WHERE description LIKE ? OR command LIKE ? LIMIT 20');
        $stmt->bind_param('ss', $like, $like);
        $stmt->execute();
        $rows = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    }
}
?>
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>PowerShell Cheat Sheet</title></head>
<body>
<h1>PowerShell Cheat Sheet</h1>
<form method="get"><input name="q" value="<?= htmlspecialchars($q) ?>" placeholder="Search, e.g. file" autofocus> <button>Search</button></form>
<?php if ($error): ?><p><?= htmlspecialchars($error) ?></p>
<?php elseif ($q !== ''): ?>
<p><?= count($rows) ?> result(s)</p>
<table border="1" cellpadding="4">
<tr><th>Module</th><th>Command</th><th>Description</th><th>Example</th></tr>
<?php foreach ($rows as $r): ?>
<tr><td><?= htmlspecialchars($r['module']) ?></td><td><?= htmlspecialchars($r['command']) ?></td><td><?= htmlspecialchars($r['description']) ?></td><td><code><?= htmlspecialchars($r['example']) ?></code></td></tr>
<?php endforeach; ?>
</table>
<?php endif; ?>
</body></html>
