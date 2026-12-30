# nixos-release-notify [check|test|test-update|upgrade|dry-run|update|update-dry-run|commit]
# Run through writeShellApplication (release-notify.nix), which adds "set -euo pipefail".

repo="$HOME/nixos"
file="$repo/home-manager.nix"
state="${XDG_STATE_HOME:-$HOME/.local/state}/nixos-release-notify"
mkdir -p "$state"

# sudo, nix-channel and nixos-rebuild come from the system.
PATH="/run/wrappers/bin:$PATH:/run/current-system/sw/bin"

# The release that will run after the next boot, so a finished upgrade is not offered again.
current="$(cut -d. -f1,2 /nix/var/nix/profiles/system/nixos-version)"
year="${current%.*}"
if [ "${current#*.}" = "05" ]; then
    next="$year.11"
    end_of_life="20$year-12-31"
else
    next="$((year + 1)).05"
    end_of_life="20$((year + 1))-06-30"
fi
today="$(date +%F)"

reachable() {
    curl --silent --fail --location --head --max-time 30 --output /dev/null "$1"
}

# The channel and branch appear weeks before the release, so also require the announcement.
available() {
    reachable "https://nixos.org/blog/announcements/20${next%.*}/nixos-${next%.*}${next#*.}/" &&
        reachable "https://channels.nixos.org/nixos-$next" &&
        reachable "https://github.com/nix-community/home-manager/archive/release-$next.tar.gz"
}

# Shows a notification and prints the chosen action, if any.
ask() {
    timeout 12h notify-send --app-name="NixOS" --icon=system-software-update \
        --urgency=critical --wait "$@" || [ $? -eq 124 ]
}

# Konsole runs as its own unit, so it stays open after this service ends.
in_terminal() {
    systemd-run --user --collect --quiet -- "$(command -v konsole)" --separate -e "$0" "$1"
}

# True once home-manager.nix is committed and pushed.
saved() {
    git -C "$repo" diff --quiet HEAD -- home-manager.nix &&
        [ -z "$(git -C "$repo" log --oneline '@{upstream}..HEAD' -- home-manager.nix)" ]
}

remind_commit() {
    [ -e "$state/commit-pending" ] || return 0
    if saved; then
        rm "$state/commit-pending"
        return 0
    fi
    choice="$(ask --action=commit="Commit and push" --action=later="Not now" \
        "Upgrade not saved to GitHub" "home-manager.nix still needs to be committed and pushed.")"
    if [ "$choice" = "commit" ]; then
        in_terminal commit
    fi
}

offer() {
    local mode="$1" title="NixOS $next is available" body
    if [[ "$today" > "$end_of_life" ]]; then
        body="NixOS $current stopped getting security updates on $end_of_life."
    else
        body="NixOS $current gets security updates until $end_of_life."
    fi
    choice="$(ask --action=upgrade="Upgrade" --action=later="Not now" "$title" "$body")"
    if [ "$choice" = "upgrade" ]; then
        in_terminal "$mode"
    fi
}

# True when the notification recorded in $1 has not been shown today.
due() {
    [ "$(cat "$state/$1" 2> /dev/null)" != "$today" ]
}

# True when the channel is ahead of the system that will run after the next boot.
# The version ends in the commit it was built from, such as 26.11.2421.93e159b2eb45.
update_available() {
    local installed latest
    installed="$(cat /nix/var/nix/profiles/system/nixos-version)"
    installed="${installed##*.}"
    latest="$(curl --silent --fail --location --max-time 30 \
        "https://channels.nixos.org/nixos-$current/git-revision")" || return 1
    [ -n "$latest" ] && [[ "$latest" != "$installed"* ]]
}

# The version of $1 in the system that will run after the next boot.
installed_version() {
    local bin
    for bin in "/nix/var/nix/profiles/system/sw/bin/$1" \
        "/nix/var/nix/profiles/system/etc/profiles/per-user/$(id -un)/bin/$1"; do
        if [ -x "$bin" ]; then
            "$bin" --version 2> /dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -n 1
            return
        fi
    done
}

# The version of $1 that the channel offers now.
channel_version() {
    nix-instantiate --eval --expr \
        "(import (fetchTarball \"https://channels.nixos.org/nixos-$current/nixexprs.tar.xz\") {}).$1.version" \
        2> /dev/null | tr -d '"'
}

# One line for each browser that the channel has a different version of.
browser_updates() {
    local browser old new
    for browser in firefox chromium; do
        old="$(installed_version "$browser")" || continue
        new="$(channel_version "$browser")" || continue
        if [ -n "$old" ] && [ -n "$new" ] && [ "$old" != "$new" ]; then
            echo "${browser^} $old → $new"
        fi
    done
}

offer_update() {
    local title="NixOS updates are available" body browsers
    body="There are newer packages for NixOS $current."
    browsers="$(browser_updates)"
    if [ -n "$browsers" ]; then
        title="Browser update available"
        body="$browsers"
    fi
    choice="$(ask --action=upgrade="Upgrade" --action=later="Not now" "$title" "$body")"
    if [ "$choice" = "upgrade" ]; then
        in_terminal "$1"
    fi
}

# Notifications are shown side by side, so an unanswered one does not hold back another.
check() {
    if due last-notified; then
        if available; then
            echo "$today" > "$state/last-notified"
            offer upgrade &
        elif [[ "$today" > "$end_of_life" ]]; then
            echo "$today" > "$state/last-notified"
            ask "NixOS $current is out of support" \
                "No security updates since $end_of_life. Could not confirm that $next is available." > /dev/null &
        fi
    fi
    if due last-notified-update && update_available; then
        echo "$today" > "$state/last-notified-update"
        offer_update update &
    fi
    wait
}

pause() {
    echo
    read -r -p "Press Enter to close this window. " _
}

confirm() {
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" == [yY] ]]
}

commit_and_push() {
    if git -C "$repo" diff --quiet HEAD -- home-manager.nix ||
        git -C "$repo" commit -m "home-manager: follow the new NixOS release" -- home-manager.nix; then
        if git -C "$repo" push; then
            rm -f "$state/commit-pending"
            echo "Committed and pushed."
            return 0
        fi
    fi
    echo "Not saved to GitHub. You will be reminded tomorrow."
}

backup=""
switched=0

# Undoes a half-finished upgrade: a failed build, a cancel or a closed window.
restore() {
    [ -n "$backup" ] || return 0
    # Keep going if the window is already closed, and restore the file before printing.
    set +e
    cp "$backup" "$file"
    echo
    echo "Upgrade not completed. Restoring $current."
    if [ "$switched" = 1 ]; then
        sudo nix-channel --add "https://channels.nixos.org/nixos-$current" nixos
        sudo nix-channel --update nixos
    fi
    rm -f "$backup"
    backup=""
    pause
}

upgrade() {
    local dry="$1" new preview had_edits=0
    echo "Upgrade NixOS $current to $next"
    echo "Release notes: https://nixos.org/manual/nixos/stable/release-notes"
    echo
    if ! grep -q "release-$current\.tar\.gz" "$file"; then
        echo "$file does not point to release-$current. Nothing was changed."
        pause
        return 1
    fi
    new="$(mktemp)"
    sed -e "s/release-${current/./\\.}/release-$next/g" \
        -e "s/nixpkgs (${current/./\\.})/nixpkgs ($next)/" "$file" > "$new"
    echo "This script will patch $file"
    read -r -p "Do you want to preview the patch to be applied? [Y/n] " preview
    if [[ "$preview" != [nN] ]]; then
        echo
        diff -u "$file" "$new" || true
        echo
    fi
    if ! confirm "Apply this patch and upgrade?"; then
        rm "$new"
        if [ "$dry" = 1 ]; then
            echo "Test run. Nothing was changed."
            pause
        fi
        return 0
    fi
    if [ "$dry" = 1 ]; then
        rm "$new"
        echo "Test run. Nothing was changed."
        pause
        return 0
    fi
    git -C "$repo" diff --quiet HEAD -- home-manager.nix || had_edits=1

    backup="$(mktemp)"
    cp "$file" "$backup"
    trap restore EXIT
    trap 'exit 1' HUP INT TERM
    cat "$new" > "$file"
    rm "$new"

    switched=1
    sudo nix-channel --add "https://channels.nixos.org/nixos-$next" nixos
    sudo nix-channel --update nixos
    sudo nixos-rebuild boot

    rm "$backup"
    backup=""
    trap - EXIT HUP INT TERM

    echo
    echo "NixOS $next is built. Reboot when you are ready."
    echo
    touch "$state/commit-pending"
    if [ "$had_edits" = 1 ]; then
        echo "home-manager.nix already had uncommitted edits, so commit it yourself."
    elif confirm "Commit and push now?"; then
        commit_and_push
    fi
    pause
}

update() {
    echo "Update NixOS $current"
    echo
    if confirm "Download and install the latest updates?"; then
        if [ "$1" = 1 ]; then
            echo "Test run. Nothing was changed."
        elif sudo nixos-rebuild boot --upgrade; then
            echo
            echo "Updates are built. Reboot when you are ready."
        else
            echo
            echo "Update failed. Your running system is unchanged."
        fi
        pause
    fi
}

case "${1:-check}" in
    check)
        remind_commit &
        if [ "$current" != "$(cut -d. -f1,2 /run/current-system/nixos-version)" ]; then
            wait
            exit 0 # upgraded, waiting for a reboot
        fi
        check
        ;;
    test) offer dry-run ;;
    test-update) offer_update update-dry-run ;;
    update) update 0 ;;
    update-dry-run) update 1 ;;
    upgrade) upgrade 0 ;;
    dry-run) upgrade 1 ;;
    commit)
        git -C "$repo" diff HEAD -- home-manager.nix
        if confirm "Commit and push this?"; then
            commit_and_push
        fi
        pause
        ;;
    *)
        echo "usage: nixos-release-notify [check|test|test-update]" >&2
        exit 2
        ;;
esac
