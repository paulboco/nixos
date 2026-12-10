# Shared display values, the one place to edit when the scale or the panel changes.
#
# This is a plain Nix attribute set, not a module. Other files read it with
# `import ./screen.nix`. It is used by:
#   plasma-scale.nix      sets the display scale
#   plasma-panel.nix      sets the panel height
#   *-position.nix        place Dolphin, Kate and Konsole in screen quadrants
let
    # Edit these.
    scale = 260;        # display scale in percent
    panelHeight = 42;   # bottom panel height, logical pixels
    pixelWidth = 3840;  # monitor resolution, physical pixels
    pixelHeight = 2160;

    # KWin rules use logical pixels: physical pixels divided by the scale, rounded to nearest.
    # Nix integer division truncates, so half the divisor is added first.
    # 3840x2160 at 260% -> 1477x831
    logicalWidth = (pixelWidth * 100 + scale / 2) / scale;
    logicalHeight = (pixelHeight * 100 + scale / 2) / scale;

    # The panel is at the bottom, so only the height above it is usable.
    usableHeight = logicalHeight - panelHeight;
in
{
    inherit scale panelHeight logicalWidth logicalHeight usableHeight;

    # One quadrant, rounded down so neighbors never overlap (a 1 px gap may remain).
    # 1477 / 2 = 738 wide, (831 - 42) / 2 = 394 high
    quadrant = {
        width = logicalWidth / 2;
        height = usableHeight / 2;
    };
}
