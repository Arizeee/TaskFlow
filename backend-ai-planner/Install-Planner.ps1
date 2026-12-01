param([string]$BackendPath = 'D:\Laragon\www\taskflow-api')
$ErrorActionPreference = 'Stop'
$backend = (Resolve-Path -LiteralPath $BackendPath).Path
$payload = Join-Path $PSScriptRoot 'payload'
if (!(Test-Path -LiteralPath (Join-Path $backend 'artisan'))) { throw 'Target bukan project Laravel.' }
$routePath = Join-Path $backend 'routes\api.php'
$routeText = [IO.File]::ReadAllText($routePath)
$include = "require __DIR__.'/ai_planner.php';"
if ($routeText.Contains('?>')) { throw 'Hapus closing PHP tag di routes/api.php sebelum memasang include.' }
$files = @(Get-ChildItem -LiteralPath $payload -Recurse -File)

# Preflight all destinations before writing; never overwrite a different implementation.
foreach ($file in $files) {
    $relative = $file.FullName.Substring($payload.Length).TrimStart('\')
    $target = Join-Path $backend $relative
    if (Test-Path -LiteralPath $target) {
        if ((Get-FileHash -LiteralPath $target).Hash -ne (Get-FileHash -LiteralPath $file.FullName).Hash) {
            throw "File sudah ada dan berbeda: $target. Periksa manual; pemasangan dihentikan."
        }
    }
}
$backup = Join-Path $backend ('storage\app\planner-install-backups\' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -LiteralPath $routePath -Destination (Join-Path $backup 'api.php')
foreach ($file in $files) {
    $relative = $file.FullName.Substring($payload.Length).TrimStart('\')
    $target = Join-Path $backend $relative
    if (!(Test-Path -LiteralPath $target)) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target
    }
}
if (!$routeText.Contains($include)) {
    [IO.File]::WriteAllText($routePath, $routeText.TrimEnd() + "`r`n`r`n" + $include + "`r`n", [Text.UTF8Encoding]::new($false))
}
Write-Output 'File AI Planner dipasang. API reguler tetap menggunakan controller yang sama.'
Write-Output "Backup routes/api.php: $backup"
Write-Output 'Belum menjalankan migration, mengubah .env, menghapus cache, atau melakukan pengujian.'
Write-Output 'Lanjutkan konfigurasi .env dan perintah pada README.md paket ini.'
