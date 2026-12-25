{ pkgs, lib, ... }:

# Plasma Activities: "Daily" (daily driver) and "Code" (development).
#
# Activity ids are random and differ per machine, so other modules look them up by name
# through `activities.id`, which prints the id of the activity with that name.
# With --create it makes the activity first if it does not exist.
# Plasma calls its first activity "Default". Looking up "Daily" renames that one.
# Each lookup also sets the activity's icon from `icons` below.
# It needs a running Plasma session and fails without one.
#
# What differs between the two is declared in plasma-pinned-apps.nix and wallpaper.nix.
# Panels are shared by all activities.
let
    icons = {
        Daily = "user-home-symbolic";
        Code = "code-context-symbolic";
    };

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

            find_id() {
                local id
                for id in $ids; do
                    if [ "$(manager ActivityName "$id")" = "$1" ]; then
                        echo "$id"
                        return 0
                    fi
                done
                return 1
            }

            id=$(find_id "$1") || id=""

            if [ -z "$id" ] && [ "$1" = "Daily" ]; then
                id=$(find_id "Default") || id=""
                if [ -n "$id" ]; then
                    manager SetActivityName "$id" "Daily" >/dev/null
                fi
            fi

            if [ -z "$id" ]; then
                if [ "$create" = false ]; then
                    echo "No activity named $1" >&2
                    exit 1
                fi
                id=$(manager AddActivity "$1")
                # Give plasmashell a moment to notice the new activity
                sleep 2
            fi

            case "$1" in
                ${lib.concatStringsSep "\n                " (lib.mapAttrsToList
                    (name: icon: "${name}) manager SetActivityIcon \"$id\" ${icon} >/dev/null ;;") icons)}
            esac

            echo "$id"
        '';
    };
in
{
    _module.args.activities.id = lib.getExe activityId;
}
