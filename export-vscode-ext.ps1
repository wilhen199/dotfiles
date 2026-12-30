# Export VS Code extensions (installed and disabled) so WSL can read them.
$OutDir = "$env:USERPROFILE\vscode-extensions"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# 1) All installed extensions
$installed = code --list-extensions 
$installed | Out-File -FilePath "$OutDir\installed.txt" -Encoding ascii

# 2) Disabled extensions (read from the Settings Sync file)
$syncFile = "$env:APPDATA\Code\User\sync\extensions\lastSyncextensions.json"
if (-not (Test-Path $syncFile)) {
    Write-Host "❌ Sync file not found: $syncFile" -ForegroundColor Red
    exit 1
}

$outer = Get-Content $syncFile -Raw | ConvertFrom-Json
$content = $outer.syncData.content
if (-not $content) {
    $content = $outer.content
}
if (-not $content) {
    Write-Host "❌ Could not find the extensions list inside the sync file." -ForegroundColor Red
    exit 1
}

$list = $content | ConvertFrom-Json
$disabled = @()
foreach ($ext in $list) {
    if ($ext.disabled -eq $true) {
        $id = $ext.identifier.id
        # Only count it if it is really installed in this Windows
        if ($installed -contains $id) {
            $disabled += $id
        }
    }
}
$disabled | Out-File -FilePath "$OutDir\disabled.txt" -Encoding ascii

Write-Host "✅ Installed: $($installed.Count)" -ForegroundColor Green
Write-Host "⏱️ Disabled:"
foreach ($_ in $disabled) {
    Write-host "$_" -ForegroundColor DarkGray
}
