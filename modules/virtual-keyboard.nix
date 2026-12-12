# Virtual keyboard setup for KDE Plasma on Wayland (desktop PC, no touchscreen).
#
# - Installs Plasma Keyboard.
# - KWIN_IM_SHOW_ALWAYS lets KWin show the keyboard for mouse input.
# - "Toggle Virtual Keyboard" launcher (command: toggle-vkbd) switches it on/off.
# - The keyboard starts disabled at every login.
# - Onboard (full keyboard with Ctrl, Alt, F-keys) runs under XWayland as `onboard-x11`.
#   The "Onboard" menu entry is replaced in home-manager/onboard-launcher.nix so it runs
#   `onboard-x11`. The package's own entry runs as a native Wayland app and cannot send keys.
#   KDE asks "Remote Control" permission once per launch, approve it.
#   Its KWin window rule (no focus) is in home-manager/onboard-rule.nix.
{ pkgs, ... }:

{
    environment.sessionVariables.KWIN_IM_SHOW_ALWAYS = "1";

    environment.systemPackages = with pkgs; [
        kdePackages.plasma-keyboard
        onboard
        (writeShellApplication {
            name = "onboard-x11";
            runtimeInputs = [ onboard ];
            text = ''
                GDK_BACKEND=x11 exec onboard "$@"
            '';
        })
        (writeShellApplication {
            name = "toggle-vkbd";
            runtimeInputs = [ systemd libnotify gawk ];
            text = ''
                dest=org.kde.KWin
                path=/VirtualKeyboard
                iface=org.kde.kwin.VirtualKeyboard

                current=$(busctl --user get-property "$dest" "$path" "$iface" enabled | awk '{print $2}')

                if [ "$current" = "true" ]; then
                    new=false
                    msg="Disabled"
                else
                    new=true
                    msg="Enabled"
                fi

                busctl --user set-property "$dest" "$path" "$iface" enabled b "$new"
                notify-send "Virtual keyboard" "$msg"
            '';
        })
        (makeDesktopItem {
            name = "toggle-vkbd";
            desktopName = "Toggle Virtual Keyboard";
            comment = "Switch the Plasma Keyboard on or off";
            exec = "toggle-vkbd";
            icon = "input-keyboard-virtual";
            categories = [ "Utility" ];
        })
    ];

    # Start with the virtual keyboard disabled at login.
    environment.etc."xdg/autostart/vkbd-off.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=Virtual Keyboard Off at Login
        Exec=sh -c "sleep 3; busctl --user set-property org.kde.KWin /VirtualKeyboard org.kde.kwin.VirtualKeyboard enabled b false"
        Terminal=false
    '';
}
