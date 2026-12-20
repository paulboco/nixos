{ config, pkgs, ... }:

let
    # The same Chromium as in modules/user-packages.nix, with the same flag. Both
    # launchers share one profile, so the first Chromium window to open decides the
    # flags for every window after it. A launcher without the flag would stop
    # browser-mojo from loading. An identical override is one derivation in the store.
    chromium = pkgs.chromium.override {
        commandLineArgs =
            "--load-extension=${config.home.homeDirectory}/.extensions/browser-mojo";
    };
in
{
    # Claude in its own Chromium window. This is an app-mode window, not an installed web app.
    # ${chromium}/bin/chromium is the nixpkgs wrapper, not the unwrapped binary.
    xdg.desktopEntries.claude-web = {
        name = "Claude";
        genericName = "AI Assistant";
        exec = "${chromium}/bin/chromium --app=https://claude.ai";
        icon = ./icons/claude.png;
        terminal = false;
        categories = [ "Network" ];
        # Groups the window with its panel launcher. Check the real class if the panel shows two icons.
        settings.StartupWMClass = "chrome-claude.ai__-Default";
    };
}
