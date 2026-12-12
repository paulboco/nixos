{ lib, pkgs, kde, ... }:

let
    ruleId = "onboard-no-focus";
in
{
    # Adds one KWin window rule for Onboard (see modules/virtual-keyboard.nix).
    # Without it, clicking a key moves focus to Onboard and the key goes nowhere.
    # "Force" (2) makes the rule apply for the whole life of the window:
    #   - never accept focus, so the window you were typing in keeps it
    #   - keep above other windows
    #   - hide from the taskbar and pager
    # Rule keys are documented in kwin's rules.kcfg: wmclassmatch 2 = substring, windowtypes 1 = normal windows.
    home.activation.onboardNoFocus = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kwinrulesrc" {
            ${ruleId} = {
                Description = "Onboard keyboard never takes focus";
                wmclass = "onboard";
                wmclassmatch = 2;
                acceptfocus = false;
                acceptfocusrule = 2;
                above = true;
                aboverule = 2;
                skiptaskbar = true;
                skiptaskbarrule = 2;
                skippager = true;
                skippagerrule = 2;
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
