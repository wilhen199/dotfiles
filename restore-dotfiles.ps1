###################################################################################################
#    RESTORE: Pulls the latest dotfiles from GitHub.
#    The local config files are symlinks to the repo (see install.ps1), so pulling
#    the repo already applies the changes. Run install.ps1 first on a new machine.
#    It also downloads/updates the wallpapers (branch main, only the wallpapers folder,
#    as a sparse worktree of this repo in ..\dotfiles-main).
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

# Wallpapers: branch main, sparse checkout with only the wallpapers folder
$wallPath = "$env:USERPROFILE\dotfiles-main"
if (-Not (Test-Path $wallPath)) {
    Write-Host "`n⏳ Creating wallpapers worktree (main, only the wallpapers folder)..." -ForegroundColor Cyan
    git -C $repoPath worktree add --no-checkout ../dotfiles-main main
    git -C $wallPath sparse-checkout set --no-cone '/wallpapers/'
    git -C $wallPath checkout main
}
else {
    Write-Host "`n🔄 Updating wallpapers..." -ForegroundColor Cyan
    git -C $wallPath pull origin main
}

Write-Host "`n✅ Dotfiles updated." -ForegroundColor Green
Write-Host "`nClose and reopen Windows Terminal to see the changes." -ForegroundColor Cyan
