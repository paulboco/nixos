# Make the Steinberg UR44C "Mix 1" output the default audio output, at every Plasma login.
#
# "Mix 1" is the name WirePlumber shows for the UR44C's Line 1 sink. Its node name is
# alsa_output.usb-Yamaha_Corporation_Steinberg_UR44C-00.HiFi__Line1__sink
# (check with: wpctl inspect @DEFAULT_AUDIO_SINK@).
#
# The volume widgets (volume-scroll-area.nix, volume-scroll-widget.nix) change the default
# output, so this decides which output they control.
#
# wpctl set-default saves the choice by node name in WirePlumber's state file, so it also
# holds when the interface is off at login: the next output is used until the interface is back.
# The node id changes between boots, so the id is looked up by name each time.
#
# The interface can show up a few seconds after login, so this retries every 2 seconds for
# up to 60 seconds. Setting the default again when it is already set changes nothing.
# Import from home-manager.nix: ./home-manager/audio-default-sink.nix
{ pkgs, lib, ... }:

let
    sinkName = "alsa_output.usb-Yamaha_Corporation_Steinberg_UR44C-00.HiFi__Line1__sink";

    setDefaultSink = pkgs.writeShellApplication {
        name = "audio-default-sink";
        runtimeInputs = [ pkgs.pipewire pkgs.wireplumber pkgs.jq pkgs.coreutils ];
        text = ''
            for _ in $(seq 1 30); do
                id=$(pw-dump 2>/dev/null \
                    | NODE="${sinkName}" jq -r '[.[] | select(.info.props["node.name"] == env.NODE)][0].id // empty') || true
                if [ -n "$id" ]; then
                    wpctl set-default "$id"
                    exit 0
                fi
                sleep 2
            done
            echo "Audio output ${sinkName} not found after 60 seconds" >&2
            exit 1
        '';
    };
in
{
    # One-shot user service, run at each Plasma login
    systemd.user.services.audio-default-sink = {
        Unit = {
            Description = "Set the UR44C Mix 1 output as the default audio output";
            After = [ "plasma-workspace.target" "wireplumber.service" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = lib.getExe setDefaultSink;
        };
        Install.WantedBy = [ "plasma-workspace.target" ];
    };
}
