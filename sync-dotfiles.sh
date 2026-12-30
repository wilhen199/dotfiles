#!/usr/bin/env zsh
#
# Back up the Tilix settings and sync this repository with GitHub.
# Only files already tracked by git are committed. To add a new file,
# review it and run "git add <file>" yourself first.
# If ~/dotfiles-main exists, its wallpapers folder (main branch) is synced too,
# including new images.

# Configuration
REPO_URL="https://github.com/wilhen199/dotfiles.git"
REPO_PATH="$HOME/dotfiles"
BRANCH="linux"

# Wallpapers: they live in the main branch, in their own folder (git worktree)
MAIN_PATH="$HOME/dotfiles-main"

# Tilix backup
TILIX_BACKUP="$REPO_PATH/tilix/tilix_backup.conf"

info() { echo -e "\n\e[0;36m$1\e[0m"; } # blue / cyan
ok()   { echo -e "\n\e[0;32m✅ $1\e[0m"; } # green
warn() { echo -e "\n\e[1;33m⚠️ $1\e[0m"; } # yellow
die()  { echo -e "\n\e[0;31m❌ $1\e[0m" >&2; exit 1; } # red

update_repo() {
    local current_branch

    if [ ! -d "$REPO_PATH/.git" ]; then
        info "⏳ Cloning repository..."
        git clone -b "$BRANCH" "$REPO_URL" "$REPO_PATH" || die "Could not clone the repository."
        cd "$REPO_PATH" || die "Cannot enter $REPO_PATH."
        return
    fi

    cd "$REPO_PATH" || die "Cannot enter $REPO_PATH."

    # Do not carry work in progress from another branch into this one
    current_branch=$(git branch --show-current)
    if [ "$current_branch" != "$BRANCH" ]; then
        die "You are on branch '$current_branch'. Switch to '$BRANCH' before syncing."
    fi

    info "🔄 Updating repo..."
    git pull --ff-only origin "$BRANCH" || die "Could not update the repository. Nothing was committed or pushed."
}

update_wallpapers() {
    # Optional: skipped on computers that do not have the folder
    [ -e "$MAIN_PATH/.git" ] || return 0

    info "🔄 Updating wallpapers..."
    git -C "$MAIN_PATH" pull --ff-only origin main || die "Could not update $MAIN_PATH. Nothing was committed or pushed."
}

backup_tilix() {
    local tilix_temp

    info "💾 Saving Tilix configuration..."
    if ! command -v dconf > /dev/null; then
        warn "dconf is not installed. Skipping Tilix backup."
        return
    fi

    # Dump to a temporary file first, so a failure does not touch the backup
    tilix_temp=$(mktemp) || die "Could not create a temporary file."
    if ! dconf dump /com/gexperts/Tilix/ > "$tilix_temp"; then
        warn "Could not read the Tilix configuration. Keeping the previous backup."
    elif [ ! -s "$tilix_temp" ]; then
        warn "Tilix configuration is empty. Keeping the previous backup."
    elif cp "$tilix_temp" "$TILIX_BACKUP"; then
        ok "Saved Tilix configuration in $TILIX_BACKUP"
    else
        warn "Could not write $TILIX_BACKUP."
    fi
    rm -f "$tilix_temp"
}

commit_and_push() {
    local answer untracked unpushed

    untracked=$(git ls-files --others --exclude-standard)
    if [ -n "$untracked" ]; then
        echo ""
        warn "New files that will NOT be included (use git add to include them):"
        echo "$untracked"
    fi

    unpushed=$(git rev-list --count "origin/$BRANCH..HEAD") || die "Could not compare with origin/$BRANCH."

    if git diff --quiet HEAD -- && [ "$unpushed" -eq 0 ]; then
        echo ""
        ok "No changes to sync"
        return
    fi

    info "Changes detected:"
    git --no-pager diff --stat HEAD --
    if [ "$unpushed" -gt 0 ]; then
        echo "Commits not pushed yet: $unpushed"
    fi

    printf "Push these changes to GitHub? (y/n) "
    read -r answer
    case "$answer" in
        [yYsS]) ;;
        *)
            warn "Nothing was committed or pushed. Run the script again when you are ready."
            return
            ;;
    esac

    if ! git diff --quiet HEAD --; then
        git add -u || die "Could not stage the changes."

        git commit -m "🔄 Automatic sync $(date +'%Y-%m-%d %H:%M')" || die "Commit failed. Nothing was pushed."
    fi

    info "🔄 Uploading changes to GitHub..."
    git push origin "$BRANCH" || die "Push failed. The commit is saved locally; run the script again to retry."
    ok "Dotfiles synced and pushed to GitHub"
}

push_wallpapers() {
    local answer changes unpushed

    [ -e "$MAIN_PATH/.git" ] || return 0
    cd "$MAIN_PATH" || die "Cannot enter $MAIN_PATH."

    # Unlike the linux branch, new files are included, but only inside wallpapers/
    changes=$(git status --short --untracked-files=all -- wallpapers)
    unpushed=$(git rev-list --count origin/main..HEAD) || die "Could not compare with origin/main."

    if [ -z "$changes" ] && [ "$unpushed" -eq 0 ]; then
        ok "No wallpaper changes to sync"
        return
    fi

    info "Wallpaper changes detected:"
    [ -n "$changes" ] && echo "$changes"
    [ "$unpushed" -gt 0 ] && echo "Commits not pushed yet: $unpushed"

    printf "Push the wallpapers to GitHub? (y/n) "
    read -r answer
    case "$answer" in
        [yYsS]) ;;
        *) warn "The wallpapers were not committed or pushed."; return ;;
    esac

    if [ -n "$changes" ]; then
        git add -- wallpapers || die "Could not stage the wallpapers."
        git commit -m "🖼️ Wallpapers sync $(date +'%Y-%m-%d %H:%M')" -- wallpapers || die "Commit failed. Nothing was pushed."
    fi
    git push origin main || die "Push failed. The commit is saved locally; run the script again to retry."
    ok "Wallpapers synced and pushed to GitHub"
}

# Everything runs from a function so that zsh reads the whole file before
# "git pull" can replace it.
main() {
    update_repo
    update_wallpapers
    backup_tilix
    commit_and_push
    push_wallpapers
}

main "$@"
exit
