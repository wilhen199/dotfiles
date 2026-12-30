# ============================================================
# Prerequisite: PowerShell 7 must be installed.
# Run this script with: pwsh -File .\install.ps1
# ============================================================

# 1. Require PowerShell 7 (Core edition)
if ($PSVersionTable.PSEdition -ne 'Core') {
    Write-Warning "⚠️  This script requires PowerShell 7. Run it with: pwsh -File `"$PSCommandPath`""
    exit 1
}

# 2. Require execution as Administrator (no auto-elevation)
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "⚠️  This script must be run as Administrator."
    Write-Host "Please open PowerShell 7 as Administrator and run this script again:" -ForegroundColor Yellow
    Write-Host "  pwsh -File `"$PSCommandPath`"" -ForegroundColor Yellow
    exit 1
}

# 3. Refresh environment variables in this session
function Update-SessionEnvironment {
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machinePath;$userPath"

    $env:POSH_THEMES_PATH = [Environment]::GetEnvironmentVariable('POSH_THEMES_PATH', 'User')
    if (-not $env:POSH_THEMES_PATH) {
        $env:POSH_THEMES_PATH = [Environment]::GetEnvironmentVariable('POSH_THEMES_PATH', 'Machine')
    }
}

# 4. Install Git if it is missing (needed to clone the repo)
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "`n=== Installing Git... ===" -ForegroundColor Cyan
    winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements
    Update-SessionEnvironment
}

# 5. Clone the dotfiles repo if it is not already on this machine
$repoURL = "https://github.com/wilhen199/dotfiles.git"
$dotfilesPath = "$env:USERPROFILE\dotfiles"
$branch = "windows"

if (-not (Test-Path "$dotfilesPath\WF.omp.json")) {
    Write-Host "`n=== Cloning dotfiles repo... ===" -ForegroundColor Cyan
    git clone -b $branch $repoURL $dotfilesPath
}

# 6. Install Oh My Posh using winget
Write-Host "`n=== Installing Oh My Posh... ===" -ForegroundColor Cyan
winget install JanDeDobbeleer.OhMyPosh -s winget --accept-package-agreements --accept-source-agreements
Update-SessionEnvironment

# 7. Prepare the themes folder and the POSH_THEMES_PATH variable
$themesDir = "$env:LOCALAPPDATA\Programs\oh-my-posh\themes"

if (-not (Test-Path "$themesDir\jandedobbeleer.omp.json")) {
    Write-Host "`n=== Downloading Oh My Posh themes (all of them)... ===" -ForegroundColor Cyan
    New-Item -ItemType Directory -Path $themesDir -Force | Out-Null
    $themesZip = "$env:TEMP\oh-my-posh-themes.zip"
    Invoke-WebRequest -Uri "https://github.com/JanDeDobbeleer/oh-my-posh/releases/latest/download/themes.zip" -OutFile $themesZip
    Expand-Archive -Path $themesZip -DestinationPath $themesDir -Force
    Remove-Item $themesZip -Force
}

if (-not [Environment]::GetEnvironmentVariable('POSH_THEMES_PATH', 'User')) {
    [Environment]::SetEnvironmentVariable('POSH_THEMES_PATH', $themesDir, 'User')
}
Update-SessionEnvironment
if (-not $env:POSH_THEMES_PATH) { $env:POSH_THEMES_PATH = $themesDir }

# 8. Create the PowerShell profile if it does not exist
if (!(Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }

# 9. Install Nerd Fonts for the current user.
#    Each font is skipped if all its files are already installed.
#    Hack: terminal. Agave: VS Code.
$userFonts = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
$regPath = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"

# Name = download name in nerd-fonts releases, Count = number of .ttf files in the archive
$fonts = @(
    @{ Name = "Hack"; Count = 12 }
    @{ Name = "Agave"; Count = 6 }
)

foreach ($font in $fonts) {
    $name = $font.Name
    $installed = @(Get-ChildItem "$env:windir\Fonts\${name}NerdFont*", "$userFonts\${name}NerdFont*" -ErrorAction SilentlyContinue).Count

    if ($installed -ge $font.Count) {
        Write-Host "`n=== $name Nerd Font already installed, skipping ===" -ForegroundColor Green
        continue
    }

    Write-Host "`n=== Installing $name Nerd Font... ===" -ForegroundColor Cyan

    # .tar.xz is ~6x smaller than the .zip; tar.exe is included in Windows 10/11
    $archive = "$env:TEMP\$name.tar.xz"
    $extractDir = "$env:TEMP\FontExtract_$([guid]::NewGuid())"
    Invoke-WebRequest -Uri "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$name.tar.xz" -OutFile $archive
    New-Item -ItemType Directory -Path $extractDir -Force | Out-Null
    tar -xf $archive -C $extractDir
    if ($LASTEXITCODE -ne 0) { Write-Host "❌ Could not extract $archive" -ForegroundColor Red }

    # Copy straight to the user fonts folder and register it: no Windo      ws popup.
    # Fonts that are already installed are kept as they are: apps that use the font
    # (Windows Terminal, VS Code) keep the files locked, so they cannot be overwritten anyway.
    if (-not (Test-Path $userFonts)) { New-Item -ItemType Directory -Path $userFonts -Force | Out-Null }

    Get-ChildItem -Path $extractDir -Filter "*.ttf" | ForEach-Object {
        if (Test-Path -LiteralPath "$userFonts\$($_.Name)") {
            Write-Host "Already installed: $($_.Name)" -ForegroundColor DarkGray
            return
        }
        try {
            Copy-Item -LiteralPath $_.FullName -Destination "$userFonts\$($_.Name)" -Force -ErrorAction Stop
            # Drop old registrations of this file so it is not listed twice
            $target = "$userFonts\$($_.Name)"
            (Get-ItemProperty $regPath).PSObject.Properties | Where-Object { $_.Value -eq $target } |
            ForEach-Object { Remove-ItemProperty -Path $regPath -Name $_.Name -ErrorAction SilentlyContinue }
            New-ItemProperty -Path $regPath -Name "$($_.BaseName) (TrueType)" -Value $target -PropertyType String -Force | Out-Null
            Write-Host "Installed font: $($_.Name)" -ForegroundColor Green
        }
        catch {
            Write-Host "⚠️ Could not install $($_.Name): $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    Remove-Item $archive -Force -ErrorAction SilentlyContinue
    Remove-Item $extractDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 10. Link dotfiles: the files on this machine become symlinks to the repo
#     (edit either one, it is the same file; sync-dotfiles.ps1 only has to commit/push)
Write-Host "`n=== Linking dotfiles... ===" -ForegroundColor Cyan

# File in the repo (key) -> local location of the link (value)
$dotfiles = @{
    "PS_profile.ps1"   = $PROFILE
    "WT_settings.json" = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
    "WF.omp.json"      = "$themesDir\WF.omp.json"
}

foreach ($source in $dotfiles.Keys) {
    $link = $dotfiles[$source]
    $repoFile = Join-Path $dotfilesPath $source

    if (-not (Test-Path $repoFile)) {
        Write-Host "⚠️ Warning: Not found $repoFile" -ForegroundColor Yellow
        continue
    }

    $linkDir = Split-Path $link
    if (-not (Test-Path $linkDir)) {
        New-Item -ItemType Directory -Path $linkDir -Force | Out-Null
    }

    $backup = $null
    $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($existing) {
        # Already linked to the repo file: nothing to do
        if ($existing.LinkType -eq 'SymbolicLink' -and $existing.Target -contains $repoFile) {
            Write-Host "✅ Already linked: $link" -ForegroundColor Green
            continue
        }
        # A real file (or a link to somewhere else): move it aside, never delete it
        $backup = "$link.bak"
        if (Test-Path $backup) { $backup = "$link.$(Get-Date -Format 'yyyyMMddHHmmss').bak" }
        Move-Item -LiteralPath $link -Destination $backup -Force
        Write-Host "💾 Backup: $backup" -ForegroundColor DarkGray
    }

    try {
        New-Item -ItemType SymbolicLink -Path $link -Target $repoFile -ErrorAction Stop | Out-Null
        Write-Host "🔗 Linked: $link → $repoFile" -ForegroundColor Green
    }
    catch {
        Write-Host "❌ Could not link $link : $($_.Exception.Message)" -ForegroundColor Red
        # Put the original file back so nothing is left without a config
        if ($backup -and (Test-Path -LiteralPath $backup)) {
            Move-Item -LiteralPath $backup -Destination $link -Force
            Write-Host "↩️ Restored original: $link" -ForegroundColor Yellow
        }
    }
}

# 11. Icons of the Windows Terminal profiles (Fedora, Ubuntu).
#      The PowerToys command palette only understands a full absolute path, so they are copied
#      to C:\ProgramData, a path that is the same for every user (no user name in it).
$iconsDir = "$env:ProgramData\dotfiles\ico"
New-Item -ItemType Directory -Path $iconsDir -Force | Out-Null
Copy-Item -Path "$dotfilesPath\ico\*.ico" -Destination $iconsDir -Force
Write-Host "🖼️ Icons copied to $iconsDir" -ForegroundColor Green

# 12. Install Coreutils, bat, lsd, fzf
Write-Host "`n=== Installing Coreutils... ===" -ForegroundColor Cyan
winget install Microsoft.Coreutils --accept-package-agreements --accept-source-agreements

Write-Host "`n=== Installing bat... ===" -ForegroundColor Cyan
winget install sharkdp.bat --scope machine --accept-package-agreements --accept-source-agreements

Write-Host "`n=== Installing lsd... ===" -ForegroundColor Cyan
winget install -e --id lsd-rs.lsd --scope machine --accept-package-agreements --accept-source-agreements

Write-Host "`n=== Installing fzf... ===" -ForegroundColor Cyan
winget install -e --id junegunn.fzf --scope machine --accept-package-agreements --accept-source-agreements

# winget leaves the machine-scope portable packages unreadable for non-elevated sessions:
# give the Users group read/execute (S-1-5-32-545) so bat, lsd and fzf run without admin.
Write-Host "`n=== Fixing permissions of machine-scope packages... ===" -ForegroundColor Cyan
icacls "$env:ProgramFiles\WinGet\Packages" /grant "*S-1-5-32-545:(OI)(CI)RX" /T /C /Q | Out-Null

# 13. Install PowerShell modules (PSFzf, Terminal-Icons)
Write-Host "`n=== Installing PowerShell modules... ===" -ForegroundColor Cyan

if (-not (Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue)) {
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser
}
if ((Get-PSRepository -Name PSGallery).InstallationPolicy -ne 'Trusted') {
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
}

$modules = @("PSFzf", "Terminal-Icons")
foreach ($module in $modules) {
    if (-not (Get-Module -ListAvailable -Name $module)) {
        Write-Host "Installing module: $module" -ForegroundColor Yellow
        Install-Module -Name $module -Scope CurrentUser -Force -AllowClobber
    }
    else {
        Write-Host "Module already installed: $module" -ForegroundColor Green
    }
}

# 14. Verification
Write-Host "`n=== Verification ===" -ForegroundColor Cyan
Update-SessionEnvironment
foreach ($tool in 'bat', 'lsd', 'fzf') {
    $cmd = Get-Command $tool -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "✅ $tool -> $($cmd.Source)" -ForegroundColor Green
    }
    else {
        Write-Host "❌ $tool NOT found. Install it manually: winget install <id> (see step 12), then reopen the terminal." -ForegroundColor Red
    }
}
Get-Module -ListAvailable PSFzf, Terminal-Icons | Select-Object Name, Version
Write-Host "Theme file: $themesDir\WF.omp.json -> $(Test-Path "$themesDir\WF.omp.json")"
Write-Host "POSH_THEMES_PATH: $([Environment]::GetEnvironmentVariable('POSH_THEMES_PATH', 'User'))"

Write-Host "`n=== Installation completed ===" -ForegroundColor Cyan
Write-Host "Please close and reopen Windows Terminal (both normal and as Administrator)." -ForegroundColor Yellow