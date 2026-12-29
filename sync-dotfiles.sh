#!/bin/zsh

# Configuration
REPO_URL="https://github.com/wilhen199/dotfiles.git"
REPO_PATH="$HOME/dotfiles"
BRANCH="linux"

# Tilix backup
TILIX_BACKUP="$REPO_PATH/tilix/tilix_backup.conf"

# Clone and update
if [ ! -d "$REPO_PATH/.git" ]; then
    echo -e "\n\e[0;36m⏳ Cloning repository...\e[0m"
    git clone "$REPO_URL" "$REPO_PATH"
else
    echo -e "\n\e[0;36m🔄 Updating repo...\e[0m"
    cd "$REPO_PATH" || exit
    git checkout "$BRANCH"
    git pull origin "$BRANCH"
fi

# Backup Tilix configuration
echo -e "\n\e[0;36m💾 Saving Tilix configuration...\e[0m"
if command -v dconf > /dev/null; then
    # Dump to a temporary file first, so the backup is not touched yet
    TILIX_TEMP=$(mktemp)

    if dconf dump /com/gexperts/Tilix/ > "$TILIX_TEMP"; then
        # -s is true only if the file is not empty
        if [ -s "$TILIX_TEMP" ]; then
            cp "$TILIX_TEMP" "$TILIX_BACKUP"
            echo -e "\e[0;32m✅ Saved Tilix configuration in $TILIX_BACKUP\e[0m"
        else
            echo -e "\e[1;33m⚠️ Tilix configuration is empty. Keeping the previous backup.\e[0m"
        fi
    else
        echo -e "\e[31m❌ Error: could not save the Tilix configuration\e[0m"
    fi

    rm -f "$TILIX_TEMP"
else
    echo -e "\e[1;33m⚠️ dconf is not installed. Skipping Tilix backup.\e[0m"
fi

# Push changes
cd "$REPO_PATH" || exit
if [ -n "$(git status --porcelain)" ]; then
    echo ""
    echo -e "\e[0;36mChanges detected:\e[0m"
    git status --short
    git diff --stat

    printf "Push these changes to GitHub? (y/n) "
    read -r ANSWER

    ANSWER=$(echo "$ANSWER" | tr '[:upper:]' '[:lower:]')
    if [ "$ANSWER" = "y" ] || [ "$ANSWER" = "s" ]; then
        echo -e "\n\e[0;36m🔄 Uploading change to  GitHub...\e[0m"
        git add .
        git commit -m "🔄 Automatic sync $(date +'%Y-%m-%d %H:%M')"
        git push origin "$BRANCH"
        echo -e "\n\e[0;32m✅ Dotfiles synced and pushed to GitHub"
    else
        echo -e "\n\e[1;33m⏸️ Copied to the repo but not pushed. Run the script again to push.'\e[0m"
    fi
else
    echo ""
    echo -e "\e[0;32m✅ No new changes\e[0m"
fi