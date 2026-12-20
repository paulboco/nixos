{ pkgs, ... }:

{
    # Claude in its own Chromium window. This is an app-mode window, not an installed web app.
    # ${pkgs.chromium}/bin/chromium is the nixpkgs wrapper, not the unwrapped binary.
    xdg.desktopEntries.claude-web = {
        name = "Claude";
        genericName = "AI Assistant";
        exec = "${pkgs.chromium}/bin/chromium --app=https://claude.ai";
        icon = ./icons/claude.png;
        terminal = false;
        categories = [ "Network" ];
        # Groups the window with its panel launcher. Check the real class if the panel shows two icons.
        settings.StartupWMClass = "chrome-claude.ai__-Default";
    };
}
