# Chromium that loads the private browser-mojo extension, but only when its folder exists.
#
# This is a function that returns a package, not a NixOS module, so it is not listed in
# configuration.nix's imports. Both Chromium launchers call it with the same arguments,
# so they get the same package:
#   modules/user-packages.nix       the panel's Chromium
#   home-manager/claude-web-app.nix the Claude app window
#
# Why a wrapper and not a fixed flag: the extension folder is cloned by the first-login
# dialog, after the first login. A fixed --load-extension makes Chromium show "Failed to
# load extension" at every start until then. The wrapper adds the flag only when the
# folder has a manifest.json, so there is no error before the clone. The flag is read
# when the Chromium process starts, so restart every Chromium window after the clone.
#
# The flag works in Chromium but not in Google Chrome branded builds (removed in 137).
#
# Use: import ./chromium-mojo.nix { inherit pkgs; home = "/home/paulboco"; }
{ pkgs, home }:

let
    extension = "${home}/.extensions/browser-mojo";

    # Takes the place of bin/chromium in the package below
    start = pkgs.writeShellScript "chromium-with-browser-mojo" ''
        if [ -f "${extension}/manifest.json" ]; then
            exec ${pkgs.chromium}/bin/chromium --load-extension="${extension}" "$@"
        fi
        exec ${pkgs.chromium}/bin/chromium "$@"
    '';
in
# All of nixpkgs' Chromium (desktop file, icons, policy paths), with only bin/chromium
# swapped
pkgs.symlinkJoin {
    name = "chromium-with-browser-mojo";
    paths = [ pkgs.chromium ];
    postBuild = ''
        rm $out/bin/chromium
        ln -s ${start} $out/bin/chromium
    '';
}
