# SDDM login screen style reference

All paths are relative to `~/nixos`.

## Styles

| What to change | File | What to look for |
|---|---|---|
| Background color | `modules/sddm-theme/theme.conf` | `color=#000000` |
| Base font size | `modules/sddm-theme/theme.conf` | `fontSize=10` |
| Main text color (clock, labels, buttons) | `modules/sddm-theme/Main.qml` | `Kirigami.Theme.textColor`, near the top |
| Hover and focus color (the outlines) | `modules/sddm-theme/Main.qml` | `highlightColor`, `hoverColor` and `focusColor`, just below the text color |
| Virtual Keyboard button icon and outline | `modules/sddm-theme/Main.qml` | the `virtualKeyboardButton` block |
| Username and password boxes (text, background, border, placeholder, padding) | `modules/sddm-theme/Login.qml` | `userNameInput` and `passwordBox`: `color`, `placeholderTextColor`, `background`, `*Padding` |
| Send button ">" (icon, background, outline) | `modules/sddm-theme/Login.qml` | the `loginButton` block |
| Matrix rain, defaults (characters, colors, speed, trail, flicker) | `modules/sddm-theme/MatrixRain.qml` | the `property` lines at the top |
| Matrix rain depth layers (character size, speed, trail, density, brightness) | `modules/sddm-theme/Main.qml` | the three `MatrixRain` blocks (Far, Middle, Near): `cell`, `minSpeed`, `maxSpeed`, `trail`, `density`, `opacity` |
| Dark oval behind the clock and login boxes (size and strength) | `modules/sddm-theme/Main.qml` | the `RadialGradient` block in the `wallpaper` item |
| Screen scale (text and widget size) | `home-manager/screen.nix` (`scale`), applied by `modules/sddm.nix` | `260`, giving `QT_SCREEN_SCALE_FACTORS=2.6,QT_FONT_DPI=250` |

## Colors

| Color | Hex | Used for |
|---|---|---|
| Lime | `#00ff00` | Text, hover and focus outlines, input text and icons (`Main.qml` and `Login.qml`), rain tails (`MatrixRain.qml`) |
| Black | `#000000` | Login screen background (`theme.conf`) and the dark oval (`Main.qml`) |
| Dark gray | `#333333` | Input box and send button background (`Login.qml`) |
| Gray | `#555555` | Unfocused borders (`Login.qml`) |
| Dim green | `#4f9f4f` | Placeholder text (`Login.qml`) |
| Pale green | `#d8ffd8` | Head of each rain trail (`MatrixRain.qml`) |

## After editing

1. Edit the file in `~/nixos/modules`. To change the lime everywhere, replace `#00ff00` in both `Main.qml` and `Login.qml`.
2. Run `cd ~/nixos && git pull` (only if you edited from another machine).
3. Run `sudo nixos-rebuild boot` to build the new login theme for the next boot.
4. Reboot. No cache clearing is needed, because `QML_DISABLE_DISK_CACHE=1` is set.
5. After a Plasma update, diff `Main.qml` and `Login.qml` against the new Breeze versions. They are copies of Breeze 6.8.3 files, so compare them if the login screen looks wrong.

## If the login screen is blue with white input boxes

The lime theme failed to load and SDDM fell back to its built-in theme.

1. Check `nixos-version` and `plasmashell --version`. The theme needs NixOS 26.11 and Plasma 6.8.
2. Look for QML errors: `journalctl -b | grep -i qml`. The line naming `Main.qml` or `Login.qml` is the cause.
