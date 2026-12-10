{ lib, pkgs, kde, ... }:

let
    # Screen: 3840x2160 at 260% -> 1477x831 logical pixels (KWin rules use logical pixels; 1476.9x830.8 rounded).
    # Panel: bottom, 42 px (plasma-panel.nix), so usable height is 831 - 42 = 789 and half of it is 394.
    # If the scale or panel height changes, update these four values.
    x = 0;
    y = 394;
    width = 738;
    height = 394;

    ruleId = "kate-lower-left";
in
{
    # Adds one KWin window rule: every new Kate window opens in the lower-left quadrant.
    # "Apply Initially" (3) sets position, size, and clears maximized and full screen when the window opens.
    # Without the last two, an app that saved a maximized or full screen state would reopen that way.
    # Rule keys are documented in kwin's rules.kcfg: wmclassmatch 2 = substring, windowtypes 1 = normal windows.
    home.activation.kateLowerLeft = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kwinrulesrc" {
            ${ruleId} = {
                Description = "Kate lower-left quadrant";
                wmclass = "kate";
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
