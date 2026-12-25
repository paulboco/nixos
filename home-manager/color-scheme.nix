{ config, lib, kde, pkgs, ... }:

let
    schemeFile = ".local/share/color-schemes/PBCDark.colors";
in
{
    # Custom color scheme "PBC Dark": Breeze Dark with a green Header background, which the
    # Breeze window decoration uses for the ACTIVE titlebar. Inactive windows keep the plain
    # dark Header, so the focused window stands out.
    #
    # The scheme file is installed read-only from the Nix store. To change a color, edit it
    # here and rebuild, since the System Settings editor cannot save over it.
    # The active titlebar color is [Colors:Header] BackgroundNormal.
    home.file.${schemeFile}.text = ''
        [ColorEffects:Disabled]
        Color=56,56,56
        ColorAmount=0
        ColorEffect=0
        ContrastAmount=0.65
        ContrastEffect=1
        IntensityAmount=0.1
        IntensityEffect=2

        [ColorEffects:Inactive]
        ChangeSelectionColor=true
        Color=112,111,110
        ColorAmount=0.025
        ColorEffect=2
        ContrastAmount=0.1
        ContrastEffect=2
        Enable=false
        IntensityAmount=0
        IntensityEffect=0

        [Colors:Button]
        BackgroundAlternate=30,87,116
        BackgroundNormal=41,44,48
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:Complementary]
        BackgroundAlternate=30,87,116
        BackgroundNormal=32,35,38
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:Header]
        BackgroundAlternate=32,35,38
        BackgroundNormal=45,65,0
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:Header][Inactive]
        BackgroundAlternate=41,44,48
        BackgroundNormal=32,35,38
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:Selection]
        BackgroundAlternate=30,87,116
        BackgroundNormal=61,174,233
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=252,252,252
        ForegroundInactive=161,169,177
        ForegroundLink=253,188,75
        ForegroundNegative=176,55,69
        ForegroundNeutral=198,92,0
        ForegroundNormal=252,252,252
        ForegroundPositive=23,104,57
        ForegroundVisited=155,89,182

        [Colors:Tooltip]
        BackgroundAlternate=32,35,38
        BackgroundNormal=41,44,48
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:View]
        BackgroundAlternate=29,31,34
        BackgroundNormal=20,22,24
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [Colors:Window]
        BackgroundAlternate=41,44,48
        BackgroundNormal=32,35,38
        DecorationFocus=61,174,233
        DecorationHover=61,174,233
        ForegroundActive=61,174,233
        ForegroundInactive=161,169,177
        ForegroundLink=29,153,243
        ForegroundNegative=218,68,83
        ForegroundNeutral=246,116,0
        ForegroundNormal=252,252,252
        ForegroundPositive=39,174,96
        ForegroundVisited=155,89,182

        [General]
        ColorScheme=BreezeDark
        Name=PBC Dark
        shadeSortColumn=true

        [KDE]
        contrast=4

        [WM]
        activeBackground=39,44,49
        activeBlend=252,252,252
        activeForeground=252,252,252
        inactiveBackground=32,36,40
        inactiveBlend=161,169,177
        inactiveForeground=161,169,177
    '';

    # Runs after the file is linked (linkGeneration) and after the global theme step in
    # theme.nix, so Breeze Dark cannot override this scheme on the same rebuild.
    # Applies when another scheme is selected, or when the colors above have changed since
    # they were last applied. Otherwise later color changes in System Settings stick.
    home.activation.colorScheme =
        let
            apply = "${pkgs.kdePackages.plasma-workspace}/bin/plasma-apply-colorscheme";

            # A hash of the colors, saved after applying them, to notice edits
            stamp = pkgs.writeText "pbcdark-stamp"
                (builtins.hashString "sha256" config.home.file.${schemeFile}.text);
        in
        lib.hm.dag.entryAfter [ "linkGeneration" "themeSettings" ] ''
            ${kde.dbusEnv}

            # Colors & Themes > Colors: PBC Dark
            current="$(${kde.kreadconfig} --file kdeglobals --group General --key ColorScheme)"
            applied="$HOME/.local/state/pbc-color-scheme"
            if [ "$current" != "PBCDark" ] || ! ${pkgs.diffutils}/bin/cmp -s ${stamp} "$applied"; then
                # plasma-apply-colorscheme skips the scheme that is already selected,
                # so switch away first
                if [ "$current" = "PBCDark" ]; then
                    run ${apply} BreezeDark || true
                fi
                if run ${apply} PBCDark; then
                    run mkdir -p "$HOME/.local/state"
                    run install -m 644 ${stamp} "$applied"
                fi
            fi
        '';
}
