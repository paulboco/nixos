{ pkgs, lib, ... }:

# Shows a desktop notification at every Plasma login until Sublime Text and Sublime Merge each
# have a license file. Once both exist, nothing is shown.
#
# The packages come from modules/sublime.nix. The settings are restored by hand, then the
# licenses are entered by hand. Sublime writes each license to <config folder>/Local/.
# Check the file names with: ls ~/.config/sublime-text/Local ~/.config/sublime-merge/Local
#
# Import from home-manager.nix: ./home-manager/sublime-reminder.nix

let
    textLicense = "$HOME/.config/sublime-text/Local/License.sublime_license";
    mergeLicense = "$HOME/.config/sublime-merge/Local/License.sublime_license";

    remind = pkgs.writeShellApplication {
        name = "sublime-reminder";
        runtimeInputs = [ pkgs.libnotify pkgs.coreutils ];
        text = ''
            # Both licenses exist: setup is done, stay quiet
            if [ -f "${textLicense}" ] && [ -f "${mergeLicense}" ]; then
                exit 0
            fi

            # One short line per step. Plasma shows \n as a line break and accepts <b> in the body.
            body=$'<b>1.</b> Copy the dotfiles\n<b>2.</b> Sublime Text license\n<b>3.</b> Sublime Merge license'

            # The notification service starts with plasmashell, so retry until it answers
            for _ in $(seq 1 30); do
                if notify-send \
                    --app-name="Sublime" \
                    --urgency=normal \
                    --expire-time=0 \
                    "Sublime setup" \
                    "$body"; then
                    exit 0
                fi
                sleep 2
            done
            exit 1
        '';
    };
in
{
    # One-shot user service, run at each Plasma login
    systemd.user.services.sublime-reminder = {
        Unit = {
            Description = "Remind to set up Sublime Text and Sublime Merge";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe remind;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
