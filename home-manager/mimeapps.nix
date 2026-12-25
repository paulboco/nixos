{ lib, kde, ... }:

{
    # Default Applications is stored in ~/.config/mimeapps.list. xdg.mimeApps is not used
    # because it would replace the whole file with a read-only symlink, and System Settings
    # could no longer change any other default. This writes only the key below.
    # sublime_text.desktop is the offline entry from modules/sublime.nix, which installs it.
    home.activation.mimeappsSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "mimeapps.list" {
            "Default Applications" = {
                # Default Applications > Documents > Text editor: Sublime Text
                "text/plain" = "sublime_text.desktop";
            };
        }}
    '';
}
