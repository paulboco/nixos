{ pkgs, lib, ... }:

# Shows a dialog window at every Plasma login until Sublime Text and Sublime Merge each have a
# license file. Once both exist, nothing is shown.
#
# The packages come from modules/sublime.nix. Sublime Text's settings are restored by running
# install-sublime-text-config.sh from its config repo, Sublime Merge's settings come from
# home-manager/sublime-merge.nix. The licenses are entered by hand.
# Sublime writes each license to <config folder>/Local/.
# Check the file names with: ls ~/.config/sublime-text/Local ~/.config/sublime-merge/Local
#
# The dialog is a kdialog warning box (--sorry). Its text is Qt rich text (a small subset of HTML), so the
# spacing is set with margins in the markup below. It stays open until it is closed, and it
# comes back at the next login while a license is missing.
# Test it without logging out: systemctl --user start sublime-reminder.service
#
# Import from home-manager.nix: ./home-manager/sublime-reminder.nix

let
    textLicense = "$HOME/.config/sublime-text/Local/License.sublime_license";
    mergeLicense = "$HOME/.config/sublime-merge/Local/License.sublime_license";

    remind = pkgs.writeShellApplication {
        name = "sublime-reminder";
        runtimeInputs = [ pkgs.kdePackages.kdialog pkgs.coreutils ];
        text = ''
            # Both licenses exist: setup is done, stay quiet
            if [ -f "${textLicense}" ] && [ -f "${mergeLicense}" ]; then
                exit 0
            fi

            # Let the desktop finish loading, so the dialog does not appear behind the login screen
            sleep 7

            # The width comes from the table. The spacing comes from the margins.
            html=$(cat <<'HTML'
            <html>
            <table width="520" cellpadding="14">
            <tr><td>
            <h3 style="margin-top:0; margin-bottom:18px;">Finish setting up Sublime Text and Sublime Merge</h3>
            <ol style="margin-top:0; margin-bottom:0;">
            <li style="margin-bottom:14px;">Sign in to GitHub</li>
            <li style="margin-bottom:14px;">Clone nixos-sublime-text-config</li>
            <li style="margin-bottom:14px;">Quit Sublime Text if it is open</li>
            <li style="margin-bottom:14px;">Run install-sublime-text-config.sh from the clone</li>
            <li style="margin-bottom:14px;">Enter your Sublime Text license</li>
            <li style="margin-bottom:0;">Enter your Sublime Merge license</li>
            </ol>
            <p style="margin-top:22px; margin-bottom:0;"><b>Optional:</b> For MarkdownPreview, quit Sublime, run sublime-text-online, then Package Control: Satisfy Libraries, then quit and start Sublime normally</p>
            </td></tr>
            </table>
            </html>
            HTML
            )

            # Closing the dialog any way counts as done, it returns at the next login
            # --sorry is the kdialog box with the warning icon (--msgbox has the information icon).
            # --icon is only for passive popups, and --qwindowicon is rejected as an unknown option.
            kdialog --title "Sublime Suite Setup" --sorry "$html" || true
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
