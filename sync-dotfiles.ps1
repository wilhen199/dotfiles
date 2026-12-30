############################################################################################
#    SYNC: Commits and pushes the changes made in the dotfiles repo.
#    The local config files are symlinks to the repo (see install.ps1), so there is
#    nothing to copy: editing the profile, Windows Terminal settings, etc. already
#    edits the repo. Run this to save those changes to GitHub.
#    It also pushes new/changed wallpapers (branch main, folder dotfiles-main\wallpapers).
############################################################################################

# Configuration
$repoPath = "$env:USERPROFILE\dotfiles"
$branch = "windows"

Set-Location $repoPath
Write-Host "git checkout windows" -ForegroundColor Cyan
git checkout $branch

# Push changes
$changes = git status --porcelain
if ($changes) {
    Write-Host "`nChanges detected:" -ForegroundColor Cyan
    git status --short
    git diff --stat

    $answer = Read-Host "`nPush these changes to GitHub? (y/n)"
    if ($answer.Trim().ToLower() -in @("s", "y")) {
        Write-Host "`n🔄 Uploading change to  GitHub..." -ForegroundColor Cyan
        # Tracked files + the ico folder, never "git add ."
        git add -u
        git add ico
        git commit -m "🔄 Automatic sync $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
        git push origin $branch
        Write-Host "`n✅ Dotfiles synced and pushed to GitHub" -ForegroundColor Green
    }
    else {
        Write-Host "`n⏸️ Not pushed. Run the script again to push." -ForegroundColor Yellow
    }
}
else {
    Write-Host "`n✅ No new changes" -ForegroundColor Green
}

# Wallpapers: branch main, sparse checkout with only the wallpapers folder
$wallPath = "$env:USERPROFILE\dotfiles-main"
if (Test-Path $wallPath) {
    Write-Host "`n=== Wallpapers (main) ===" -ForegroundColor Cyan
    if (git -C $wallPath status --porcelain) {
        git -C $wallPath status --short

        $answer = Read-Host "`nPush these wallpaper changes to GitHub? (y/n)"
        if ($answer.Trim().ToLower() -in @("s", "y")) {
            # "add wallpapers" also picks up new files, which "add -u" would skip
            git -C $wallPath add wallpapers
            git -C $wallPath commit -m "🔄 Automatic sync wallpapers $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
            git -C $wallPath push origin main
            Write-Host "`n✅ Wallpapers pushed to GitHub" -ForegroundColor Green
        }
        else {
            Write-Host "`n⏸️ Not pushed. Run the script again to push." -ForegroundColor Yellow
        }
    }
    else {
        Write-Host "`n✅ No new wallpapers" -ForegroundColor Green
    }
}
