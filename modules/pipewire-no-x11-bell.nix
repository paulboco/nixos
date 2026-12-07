{ config, lib, pkgs, ... }:

# Stops PipeWire from loading its X11 bell module.
#
# The default pipewire.conf loads libpipewire-module-x11-bell, which tries to
# connect to an X11 display and play the bell through libcanberra. On a
# Wayland session this is unneeded and it caused a crash at login.
# The module is guarded by the context property "module.x11.bell", so setting
# it to false prevents the module from loading.
#
# Import from configuration.nix: imports = [ ./modules/pipewire-no-x11-bell.nix ];

{
    services.pipewire.extraConfig.pipewire."10-no-x11-bell" = {
        "context.properties" = {
            "module.x11.bell" = false;
        };
    };
}
