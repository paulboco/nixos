{ pkgs, lib, ... }:

# Shows a dialog window at every Plasma login until Sublime Text and Sublime Merge each
# have a license file. Once both exist, nothing is shown.
#
# The checklist covers the manual steps after the first rebuild and reboot: logging in to
# the browsers' accounts, restoring the Sublime Text settings, and the two licenses.
#
# The dialog has two buttons:
#   - "Log in and clone": opens a terminal and runs the setup script below, which
#       1. logs in to GitHub (gh device login: a one-time code, entered in a browser)
#       2. restores the Sublime Text settings with install-sublime-text-config.sh
#          (from a temporary clone of nixos-sublime-text-config, deleted afterward)
#       3. clones browser-mojo (the Chrome extension) to ~/.extensions/browser-mojo
#     Then the dialog comes back, so the license steps are still on screen.
#   - "Close": closes the dialog. It returns at the next login while a license is missing.
#
# The packages come from modules/sublime.nix. Sublime Merge's settings come from
# home-manager/sublime-merge.nix. The licenses are entered by hand.
# Sublime writes each license to <config folder>/Local/.
# Check the file names with: ls ~/.config/sublime-text/Local ~/.config/sublime-merge/Local
#
# The first rebuild runs inside a live Plasma session, and Home Manager starts the new
# service right away, so it fires at the end of the rebuild, before any reboot. The
# checklist would be premature then (the session predates the rebuild). So a start in the
# same boot as the first run only shows a "Reboot now" dialog. The boot id of that first
# run is kept in ~/.local/state/first-login-reminder/boot-id. Once a login happens in a
# different boot, the checklist below shows.
# The service is Type=simple, not oneshot. Home Manager starts new units in the middle
# of its activation and waits for each start to finish. With a oneshot, the rebuild
# waited for the dialog, and a reboot at that point killed the activation before the
# steps after it (splash, widgets, wallpaper and more). The reboot dialog also waits
# until the Home Manager service has finished, so a reboot never cuts it short.
# Test the checklist without rebooting: write any other text into the boot-id file, then
# start the service (command below).
#
# The dialog is a kdialog warning box (--warningyesno). Its text is Qt rich text (a small
# subset of HTML), so the spacing is set with margins in the markup below.
# Test it without logging out: systemctl --user start first-login-reminder.service
#
# The two GitHub clones are private, so the login comes first. gh stores the token in
# ~/.config/gh. git is pointed at "gh auth git-credential" by name (not by store path),
# so it keeps working after nixpkgs updates. gh and git come from
# modules/user-packages.nix.
#
# Import from home-manager.nix: ./home-manager/first-login-reminder.nix

let
    textLicense = "$HOME/.config/sublime-text/Local/License.sublime_license";
    mergeLicense = "$HOME/.config/sublime-merge/Local/License.sublime_license";

    # Runs in a terminal window (konsole) when "Log in and clone" is clicked
    setup = pkgs.writeShellApplication {
        name = "first-login-setup";
        # wl-clipboard lets gh copy the one-time login code to the clipboard (Wayland)
        runtimeInputs = [
            pkgs.git
            pkgs.gh
            pkgs.procps
            pkgs.coreutils
            pkgs.wl-clipboard
        ];
        text = ''
            # Clone a repo, or update it if it is already there (so a rerun is safe)
            clone_or_update() {
                repo="$1"
                dest="$2"
                if [ -d "$dest/.git" ]; then
                    git -C "$dest" pull --ff-only
                else
                    gh repo clone "$repo" "$dest"
                fi
            }

            # 1. GitHub login. Skipped when gh is already logged in.
            # The device login prints a one-time code. Enter it at github.com/login/device
            # in Chromium, where Bitwarden fills in the GitHub login.
            if ! gh auth status >/dev/null 2>&1; then
                gh auth login --hostname github.com --git-protocol https --web
            fi

            # Let git use gh for github.com and gist.github.com. gh itself adds a gist
            # helper with a fixed store path, so set both by name. The empty value
            # first clears any other helper.
            for host in github.com gist.github.com; do
                git config --global --replace-all "credential.https://$host.helper" ""
                git config --global --add "credential.https://$host.helper" \
                    "!gh auth git-credential"
            done

            # 2. Sublime Text settings. The installer replaces ~/.config/sublime-text,
            # so Sublime Text must be closed first.
            while pgrep -f -- '/sublime_text( |$)|\.sublime_text-wrapped' >/dev/null; do
                echo "Sublime Text is running. Quit it completely, then press Enter."
                read -r _
            done

            # The installer makes its own clone in ~/.config/sublime-text (and points
            # origin at GitHub), so this clone is only needed to run it. It is removed
            # afterward.
            tmp=$(mktemp -d)
            trap 'rm -rf "$tmp"' EXIT
            gh repo clone paulboco/nixos-sublime-text-config "$tmp/config"
            bash "$tmp/config/install-sublime-text-config.sh"

            # 3. The Chrome extension. It is only cloned here. Load it by hand in
            # Chromium: chrome://extensions, Developer mode, Load unpacked, this folder.
            clone_or_update paulboco/browser-mojo "$HOME/.extensions/browser-mojo"

            echo
            echo "Done. Press Enter to close this window."
            read -r _
        '';
    };

    remind = pkgs.writeShellApplication {
        name = "first-login-reminder";
        runtimeInputs = [
            pkgs.kdePackages.kdialog
            pkgs.kdePackages.konsole
            pkgs.coreutils
            pkgs.systemd
        ];
        text = ''
            # Both licenses exist: setup is done, stay quiet
            licenses_done() {
                [ -f "${textLicense}" ] && [ -f "${mergeLicense}" ]
            }
            if licenses_done; then
                exit 0
            fi

            # Let the desktop finish loading, so the dialog does not appear behind the
            # login screen
            sleep 7

            # Same boot as the first run (the rebuild started this service in the live
            # session): ask for a reboot instead of showing the checklist. Record the
            # boot id so the first login after the reboot shows the checklist.
            boot_id=$(cat /proc/sys/kernel/random/boot_id)
            state_dir="$HOME/.local/state/first-login-reminder"
            recorded=$(cat "$state_dir/boot-id" 2>/dev/null || true)
            if [ -z "$recorded" ] || [ "$recorded" = "$boot_id" ]; then
                mkdir -p "$state_dir"
                echo "$boot_id" > "$state_dir/boot-id"

                # Let the Home Manager activation finish first (up to 2 minutes). Its
                # last steps come after the start of this service.
                hm_unit="home-manager-$(id -un).service"
                for _ in $(seq 1 120); do
                    state=$(systemctl --system show -p ActiveState --value "$hm_unit" \
                        2>/dev/null || true)
                    [ "$state" = "activating" ] || break
                    sleep 1
                done

                if kdialog --title "First Login Setup" \
                    --yes-label "Reboot now" --no-label "Later" \
                    --warningyesno "<h3>Reboot to finish the setup</h3>\
            <p>The first rebuild is done. Reboot now, then log in.<br>\
            A checklist will open to finish setting up this computer.</p>"; then
                    systemctl reboot ||
                        kdialog --error "Reboot failed. Reboot from the menu."
                fi
                exit 0
            fi

            # The spacing comes from the margins.
            html=$(cat <<'HTML'
            <html>
            <head>
            <style>
            body {
                color: #ddd;
            }
            h2 {
                margin-top: 0;
                margin-bottom: 12px;
                color: #9fb;
            }
            strong {
                color: #9fb;
            }
            li {
                margin-bottom: 6px;
            }
            code {
                font-family: monospace;
                font-size: 9.25pt;
                color: #3f6;
                background-color: #181818;
            }
            </style>
            </head>
            <body>
            <h2>Finish setting up this computer</h2>
            <ol>
            <li>Log in to your accounts
            <ul>
            <li><strong>Firefox</strong>: Bitwarden, Gmail</li>
            <li><strong>Chromium</strong>: Bitwarden, GitHub, Claude</li>
            </ul>
            </li>
            <li>Quit <strong>Sublime Text</strong> if it is open</li>
            <li>Click <strong>Log in and clone</strong>. It will:
            <ul>
            <li>
                Log in to GitHub (a code appears: enter it at
                <code>github.com/login/device</code>)
            </li>
            <li>Restore the Sublime Text settings</li>
            <li>Clone browser-mojo</li>
            </ul>
            </li>
            <li>
                Enter your <strong>Sublime Text</strong> and
                <strong>Sublime Merge</strong> licenses
            </li>
            <li>In <strong>Chromium</strong>, load unpacked extension
            <code>~/.extensions/browser-mojo</code></li>
            </ol>
            <p><strong>Optional:</strong> For MarkdownPreview</p>
            <ol>
            <li>Quit <strong>Sublime Text</strong> if it is open</li>
            <li>Run <code>sublime-text-online</code></li>
            <li>Run <code>Package Control: Satisfy Libraries</code></li>
            <li>Quit Sublime Text, then start it normally</li>
            </ol>
            </body>
            </html>
            HTML
            )

            # Show the dialog until the person closes it, or both licenses exist.
            # "Log in and clone" (yes) runs the setup in a terminal, then shows the
            # dialog again.
            # "Close" (no) or closing the window ends it. It returns at the next login.
            # --warningyesno is the kdialog box with the warning icon.
            while ! licenses_done; do
                if kdialog --title "First Login Setup" \
                    --yes-label "Log in and clone" --no-label "Close" \
                    --warningyesno "$html"; then
                    # --nofork keeps konsole in the foreground until the setup ends
                    konsole --nofork -e ${lib.getExe setup} || true
                else
                    break
                fi
            done
        '';
    };
in
{
    # User service, run at each Plasma login
    systemd.user.services.first-login-reminder = {
        Unit = {
            Description = "Remind to finish the first-login setup (accounts, Sublime)";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            # simple, so the Home Manager activation does not wait for the dialog
            Type = "simple";
            ExecStart = lib.getExe remind;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
