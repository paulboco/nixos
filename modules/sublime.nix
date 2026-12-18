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
# Sublime Text is unfree, nixpkgs.config.allowUnfree = true is set in configuration.nix.
# Sublime Text (sublime4) may depend on the end-of-life OpenSSL 1.1, which nixpkgs refuses to
# build unless allowed. Uncomment the block at the bottom only if sublime4 stops evaluating.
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

    # Not needed now: the build works without it. Uncomment only if a rebuild fails with an
    # insecure-package error for OpenSSL 1.1.
    /*
    nixpkgs.config.permittedInsecurePackages = [
        "openssl-1.1.1w"
    ];
    */
}
