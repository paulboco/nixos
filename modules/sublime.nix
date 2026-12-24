{ pkgs, ... }:

# The Sublime suite:
#   - Sublime Text: no network at all. It runs in an empty network namespace (no internet, no LAN).
#   - Sublime Merge: unrestricted, the stock nixpkgs package.
#
# Import from configuration.nix: imports = [ ./modules/sublime.nix ];
#
# Check that Sublime Text is cut off (the two paths must differ):
#   readlink /proc/self/ns/net /proc/$(pgrep -nx sublime_text)/ns/net
# Needs unprivileged user namespaces, which NixOS allows by default.
#
# To let Package Control install libraries or packages, quit Sublime Text completely and run
# sublime-text-online (or "Sublime Text (Online)" in the app launcher), which starts the same
# build with the network. Quit it afterwards and start
# Sublime Text the normal way. See PYTHON-CAVEAT.md in ~/.config/sublime-text.
#
# Sublime Text is unfree, nixpkgs.config.allowUnfree = true is set in configuration.nix.
#
# Optional: set "update_check": false in Sublime Text's Preferences, so it does not try to reach
# the network at startup. It fails quietly either way.

let
    sublime4 = pkgs.sublime4;

    sublime-text-offline = pkgs.symlinkJoin {
        name = "sublime-text-offline-${sublime4.version}";
        paths = [ sublime4 ];
        postBuild = ''
            # Replace the stock launchers with one wrapper
            rm $out/bin/*
            cat > $out/bin/sublime_text <<'EOF'
            #!${pkgs.runtimeShell}
            exec ${pkgs.bubblewrap}/bin/bwrap \
                --dev-bind / / \
                --unshare-net \
                --die-with-parent \
                ${sublime4}/bin/sublime_text "$@"
            EOF
            chmod +x $out/bin/sublime_text
            for alias in subl sublime sublime4; do
                ln -s sublime_text $out/bin/$alias
            done

            # Maintenance launcher without the network block, for letting Package Control install
            # libraries or packages. It refuses to start while Sublime Text is open, because a new
            # launch would otherwise just open a window in the running, offline copy.
            cat > $out/bin/sublime-text-online <<'EOF'
            #!${pkgs.runtimeShell}
            if ${pkgs.procps}/bin/pgrep -f -- '/sublime_text( |$)|\.sublime_text-wrapped' >/dev/null; then
                echo "Sublime Text is running. Quit it completely, then run this again." >&2
                ${pkgs.libnotify}/bin/notify-send "Sublime Text is running" \
                    "Quit it completely, then start Sublime Text (Online) again." || true
                exit 1
            fi
            exec ${sublime4}/bin/sublime_text "$@"
            EOF
            chmod +x $out/bin/sublime-text-online

            # The stock sublime_text.desktop points at the unwrapped binary in the store, so a launch
            # from the menu, the panel or Dolphin would skip the wrapper. Point it at the wrapper.
            # StartupWMClass ties the running window to this entry, so it groups with the pinned
            # icon in the panel. Only this entry may claim it.
            rm $out/share/applications/sublime_text.desktop
            sed -e "s|${sublime4}/bin/sublime_text|$out/bin/sublime_text|g" \
                -e '/^\[Desktop Entry\]/a StartupWMClass=sublime_text' \
                ${sublime4}/share/applications/sublime_text.desktop \
                > $out/share/applications/sublime_text.desktop

            # Menu entry for the maintenance launcher, so typing "sublime" in the app launcher finds
            # it next to the offline one. It has no MimeType, so it never becomes the default editor.
            # The notify-send call above tells the user when it refuses to start, since a launch
            # from the menu has no terminal to show the message in.
            cat > $out/share/applications/sublime-text-online.desktop <<EOF
            [Desktop Entry]
            Type=Application
            Name=Sublime Text (Online)
            GenericName=Text Editor
            Comment=Sublime Text with network access, for Package Control. Quit Sublime Text first.
            Keywords=sublime;text;editor;online;network;package control;
            Exec=$out/bin/sublime-text-online %F
            Icon=sublime-text
            Terminal=false
            StartupNotify=true
            Categories=Utility;TextEditor;Development;
            EOF

            # Fail the build, rather than ship an unrestricted launcher, if the sed matched nothing
            if grep -q '${sublime4}/bin' $out/share/applications/sublime_text.desktop; then
                echo "sublime_text.desktop still points at the unwrapped binary" >&2
                exit 1
            fi
        '';
    };
in

{
    users.users."paulboco".packages = [
        sublime-text-offline
        pkgs.sublime-merge
    ];

}
