{ lib, kde, ... }:

{
    # Writes only the keys below, other settings in katerc and Kate's Configure dialog keep working.
    # Kate's editor settings come from KTextEditor, which uses the [KTextEditor Renderer]
    # and [KTextEditor View] groups of ~/.config/katerc.
    home.activation.kateSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "katerc" {
            "KTextEditor Renderer" = {
                # Appearance > General: line height multiplier
                "Line Height Multiplier" = "1.7";
            };

            "KTextEditor View" = {
                # Appearance > Statusbar: show line ending type
                "Show Line Ending Type in Statusbar" = true;

                # Some KTextEditor releases shipped this key with a typo ("Shoe"), so set that spelling too.
                "Shoe Line Ending Type in Statusbar" = true;
            };
        }}

        ${kde.writeConfigAt "katerc" [ "MainWindow" ] {
            "Toolbar mainToolBar" = {
                # Main toolbar: icons only, no text labels
                ToolButtonStyle = "IconOnly";
            };

            "Toolbar hamburgerBar" = {
                # Hamburger menu toolbar: icons only
                ToolButtonStyle = "IconOnly";
            };
        }}
    '';
}
