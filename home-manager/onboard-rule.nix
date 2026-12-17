{ lib, pkgs, kde, ... }:

let
    ruleId = "onboard-no-focus";
in
{
    # Adds one KWin window rule for Onboard (see modules/onboard.nix).
    # Without it, clicking a key moves focus to Onboard and the key goes nowhere.
    # "Force" (2) makes the rule apply for the whole life of the window:
    #   - never accept focus, so the window you were typing in keeps it
    #   - keep above other windows
    #   - hide from the taskbar and pager
    # Rule keys are documented in kwin's rulesettings.kcfg: wmclassmatch 2 = substring.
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

        # Do not register the rule in [General]. KWin 6.8 lists rules in [General] Order and adds any
        # group it finds on its own. The old "rules" and "count" keys are deprecated: when "rules" is
        # not empty, KWin deletes every rule group missing from it, so each module here would delete
        # the rules written by the others, along with rules made in System Settings.

        # Tell the running KWin to reload its rules.
        ${kde.dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin reconfigure || true
    '';
}
