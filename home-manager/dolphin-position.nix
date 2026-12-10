{ lib, pkgs, kde, ... }:

let
    # Scale, panel height and screen size live in screen.nix. Nothing to edit here.
    # KWin rules use logical pixels. Each quadrant is half the logical width and half the
    # height above the panel, see screen.nix.
    screen = import ./screen.nix;
    x = screen.quadrant.width;
    y = screen.quadrant.height;
    width = screen.quadrant.width;
    height = screen.quadrant.height;

    ruleId = "dolphin-lower-right";
in
{
    # Adds one KWin window rule: every new Dolphin window opens in the lower-right quadrant.
    # "Apply Initially" (3) sets position, size, and clears maximized and full screen when the window opens.
    # Without the last two, an app that saved a maximized or full screen state would reopen that way.
    # Rule keys are documented in kwin's rules.kcfg: wmclassmatch 2 = substring, windowtypes 1 = normal windows.
    home.activation.dolphinLowerRight = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kwinrulesrc" {
            ${ruleId} = {
                Description = "Dolphin lower-right quadrant";
                wmclass = "dolphin";
                wmclassmatch = 2;
                windowtypes = 1;
                position = "${toString x},${toString y}";
                positionrule = 3;
                size = "${toString width},${toString height}";
                sizerule = 3;
                maximizehoriz = false;
                maximizehorizrule = 3;
                maximizevert = false;
                maximizevertrule = 3;
                fullscreen = false;
                fullscreenrule = 3;
            };
        }}

        # Register the rule in [General] without touching rules you made in System Settings.
        rules="$(${kde.kreadconfig} --file kwinrulesrc --group General --key rules)"
        case ",$rules," in
            *",${ruleId},"*) ;;
            *)
                if [ -z "$rules" ]; then new="${ruleId}"; else new="$rules,${ruleId}"; fi
                count="$(echo "$new" | tr ',' '\n' | wc -l)"
                run "${kde.kwriteconfig}" --file kwinrulesrc --group General --key rules "$new"
                run "${kde.kwriteconfig}" --file kwinrulesrc --group General --key count "$count"
                ;;
        esac

        # Tell the running KWin to reload its rules.
        ${kde.dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin reconfigure || true
    '';
}
