{ pkgs, lib, ... }:

# Shows a setup wizard at every Plasma login until Sublime Text and Sublime Merge each
# have a license file. Once both exist, nothing is shown.
#
# The text of each page is in paulboco-setup-wizard/*.html, styled by style.css there.
# The wizard (paulboco-setup-wizard.py, PySide6 QWizard) covers the manual steps after the
# first rebuild and reboot:
#   1. Log in to the browsers' accounts and tick each one (not checked).
#   2. "Log in to GitHub": opens a terminal and runs the setup script below, which logs
#      in to GitHub (gh device login: a one-time code, entered in a browser).
#   3. "Clone repos": runs the setup script again, which
#       a. restores the Sublime Text settings with install-sublime-text-config.sh
#          (from a temporary clone of nixos-sublime-text-config, deleted afterward)
#       b. clones browser-mojo (the Chrome extension) to ~/.extensions/browser-mojo
#   4. Enter the two licenses (with the MarkdownPreview steps).
#   5. Load browser-mojo in Chromium. The page shows whether it is installed.
#   6. Set the desktop wallpaper of each activity by hand (home-manager/wallpaper.nix).
# Next stays disabled on page 1 until every box is ticked, on page 2 until gh is logged
# in, on page 3 until both clones exist, and on page 4 until both licenses exist. The
# wizard opens on page 1 until gh is logged in, then on page 3 until both clones exist,
# then on page 4. "Close" dismisses it. It returns at the next login while a license is
# missing. The last page's button, "Reboot to finish", restarts the computer.
#
# The packages come from modules/sublime.nix. Sublime Merge's settings come from
# home-manager/sublime-merge.nix. The licenses are entered by hand.
# Sublime writes each license to <config folder>/Local/.
# Check the file names with: ls ~/.config/sublime-text/Local ~/.config/sublime-merge/Local
#
# The first rebuild runs inside a live Plasma session, and Home Manager starts the new
# service right away, so it fires at the end of the rebuild, before any reboot. The
# wizard would be premature then (the session predates the rebuild). So a start in the
# same boot as the first run only shows a "Reboot now" dialog. The boot id of that first
# run is kept in ~/.local/state/paulboco-setup-wizard/boot-id. Once a login happens in a
# different boot, the wizard below shows.
# The service is Type=simple, not oneshot. Home Manager starts new units in the middle
# of its activation and waits for each start to finish. With a oneshot, the rebuild
# waited for the dialog, and a reboot at that point killed the activation before the
# steps after it (splash, widgets, wallpaper and more). The reboot dialog also waits
# until the Home Manager service has finished, so a reboot never cuts it short.
# Test the wizard without rebooting: write any other text into the boot-id file, then
# start the service (command below).
#
# The reboot dialog is a kdialog warning box. Its text is Qt rich text.
# Show it again without logging out: systemctl --user restart paulboco-setup-wizard.service
# ("start" does nothing while the dialog or wizard is open)
#
# The two GitHub clones are private, so the login comes first. gh stores the token in
# ~/.config/gh. git is pointed at "gh auth git-credential" by name (not by store path),
# so it keeps working after nixpkgs updates. gh and git come from
# modules/user-packages.nix.
#
# Import from home-manager.nix: ./home-manager/paulboco-setup-wizard.nix

let
    textLicense = "$HOME/.config/sublime-text/Local/License.sublime_license";
    mergeLicense = "$HOME/.config/sublime-merge/Local/License.sublime_license";

    # Runs in a terminal window (konsole) when a setup button is clicked
    setup = pkgs.writeShellApplication {
        name = "paulboco-setup";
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

            # The wizard passes "login" or "clone"
            case "$1" in
            login)
                # GitHub login. Skipped when gh is already logged in.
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
                ;;
            clone)
                # Sublime Text settings. The installer replaces ~/.config/sublime-text,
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

                # The Chrome extension. It is only cloned here. Load it by hand in
                # Chromium: chrome://extensions, Developer mode, Load unpacked, this folder.
                clone_or_update paulboco/browser-mojo "$HOME/.extensions/browser-mojo"
                ;;
            *)
                echo "Unknown step: $1" >&2
                exit 1
                ;;
            esac

            echo
            echo "Done. Press Enter to close this window."
            read -r _
        '';
    };

    python = pkgs.python3.withPackages (ps: [ ps.pyside6 ]);

    remind = pkgs.writeShellApplication {
        name = "paulboco-setup-wizard";
        runtimeInputs = [
            pkgs.kdePackages.kdialog
            pkgs.kdePackages.konsole
            pkgs.coreutils
            pkgs.systemd
            python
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
            # session): ask for a reboot instead of showing the wizard. Record the
            # boot id so the first login after the reboot shows the wizard.
            boot_id=$(cat /proc/sys/kernel/random/boot_id)
            state_dir="$HOME/.local/state/paulboco-setup-wizard"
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

                if kdialog --title "PaulboCo Setup" \
                    --yes-label "Reboot now" --no-label "Later" \
                    --warningyesno "<h3>Reboot to finish the setup</h3>\
            <p>The first rebuild is done. Reboot now, then log in.<br>\
            A wizard will open to finish setting up this computer.</p>"; then
                    systemctl reboot ||
                        kdialog --error "Reboot failed. Reboot from the menu."
                fi
                exit 0
            fi

            # The wizard runs until it is closed. It starts the setup script in Konsole.
            exec python3 ${./paulboco-setup-wizard}/paulboco-setup-wizard.py ${lib.getExe setup} ${./paulboco-setup-wizard}
        '';
    };
in
{
    # User service, run at each Plasma login
    systemd.user.services.paulboco-setup-wizard = {
        Unit = {
            Description = "Remind to finish the PaulboCo setup (accounts, Sublime)";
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
