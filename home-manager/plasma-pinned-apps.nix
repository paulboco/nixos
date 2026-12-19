{ pkgs, lib, ... }:

let
    # Core apps, in order. These always sit left-most.
    # Anything pinned manually is kept and appended to the right of these.
    pinnedApps = [
        "applications:systemsettings.desktop"
        "applications:org.kde.dolphin.desktop"
        "applications:sublime_text.desktop"
        "applications:chromium-browser.desktop"
        "applications:firefox.desktop"
        "applications:claude-web.desktop"
        "applications:org.kde.konsole.desktop"
        "applications:org.gnome.Meld.desktop"
        # "applications:sublime_merge.desktop"
    ];

    # Apps that must not stay pinned. Without this list, an app taken out of pinnedApps above
    # would be kept as a manual pin and moved to the right end instead of disappearing.
    removedApps = [
        "applications:org.kde.kate.desktop"
        "applications:onboard.desktop"
    ];

    # Plasma script: declared apps first, then any manual pins after them
    pinScript = pkgs.writeText "pin-launchers.js" ''
        const declared = ${builtins.toJSON pinnedApps};
        const removed = ${builtins.toJSON removedApps};
        for (const panel of panels()) {
            for (const widget of panel.widgets()) {
                if (widget.type === "org.kde.plasma.icontasks"
                    || widget.type === "org.kde.plasma.taskmanager") {
                    widget.currentConfigGroup = ["General"];

                    // readConfig may return an array or a comma-separated string
                    let current = widget.readConfig("launchers", []);
                    if (typeof current === "string") {
                        current = current === "" ? [] : current.split(",");
                    }

                    // Collect manual pins: current launchers that aren't core apps or removed apps.
                    // The last check drops duplicates within the current list.
                    const manual = [];
                    for (let i = 0; i < current.length; i++) {
                        const entry = String(current[i]);
                        if (declared.indexOf(entry) === -1
                            && removed.indexOf(entry) === -1
                            && manual.indexOf(entry) === -1) {
                            manual.push(entry);
                        }
                    }

                    // Core apps first, in declared order, then manual pins in their existing order
                    widget.writeConfig("launchers", declared.concat(manual));
                }
            }
        }
    '';

    # Send script to plasmashell over D-Bus; retry until it's up
    pinApps = pkgs.writeShellApplication {
        name = "plasma-pin-apps";
        runtimeInputs = [ pkgs.kdePackages.qttools pkgs.coreutils ];
        text = ''
            for _ in $(seq 1 30); do
                if qdbus org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell.evaluateScript "$(cat ${pinScript})"; then
                    exit 0
                fi
                sleep 2
            done
            exit 1
        '';
    };
in
{
    # One-shot user service, run at each Plasma login
    systemd.user.services.plasma-pin-apps = {
        Unit = {
            Description = "Pin apps in the Plasma task manager";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe pinApps;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
