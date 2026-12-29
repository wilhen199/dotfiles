#!/usr/bin/env zsh
#
# Back up the Tilix settings and sync this repository with GitHub.
# Only files already tracked by git are committed. To add a new file,
# review it and run "git add <file>" yourself first.

# Configuration
REPO_URL="https://github.com/wilhen199/dotfiles.git"
REPO_PATH="$HOME/dotfiles"
BRANCH="linux"

# Tilix backup
TILIX_BACKUP="$REPO_PATH/tilix/tilix_backup.conf"

info() { echo -e "\n\e[0;36m$1\e[0m"; }
ok()   { echo -e "\e[0;32m✅ $1\e[0m"; }
warn() { echo -e "\e[1;33m⚠️ $1\e[0m"; }
die()  { echo -e "\e[0;31m❌ $1\e[0m" >&2; exit 1; }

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

        if command -v gitleaks > /dev/null; then
            info "🔎 Looking for secrets..."
            gitleaks git --pre-commit --staged --redact \
                || die "gitleaks found secrets or failed. Nothing was committed; the changes are staged."
        else
            warn "gitleaks is not installed. Skipping the secret scan."
        fi

        git commit -m "🔄 Automatic sync $(date +'%Y-%m-%d %H:%M')" || die "Commit failed. Nothing was pushed."
    fi

    info "🔄 Uploading changes to GitHub..."
    git push origin "$BRANCH" || die "Push failed. The commit is saved locally; run the script again to retry."
    ok "Dotfiles synced and pushed to GitHub"
}

# Everything runs from a function so that zsh reads the whole file before
# "git pull" can replace it.
main() {
    update_repo
    backup_tilix
    commit_and_push
}

main "$@"
exit
