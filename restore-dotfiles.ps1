###################################################################################################
#    RESTORE: Pulls the latest dotfiles from GitHub.
#    The local config files are symlinks to the repo (see install.ps1), so pulling
#    the repo already applies the changes. Run install.ps1 first on a new machine.
###################################################################################################

# Configuration
$repoURL = "https://github.com/wilhen199/dotfiles.git"
$repoPath = "$env:USERPROFILE\dotfiles"
$branch = "windows"

# Clone or update the repo
if (-Not (Test-Path $repoPath)) {
    Write-Host "⏳ Cloning repository..." -ForegroundColor Cyan
    git clone -b $branch $repoURL $repoPath
}

Set-Location $repoPath
git checkout $branch
git pull origin $branch

Write-Host "`n✅ Dotfiles updated." -ForegroundColor Green
Write-Host "`nClose and reopen Windows Terminal to see the changes." -ForegroundColor Cyan
