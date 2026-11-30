{ lib, kde, ... }:

{
    # Writes only the keys below, other settings in kcminputrc and System Settings keep working.
    # Replace VENDOR, PRODUCT and NAME with the values from the [Libinput][...][...][...] header
    # in ~/.config/kcminputrc (see home-manager-setup.md, step 3).

    # [paulboco@nixos:~]$ grep -n "^\[Libinput\]" ~/.config/kcminputrc
    # 1:[Libinput][1149][8257][Kensington Slimblade Trackball]
    home.activation.mouseSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfigAt "kcminputrc" [ "Libinput" "1149" "8257" ] {
            "Kensington Slimblade Trackball" = {
                NaturalScroll = true;
                PointerAcceleration = "-0.800";
            };
        }}

        ${kde.writeConfigAt "kcminputrc" [ "ButtonRebinds" ] {
            Mouse = {
                ExtraButton1 = "MouseButton,274";
            };
        }}
    '';
}
