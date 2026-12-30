#!/usr/bin/env bash
# Make this WSL distro match the VS Code extensions of Windows.
# Step 1: run export-vscode-ext.ps1 in Windows first.

# Find the folder where the Windows script saved the lists
WIN_HOME=$(cd /mnt/c && cmd.exe /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r')
LIST_DIR="$(wslpath "$WIN_HOME")/vscode-extensions"

info() { echo -e "\n\e[0;36m$1\e[0m"; } # blue / cyan
ok()   { echo -e "\n\e[0;32m✅ $1\e[0m"; } # green
warn() { echo -e "\n\e[1;33m⚠️ $1\e[0m"; } # yellow
die()  { echo -e "\n\e[0;31m❌ $1\e[0m" >&2; exit 1; } # red

# A valid extension ID looks like publisher.name
ID_REGEX='^[A-Za-z0-9_-]+\.[A-Za-z0-9._-]+$'

if [ ! -f "$LIST_DIR/installed.txt" ]; then
  die "Missing $LIST_DIR/installed.txt - run the Windows script first."
fi

# Clean the Windows lists (remove Windows line endings, keep only valid IDs)
tr -d '\r' < "$LIST_DIR/installed.txt" | grep -E "$ID_REGEX" > /tmp/vsc_installed.txt
if [ -f "$LIST_DIR/disabled.txt" ]; then
  tr -d '\r' < "$LIST_DIR/disabled.txt" | grep -E "$ID_REGEX" > /tmp/vsc_disabled.txt
else
  : > /tmp/vsc_disabled.txt
fi

# Wanted = installed in Windows and NOT disabled in Windows
# IMPORTANT: only the plain extension ID goes into this file
: > /tmp/vsc_wanted.txt
for ext in $(cat /tmp/vsc_installed.txt); do
  if grep -qixF "$ext" /tmp/vsc_disabled.txt; then
    warn "Skipping (disabled in Windows): $ext"
  else
    echo "$ext" >> /tmp/vsc_wanted.txt
  fi
done

if [ ! -s /tmp/vsc_wanted.txt ]; then
  die "Wanted list is empty. Nothing changed."
fi

# Extensions currently in this distro (keep only valid IDs, drops header lines)
code --list-extensions | tr -d '\r' | grep -E "$ID_REGEX" > /tmp/vsc_current.txt

# Install what is missing
for ext in $(cat /tmp/vsc_wanted.txt); do
  if grep -qixF "$ext" /tmp/vsc_current.txt; then
    ok "Already installed: $ext"
  else
    info "Installing: $ext"
    code --install-extension "$ext"
  fi
done

# Remove what is not wanted
for ext in $(cat /tmp/vsc_current.txt); do
  if grep -qixF "$ext" /tmp/vsc_wanted.txt; then
    :
  else
    info "Removing: $ext"
    code --uninstall-extension "$ext"
  fi
done

ok "Done."