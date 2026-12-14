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

                # Qt font description (QFont::toString(), Qt 6), comma-separated and positional:
                #  1 family            Noto Sans Mono
                #  2 pointSize         13
                #  3 pixelSize         -1 (unset, so pointSize is used)
                #  4 styleHint         5 (AnyStyle, the fallback if the family is missing)
                #  5 weight            400 (Normal; 1-1000 scale, 700 is Bold)
                #  6 style             0 (0 Normal, 1 Italic, 2 Oblique)
                #  7 underline         0 (off)
                #  8 strikeOut         0 (off)
                #  9 fixedPitch        0 (not forced)
                # 10 rawMode           0 (legacy, always 0)
                # 11 capitalization    0 (MixedCase)
                # 12 letterSpacingType 0 (PercentageSpacing)
                # 13 letterSpacing     0
                # 14 wordSpacing       0
                # 15 stretch           0 (default)
                # 16 styleStrategy     1 (PreferDefault)
                # An optional 17th field can hold a style name (e.g. Bold). It is omitted here.
                "Text Font" = "Noto Sans Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";

                # Appearance > Color Themes: ayu Dark, and stop Kate from switching theme
                # to follow the system light or dark mode.
                "Color Theme" = "ayu Dark";
                "Auto Color Theme Selection" = false;
            };

            "KTextEditor View" = {
                # Appearance > Statusbar: show line ending type
                "Show Line Ending Type in Statusbar" = true;

                # Some KTextEditor releases shipped this key with a typo ("Shoe"), so set that spelling too.
                "Shoe Line Ending Type in Statusbar" = true;
            };

            # Projects plugin > Session Behavior: reopen the projects that were open when Kate closed.
            "project" = {
                "restoreProjectsForSessions" = true;
            };
        }}
    '';
}
