# Onboard on-screen keyboard for KDE Plasma on Wayland (desktop PC, no touchscreen).
#
# - Onboard is a full keyboard with Ctrl, Alt, F-keys and Super.
# - It runs under XWayland as `onboard-x11`.
#   The "Onboard" menu entry is replaced in home-manager/onboard-launcher.nix so it runs
#   `onboard-x11`. The package's own entry runs as a native Wayland app and cannot send keys.
#   KDE asks "Remote Control" permission once per launch, approve it.
#   Its KWin window rule (no focus) is in home-manager/onboard-rule.nix.
# - The SDDM login screen has its own keyboard, see modules/sddm.nix. Not related to this file.
{ pkgs, ... }:

{
    environment.systemPackages = with pkgs; [
        onboard
        (writeShellApplication {
            name = "onboard-x11";
            runtimeInputs = [ onboard ];
            text = ''
                GDK_BACKEND=x11 exec onboard "$@"
            '';
        })
    ];
}
