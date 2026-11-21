#!/usr/bin/env bash
# Deletes every .venv folder in the profile repo and every repo under my_repos/, the reverse of sync_lock_uv.sh.
# Nested projects are included. The folders are listed first and nothing is deleted until the answer is yes.
# Run sync_lock_uv.sh afterwards to recreate the environments.

# Stop on unset variables so typos are caught early.
set -u

# Resolve the workspace root: this script lives in AukeB/scripts/, so two levels up is the Projects folder.
BASE="$(cd "$(dirname "$0")/../.." && pwd)"

# Build the list of repos to search: the profile repo first, then every folder under my_repos/public and my_repos/private.
repos=("$BASE/AukeB")
for dir in "$BASE"/my_repos/public/*/ "$BASE"/my_repos/private/*/; do
    # Strip the trailing slash so path joins work cleanly.
    repos+=("${dir%/}")
done

# Collect every .venv folder. A .venv is pruned once found, so its contents are not searched,
# and .git and node_modules are skipped. -print0 and read -d '' keep paths with spaces intact.
venvs=()
for repo in "${repos[@]}"; do
    [ -d "$repo" ] || continue
    while IFS= read -r -d '' venv; do
        venvs+=("$venv")
    done < <(find "$repo" \( -name .git -o -name node_modules \) -prune -o -type d -name .venv -prune -print0)
done

if [ ${#venvs[@]} -eq 0 ]; then
    printf '\033[32mNo .venv folders found.\033[0m\n'
    exit 0
fi

# Show each folder with its size, relative to the workspace root.
printf '\033[1;36mFound %d .venv folder(s):\033[0m\n' "${#venvs[@]}"
for venv in "${venvs[@]}"; do
    size="$(du -sh "$venv" 2>/dev/null | cut -f1)"
    printf '  %6s  %s\n' "$size" "${venv#"$BASE"/}"
done

read -r -p "Delete these folders? [y/N] " answer
if [[ ! "$answer" =~ ^[Yy]$ ]]; then
    echo "Nothing deleted."
    exit 0
fi

# Delete each folder and remember the ones that could not be removed.
failed=()
for venv in "${venvs[@]}"; do
    label="${venv#"$BASE"/}"
    if rm -rf -- "$venv"; then
        printf '\033[32mremoved:\033[0m %s\n' "$label"
    else
        printf '\033[31mremove failed:\033[0m %s\n' "$label"
        failed+=("$label")
    fi
done

echo
if [ ${#failed[@]} -eq 0 ]; then
    printf '\033[32mAll .venv folders removed.\033[0m\n'
else
    printf '\033[31mFailed: %s\033[0m\n' "${failed[*]}"
    exit 1
fi
