# Opens the Activities sidebar on the right, so it does not cover the desktop icons on the left.
# The Add Widgets sidebar is not changed.
#
# Plasma has no setting for this, so one line of the desktop shell's Desktop.qml is patched.
# The whole shell package is copied to ~/.local/share/plasma/shells/, where it takes the place
# of the system one. It is copied, not linked, like toolbox-widget.nix.
#
# The copy is made again from the installed Plasma when the package changes. If Plasma changes
# the patched line, the build stops (--replace-fail) instead of installing an unpatched copy.
#
# Takes effect when plasmashell restarts.
# To undo: remove the import, delete ~/.local/share/plasma/shells/org.kde.plasma.desktop
# and restart plasmashell.
# Import from home-manager.nix: ./home-manager/activity-sidebar-right.nix
{ pkgs, lib, ... }:

let
    shellId = "org.kde.plasma.desktop";

    shell = pkgs.runCommand "plasma-shell-activities-right" { } ''
        cp -rL --no-preserve=mode ${pkgs.kdePackages.plasma-desktop}/share/plasma/shells/${shellId} $out

        substituteInPlace $out/contents/views/Desktop.qml \
            --replace-fail \
                'return rightEdgeParent || Application.layoutDirection === Qt.RightToLeft;' \
                'return rightEdgeParent || sidePanelStack.state === "activityManager" || Application.layoutDirection === Qt.RightToLeft;'
    '';
in
{
    home.activation.activitySidebarRight = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dest="$HOME/.local/share/plasma/shells/${shellId}"
        run rm -rf "$dest"
        run mkdir -p "$HOME/.local/share/plasma/shells"
        run cp -rL --no-preserve=mode ${shell} "$dest"
    '';
}
