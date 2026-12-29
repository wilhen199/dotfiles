############################################################################################
#    SYNC: Commits and pushes the changes made in the dotfiles repo.
#    The local config files are symlinks to the repo (see install.ps1), so there is
#    nothing to copy: editing the profile, Windows Terminal settings, etc. already
#    edits the repo. Run this to save those changes to GitHub.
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
