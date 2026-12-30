# A purely manual Night Light: the "night-light" command turns it on and off at any time of day.
#
#     night-light          toggle
#     night-light on
#     night-light off
#
# Night Light is set to "Constant" mode (always on, no schedule), and the command switches it by
# writing kwinrc [NightColor] Active. --notify makes the running KWin apply the change at once.
# It is turned off at every Plasma login.
#
# KWin can also be "suspended" (the Toggle Night Color shortcut, or the Suspend switch in the
# tray), which hides the tint even when Active is true. "on" lifts that suspension, and
# "toggle" counts a suspended Night Light as off.
#
# The color temperature is 1800 K (KWin's default is 4500 K). It is written each time the command
# runs, including at login, so change "temperature" below rather than in System Settings.
# Import from home-manager.nix: ./home-manager/night-light.nix
{ pkgs, lib, kde, ... }:

let
    temperature = 1800;  # kelvin, lower is warmer

    nightLight = pkgs.writeShellApplication {
        name = "night-light";
        runtimeInputs = [ pkgs.systemd ];
        text = ''
            is_suspended() {
                [ "$(busctl --user get-property org.kde.KWin /org/kde/KWin/NightLight \
                    org.kde.KWin.NightLight inhibited)" = "b true" ]
            }

            set_active() {
                "${kde.kwriteconfig}" --file kwinrc --group NightColor --key Mode --notify Constant
                "${kde.kwriteconfig}" --file kwinrc --group NightColor --key NightTemperature --notify ${toString temperature}
                "${kde.kwriteconfig}" --file kwinrc --group NightColor --key Active --type bool --notify "$1"
            }

            turn_on() {
                set_active true
                if is_suspended; then
                    busctl --user call org.kde.kglobalaccel /component/kwin \
                        org.kde.kglobalaccel.Component invokeShortcut s "Toggle Night Color"
                fi
            }

            case "''${1:-toggle}" in
                on)
                    turn_on
                    ;;
                off)
                    set_active false
                    ;;
                toggle)
                    if [ "$("${kde.kreadconfig}" --file kwinrc --group NightColor --key Active --default false)" = "true" ] && ! is_suspended; then
                        set_active false
                    else
                        turn_on
                    fi
                    ;;
                *)
                    echo "usage: night-light [on|off|toggle]" >&2
                    exit 2
                    ;;
            esac
        '';
    };
in
{
    home.packages = [ nightLight ];

    # Off after every login. RemainAfterExit keeps it from running again during the session.
    systemd.user.services.night-light-off = {
        Unit = {
            Description = "Turn Night Light off at login";
            After = [ "plasma-workspace.target" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${lib.getExe nightLight} off";
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
