{ pkgs, lib, kde, ... }:

# Plasma splash screen: Kuro the cat, recolored green (#00ff00).
#
# Kuro's OLED variant has a pure black (#000000) background and a grayscale cat.
# ImageMagick maps black to black and white to #00ff00, so the cat becomes green.
# The color matches the accent in modules/sddm-theme/Main.qml.
# The recolored theme is built by Nix and linked into the look-and-feel folder.
let
    themeId = "a2n.kuro.green";

    kuroSrc = pkgs.fetchFromGitHub {
        owner = "bouteillerAlan";
        repo = "kuro";
        rev = "fdef6090b496017f9eb5ac7569937ccb4b60bda9";
        hash = "sha256-9XSAAi/o3xT1i2lEzL7lH3qk052eQvlPlpSfiYDSExA=";
    };

    kuroGreen = pkgs.runCommand "kuro-green-splash" {
        nativeBuildInputs = [ pkgs.imagemagick ];
    } ''
        mkdir -p $out
        cp -r ${kuroSrc}/a2n.kuro.oled $out/${themeId}
        chmod -R u+w $out

        # The theme folder name and the Id in metadata.json must match.
        sed -i 's/a2n\.kuro\.oled/${themeId}/; s/"Kuro Oled"/"Kuro Green"/' \
            $out/${themeId}/metadata.json

        # Recolor the animation: black stays black, white becomes #00ff00.
        convert $out/${themeId}/contents/splash/images/kuro_oled.gif \
            -coalesce +level-colors black,'#00ff00' -layers optimize \
            $out/${themeId}/contents/splash/images/kuro_oled.gif
    '';
in
{
    home.file.".local/share/plasma/look-and-feel/${themeId}".source =
        "${kuroGreen}/${themeId}";

    home.activation.splashSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "ksplashrc" {
            KSplash = {
                Engine = "KSplashQML";
                Theme = themeId;
            };
        }}
    '';
}
