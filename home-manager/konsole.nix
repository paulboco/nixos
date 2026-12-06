{ lib, kde, ... }:

{
    # Binds Copy to Ctrl+C and Paste to Ctrl+V in Konsole.
    # Konsole stores shortcuts in a kxmlgui file, so this writes an override for just these two actions.
    # The version is set high so Konsole does not discard the file as older than its shipped one.
    # Side effect: Ctrl+C no longer sends SIGINT. Bind the "sigint-signal" action here to get an interrupt key back.
    home.file.".local/share/kxmlgui5/konsole/sessionui.rc".text = ''
        <!DOCTYPE gui SYSTEM "kpartgui.dtd">
        <gui name="konsole" version="9999">
            <ActionProperties scheme="Default">
                <Action name="edit_copy" shortcut="Ctrl+C"/>
                <Action name="edit_paste" shortcut="Ctrl+V"/>
            </ActionProperties>
        </gui>
    '';

    # Sets the font of Konsole's default profile to Monospace 11 pt.
    # Only the Font key is written, so other profile settings are kept.
    # It is reapplied on every activation, so a font picked in Konsole's Edit Profile dialog is reset at the next switch.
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
