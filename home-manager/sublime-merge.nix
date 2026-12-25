{ lib, pkgs, ... }:

# Sublime Merge settings: the theme, the font size and one key binding.
# The package itself comes from modules/sublime.nix.
#
# Import from home-manager.nix: ./home-manager/sublime-merge.nix
#
# The files are copied at every activation, not linked. They stay normal, writable files, so
# Sublime Merge can still save to them. The next reboot, or the next rebuild that changes the
# Home Manager config, resets both files to what is written below, so a setting changed in the
# app is lost unless it is added here too.
#
# Sublime Merge reads its settings from ~/.config/sublime-merge/Packages/User/.
# License and window state live in ~/.config/sublime-merge/Local/ and are not touched.

let
    userDir = ".config/sublime-merge/Packages/User";

    # The names below are Nix store names, which cannot hold spaces or parentheses.
    # The files are installed under their real names in the activation script.
    preferences = pkgs.writeText "sublime-merge-preferences" ''
        {
            "theme": "Merge Dark.sublime-theme",
            "font_size": 10,
        }
    '';

    keymap = pkgs.writeText "sublime-merge-keymap" ''
        [
            // Alt+F: fetch
            { "keys": ["alt+f"], "command": "fetch" },
        ]
    '';
in
{
    home.activation.sublimeMergeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p "$HOME/${userDir}"
        run ${pkgs.coreutils}/bin/install -m 644 ${preferences} "$HOME/${userDir}/Preferences.sublime-settings"
        run ${pkgs.coreutils}/bin/install -m 644 ${keymap} "$HOME/${userDir}/Default (Linux).sublime-keymap"
    '';
}
