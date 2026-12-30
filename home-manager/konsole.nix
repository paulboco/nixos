{ lib, kde, pkgs, ... }:

{
    # Binds Copy to Ctrl+C and Paste to Ctrl+V in Konsole.
    # Konsole stores shortcuts in a kxmlgui file, and a user file replaces Konsole's own definition.
    # So the file must be the complete one, menus and right-click popup included.
    # It is built from Konsole's own sessionui.rc (taken from its source tarball) with the two
    # shortcuts added, so the version number always matches the installed Konsole.
    # The version must match: a higher one is not merged, and a lower one is discarded.
    # The build fails if the file is not found, is not the "session" gui, or already has shortcuts.
    # Konsole enables Copy only while text is selected. With no selection, Ctrl+C still reaches the
    # running program and interrupts it.
    home.file.".local/share/kxmlgui5/konsole/sessionui.rc".source =
        pkgs.runCommand "konsole-sessionui.rc" { } ''
            tar -xOf ${pkgs.kdePackages.konsole.src} --wildcards '*/desktop/sessionui.rc' > shipped.rc
            grep -q '<gui name="session" version="[0-9]*">' shipped.rc
            ! grep -q 'ActionProperties' shipped.rc
            sed '/<\/gui>/i\
            <ActionProperties scheme="Default">\
                <Action name="edit_copy" shortcut="Ctrl+C"/>\
                <Action name="edit_paste" shortcut="Ctrl+V"/>\
            </ActionProperties>' shipped.rc > $out
            grep -q 'shortcut="Ctrl+V"' $out
        '';

    # Sets the font of Konsole's default profile to Monospace 11 pt.
    # Only the Font key is written, so other profile settings are kept.
    # It is reapplied on every activation, so a font picked in Konsole's Edit Profile dialog is reset at the
    # next reboot, or at the next rebuild that changes the Home Manager config.
    # On a fresh install with no default profile, it first creates a minimal one and makes it the default.
    home.activation.konsoleSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        profile_dir="$HOME/.local/share/konsole"
        profile="$(${kde.kreadconfig} --file konsolerc --group "Desktop Entry" --key DefaultProfile)"

        if [ -z "$profile" ]; then
            profile="Profile 1.profile"
            run mkdir -p "$profile_dir"
            run ${kde.kwriteconfig} --file "$profile_dir/$profile" --group General --key Name "Profile 1"
            run ${kde.kwriteconfig} --file "$profile_dir/$profile" --group General --key Parent "FALLBACK/"
            run ${kde.kwriteconfig} --file konsolerc --group "Desktop Entry" --key DefaultProfile "$profile"
        fi

        ${kde.writePathConfig "$HOME/.local/share/konsole/$profile" {
            "Appearance" = {
                # Qt font description (QFont::toString(), Qt 6); field list is in kate.nix.
                "Font" = "Monospace,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
            };
        }}
    '';
}
