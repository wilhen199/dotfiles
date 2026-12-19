###################################################################################################
#    RESTORE: Copies dotfiles FROM repo TO this local machine.
#    Run this after you edit a file inside the dotfiles repo and what that change applied locally.
###################################################################################################

# Configuration
$repoURL = "https://github.com/wilhen199/dotfiles.git"
$repoPath = "$env:USERPROFILE\dotfiles"
$branch = "windows"

# Find the Oh My Posh themes folder
if ($env:POSH_THEMES_PATH) {
    $themesDir = $env:POSH_THEMES_PATH
}
else {
    $themesDir = "$env:LOCALAPPDATA\Programs\oh-my-posh\themes"
}

# File in the repo (key) -> local destination (value)
$dotfiles = @{
    "PS_profile.ps1"   = $PROFILE
    "WT_settings.json" = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
    "WF.omp.json"      = (Join-Path $themesDir "WF.omp.json")
}

# Clone or update the repo
if (-Not (Test-Path $repoPath)) {
    Write-Host = "⏳ Cloning repository..." -ForegroundColor Cyan
    git clone $repoURL $repoPath
}

Set-Location $repoPath
git checkout $branch
git pull origin $branch
Write-Host ""

# Restore files from the repo to local locations
foreach ($source in $dotfiles.Keys) {
    $target = $dotfiles[$source]
    $repoFile = Join-Path $repoPath $source

    if (Test-Path $repoFile) {
        $targetDir = Split-Path $target
        if (-not (Test-Path $targetDir)) {
            New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
        }

        Copy-Item -Path $repoFile -Destination $target -Force
        Write-Host "`n✅ Restored: $repoFile → $target" -ForegroundColor Green
    }
    else {
        Write-Host "`n⚠️ Warning: $repoFile not found in the repo" -ForegroundColor Yellow
    }
}

Write-Host "`n✅ Dotfiles restoration completed." -ForegroundColor Green
Write-Host "`nClose and reopen Windows Terminal to see the changes." -ForegroundColor Cyan