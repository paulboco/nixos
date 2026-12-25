{ pkgs, lib, activities, ... }:

let
    # Core apps, in order. These always sit left-most.
    # "on" is "all", "default" or "code": the activity whose task manager shows the pin.
    # Anything pinned manually is kept and appended to the right of these.
    pinnedApps = [
        { app = "systemsettings";      on = "all"; }
        { app = "org.kde.dolphin";     on = "all"; }
        { app = "sublime_text";        on = "code"; }
        { app = "sublime_merge";       on = "code"; }
        { app = "chromium-browser";    on = "all"; }
        { app = "firefox";             on = "all"; }
        { app = "org.kde.konsole";     on = "code"; }
        { app = "claude-web";          on = "all"; }
        { app = "calc";                on = "default"; }
        { app = "writer";              on = "default"; }
        { app = "org.gnome.Meld";      on = "code"; }
    ];

    # Apps that must not stay pinned. Without this list, an app taken out of pinnedApps above
    # would be kept as a manual pin and moved to the right end instead of disappearing.
    removedApps = [
        "applications:org.kde.kate.desktop"
        "applications:onboard.desktop"
    ];

    # Plasma script: declared apps first, then any manual pins after them.
    # The service below defines `ids` (the activity ids) in front of it.
    # A pin for one activity is stored as "[<activity id>]\n<url>", a pin for all as "<url>".
    pinScript = pkgs.writeText "pin-launchers.js" ''
        const apps = ${builtins.toJSON pinnedApps};
        const removed = ${builtins.toJSON removedApps};
        const urlOf = (entry) => entry.startsWith("[") ? entry.slice(entry.indexOf("]\n") + 2) : entry;
        const declaredUrls = apps.map((a) => "applications:" + a.app + ".desktop");
        const declared = apps.map((a, i) =>
            a.on === "all" ? declaredUrls[i] : "[" + ids[a.on] + "]\n" + declaredUrls[i]);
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

                    // Collect manual pins: current launchers that aren't core apps or removed apps,
                    // whichever activity they are pinned to.
                    // The last check drops duplicates within the current list.
                    const manual = [];
                    for (let i = 0; i < current.length; i++) {
                        const entry = String(current[i]);
                        const url = urlOf(entry);
                        if (declaredUrls.indexOf(url) === -1
                            && removed.indexOf(url) === -1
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
                if default=$(${activities.id} Default) \
                    && code=$(${activities.id} --create Code) \
                    && qdbus org.kde.plasmashell /PlasmaShell \
                        org.kde.PlasmaShell.evaluateScript \
                        "const ids = { default: \"$default\", code: \"$code\" }; $(cat ${pinScript})"; then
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
