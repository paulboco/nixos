# Virtual keyboard setup for KDE Plasma on Wayland (desktop PC, no touchscreen).
#
# - Installs Plasma Keyboard.
# - KWIN_IM_SHOW_ALWAYS lets KWin show the keyboard for mouse input.
# - "Toggle Virtual Keyboard" launcher (command: toggle-vkbd) switches it on/off.
# - The keyboard starts disabled at every login.
{ pkgs, ... }:

{
    environment.sessionVariables.KWIN_IM_SHOW_ALWAYS = "1";

    environment.systemPackages = with pkgs; [
        kdePackages.plasma-keyboard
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
