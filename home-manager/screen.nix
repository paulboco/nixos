# Shared display values, the one place to edit when the scale or the panel changes.
#
# This is a plain Nix attribute set, not a module. Other files read it with
# `import ./screen.nix`. It is used by:
#   plasma-scale.nix      sets the display scale
#   plasma-panel.nix      sets the panel height
#   *-position.nix        place Dolphin, Kate and Konsole in a 2x2 grid with a gap
let
    # Edit these.
    scale = 260;        # display scale in percent
    panelHeight = 42;   # bottom panel height, logical pixels
    pixelWidth = 3840;  # monitor resolution, physical pixels
    pixelHeight = 2160;
    gap = 4;            # space between windows, logical pixels (like CSS `gap`)

    # KWin rules use logical pixels: physical pixels divided by the scale, rounded to nearest.
    # Nix integer division truncates, so half the divisor is added first.
    # 3840x2160 at 260% -> 1477x831
    logicalWidth = (pixelWidth * 100 + scale / 2) / scale;
    logicalHeight = (pixelHeight * 100 + scale / 2) / scale;

    # The panel is at the bottom, so only the height above it is usable.
    usableHeight = logicalHeight - panelHeight;

    # Like CSS `grid-template: 1fr 1fr / 1fr 1fr; gap: <gap>`.
    # The gap sits only between cells, not around the outside.
    # Each track is (total - gap) / 2, rounded down. The second track starts after the
    # first track and the gap, and takes the remainder, so it ends flush with the screen
    # edge or the panel (it can be 1 px larger than the first).
    # 1477 wide: 736 + 4 gap + 737    789 high: 392 + 4 gap + 393
    col1 = (logicalWidth - gap) / 2;
    row1 = (usableHeight - gap) / 2;
    col2 = logicalWidth - col1 - gap;
    row2 = usableHeight - row1 - gap;

    cell = x: y: width: height: { inherit x y width height; };
in
{
    inherit scale panelHeight gap logicalWidth logicalHeight usableHeight;

    # The four grid cells. Each is { x, y, width, height } in logical pixels.
    grid = {
        upperLeft = cell 0 0 col1 row1;
        upperRight = cell (col1 + gap) 0 col2 row1;
        lowerLeft = cell 0 (row1 + gap) col1 row2;
        lowerRight = cell (col1 + gap) (row1 + gap) col2 row2;
    };
}
