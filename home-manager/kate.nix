{ lib, kde, ... }:

{
    # Writes only the keys below, other settings in katerc and Kate's Configure dialog keep working.
    # Kate's editor settings come from KTextEditor, which uses the [KTextEditor Renderer]
    # and [KTextEditor View] groups of ~/.config/katerc. Kate's own window settings
    # live in the [General] group.
    home.activation.kateSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "katerc" {
            "General" = {
                # Behavior > General: show the full path of the file in the title bar
                "Show Full Path in Title" = true;
            };

            "KTextEditor Renderer" = {
                # Appearance > General: line height multiplier
                "Line Height Multiplier" = "1.7";

                # Appearance > Fonts: editor font, as a Qt font string (family,size,...).
                # Change the family here if Kate was not using Noto Sans Mono before.
                "Text Font" = "Noto Sans Mono,13,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";

                # Appearance > Color Themes: Molokai, and stop Kate from switching theme
                # to follow the system light or dark mode.
                "Color Theme" = "Molokai";
                "Auto Color Theme Selection" = false;
            };

            "KTextEditor View" = {
                # Appearance > Statusbar: show line ending type
                "Show Line Ending Type in Statusbar" = true;

                # Some KTextEditor releases shipped this key with a typo ("Shoe"), so set that spelling too.
                "Shoe Line Ending Type in Statusbar" = true;
            };
        }}
    '';
}
