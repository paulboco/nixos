{ pkgs, lib, ... }:

# Plasma Activities: "Default" (daily driver) and "Dev" (code development).
#
# Activity ids are random and differ per machine, so other modules look them up by name
# through `activities.id`, which prints the id of the activity with that name.
# With --create it makes the activity first if it does not exist.
# It needs a running Plasma session and fails without one.
#
# What differs between the two is declared in plasma-pinned-apps.nix and wallpaper.nix.
# Panels are shared by all activities.
let
    activityId = pkgs.writeShellApplication {
        name = "plasma-activity-id";
        runtimeInputs = [ pkgs.kdePackages.qttools pkgs.coreutils ];
        text = ''
            create=false
            if [ "$1" = "--create" ]; then
                create=true
                shift
            fi

            manager() {
                local method="$1"
                shift
                qdbus org.kde.ActivityManager /ActivityManager/Activities \
                    "org.kde.ActivityManager.Activities.$method" "$@"
            }

            ids=$(manager ListActivities)
            for id in $ids; do
                if [ "$(manager ActivityName "$id")" = "$1" ]; then
                    echo "$id"
                    exit 0
                fi
            done

            if [ "$create" = false ]; then
                echo "No activity named $1" >&2
                exit 1
            fi

            id=$(manager AddActivity "$1")
            # Give plasmashell a moment to notice the new activity
            sleep 2
            echo "$id"
        '';
    };
in
{
    _module.args.activities.id = lib.getExe activityId;
}
