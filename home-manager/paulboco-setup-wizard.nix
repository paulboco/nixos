{ pkgs, lib, activities, ... }:

# Shows a setup wizard at every Plasma login until all nine of its steps are done.
#
# The text of each page is in paulboco-setup-wizard/*.html, styled by style.css there.
# The wizard (paulboco-setup-wizard.py, PySide6 QWizard) covers the manual steps after the
# first rebuild and reboot:
#   1. Set up Firefox: customize the toolbar, log in to its accounts and tick each box
#      (not checked).
#   2. Set up Chromium: the same, for Chromium (not checked).
#   3. "Log in to GitHub": opens a terminal and runs the setup script below, which logs
#      in to GitHub (gh device login: a one-time code, entered in a browser).
#   4. "Clone repos": runs the setup script again, which
#       a. restores the Sublime Text settings with install-sublime-text-config.sh
#          (from a temporary clone of nixos-sublime-text-config, deleted afterward)
#       b. clones browser-mojo (the Chrome extension) to ~/.extensions/browser-mojo
#       c. clones nixos-settings (private) to ~/nixos-settings
#   5. In each browser, import the Dark Reader settings from nixos-settings, activate
#      the license and tick both (not checked). The license code is in no repo.
#   6. "Install licenses": runs the setup script again, which decrypts the two Sublime
#      licenses in ../secrets with sops. It asks for the age key, which is not saved.
#   7. Load browser-mojo in Chromium, then pin the extensions by hand (not checked).
#   8. "Install wallpapers": runs the setup script again, which sets the desktop picture
#      of each activity (copied there by home-manager/wallpaper.nix).
#   9. "Install printer and scanner": rebuilds, so that modules/printer.nix and
#      modules/scanner.nix pick up the drivers cloned in step 4. Can be skipped.
# Each step is checked on the machine every time, except pages 1, 2 and 5: a click on
# their Next is saved (firefox-done, chromium-done and dark-reader-done in
# ~/.local/state/paulboco-setup-wizard). Skip on page 9 is saved there too
# (printer-skipped). Next stays disabled until the step is done: pages 1 and 2 every box
# ticked (or gh logged in), page 3 gh logged in, page 4 all three clones, page 5 every box
# ticked, page 6 both licenses, page 7 the extension loaded, page 8 both wallpapers set,
# page 9 both drivers installed or the step skipped. The wizard opens on the first step
# not done. After all nine comes a Finished page, whose button "Reboot to finish" restarts
# the computer. "Close" dismisses the wizard. It returns at the next login while a step
# is not done.
#
# The packages come from modules/sublime.nix. Sublime Merge's settings come from
# home-manager/sublime-merge.nix.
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
# The GitHub clones are private, so the login comes first. gh stores the token in
# ~/.config/gh. git is pointed at "gh auth git-credential" by name (not by store path),
# so it keeps working after nixpkgs updates. gh and git come from
# modules/user-packages.nix.
#
# Import from home-manager.nix: ./home-manager/paulboco-setup-wizard.nix

let
    # Runs inside plasmashell, after the setup script has put `dailyId`, `codeId` and
    # `folder` in front of it. It sets the picture on each activity's desktops.
    wallpaperScript = pkgs.writeText "install-wallpapers.js" ''
        function show(activityId, file) {
            var list = desktopsForActivity(activityId);
            for (var i = 0; i < list.length; i++) {
                var d = list[i];
                d.wallpaperPlugin = "org.kde.image";
                d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
                d.writeConfig("Image", folder + file);
            }
            return list.length;
        }

        var daily = show(dailyId, "daily-wallpaper.png");
        var code = show(codeId, "coding-wallpaper.png");
        if (daily > 0 && code > 0) {
            print("WALLPAPERS_DONE");
        }
    '';

    # Runs in a terminal window (konsole) when a setup button is clicked
    setup = pkgs.writeShellApplication {
        name = "paulboco-setup";
        # wl-clipboard lets gh copy the one-time login code to the clipboard (Wayland)
        runtimeInputs = [
            pkgs.git
            pkgs.gh
            pkgs.sops
            pkgs.procps
            pkgs.coreutils
            pkgs.wl-clipboard
            pkgs.kdePackages.qttools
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

            # The wizard passes "login", "clone", "licenses", "wallpapers" or "printer"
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

                # Settings that are imported by hand, such as Dark Reader's (wizard step 5)
                clone_or_update paulboco/nixos-settings "$HOME/nixos-settings"
                ;;
            licenses)
                # The key is held in memory only and never written to disk. Copying it may
                # put it in the clipboard history, so that is cleared on the way out.
                trap 'qdbus org.kde.klipper /klipper org.kde.klipper.klipper.clearClipboardHistory || true' EXIT
                read -r -s -p "Paste the AGE-SECRET-KEY line, then press Enter: " SOPS_AGE_KEY
                echo
                export SOPS_AGE_KEY

                for app in text merge; do
                    if [ "$app" = text ]; then
                        encrypted=${../secrets/sublime-text-license}
                    else
                        encrypted=${../secrets/sublime-merge-license}
                    fi
                    dest="$HOME/.config/sublime-$app/Local/License.sublime_license"
                    mkdir -p "$(dirname "$dest")"
                    if ! sops decrypt --input-type binary --output-type binary \
                        --output "$dest" "$encrypted"; then
                        echo "Decrypting failed. Press Enter to close this window."
                        read -r _
                        exit 1
                    fi
                done
                unset SOPS_AGE_KEY
                ;;
            wallpapers)
                # wallpaper.nix copies the pictures here
                folder="$HOME/.local/share/wallpapers/paulboco"
                for file in daily-wallpaper.png coding-wallpaper.png; do
                    if [ ! -f "$folder/$file" ]; then
                        echo "Missing: $folder/$file. Press Enter to close this window."
                        read -r _
                        exit 1
                    fi
                done

                if daily=$(${activities.id} Daily) \
                    && code=$(${activities.id} --create Code) \
                    && out=$(qdbus org.kde.plasmashell /PlasmaShell \
                        org.kde.PlasmaShell.evaluateScript \
                        "var dailyId = \"$daily\", codeId = \"$code\", folder = \"file://$folder/\"; $(cat ${wallpaperScript})") \
                    && [[ "$out" == *WALLPAPERS_DONE* ]]; then
                    echo "Both wallpapers are set."
                else
                    echo "Could not set the wallpapers. Press Enter to close this window."
                    read -r _
                    exit 1
                fi
                ;;
            printer)
                # A second rebuild, now that nixos-settings holds the driver files.
                # sudo asks for the login password.
                if ! /run/wrappers/bin/sudo /run/current-system/sw/bin/nixos-rebuild switch; then
                    echo "The rebuild failed. Press Enter to close this window."
                    read -r _
                    exit 1
                fi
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

            # The wizard exits at once when every step is done. It starts the setup script in Konsole.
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
            # Step 9 rebuilds from inside the wizard. Restarting it then would end the rebuild.
            X-SwitchMethod = "keep-old";
        };
        Service = {
            # simple, so the Home Manager activation does not wait for the dialog
            Type = "simple";
            ExecStart = lib.getExe remind;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
