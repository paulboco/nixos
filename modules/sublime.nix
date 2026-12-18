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
# sublime-text-online, which starts the same build with the network. Quit it afterwards and start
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
                exit 1
            fi
            exec ${sublime4}/bin/sublime_text "$@"
            EOF
            chmod +x $out/bin/sublime-text-online

            # The stock sublime_text.desktop points at the unwrapped binary in the store, so a launch
            # from the menu, the panel or Dolphin would skip the wrapper. Point it at the wrapper.
            rm $out/share/applications/sublime_text.desktop
            sed "s|${sublime4}/bin/sublime_text|$out/bin/sublime_text|g" \
                ${sublime4}/share/applications/sublime_text.desktop \
                > $out/share/applications/sublime_text.desktop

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
