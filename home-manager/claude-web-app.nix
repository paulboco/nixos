{ config, pkgs, ... }:

let
    # The same Chromium as in modules/user-packages.nix (see modules/chromium-mojo.nix).
    # Both launchers share one profile, so the first Chromium window to open decides the
    # flags for every window after it. A launcher without the extension flag would stop
    # browser-mojo from loading. The same arguments give one package in the store.
    chromium = import ../modules/chromium-mojo.nix {
        inherit pkgs;
        home = config.home.homeDirectory;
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
