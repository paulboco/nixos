# Shared display values, the one place to edit when the scale or the panel changes.
#
# This is a plain Nix attribute set, not a module. Other files read it with
# `import ./screen.nix`. It is used by:
#   plasma-scale.nix      sets the display scale
#   plasma-panel.nix      sets the panel height
#   app-quadrants.nix     places Dolphin, Kate and Konsole in a 2x2 grid with a gap
#   ../modules/sddm.nix   sets the login screen scale
let
    # Edit these.
    scale = 260;        # display scale in percent
    panelHeight = 42;   # bottom panel height, logical pixels
    pixelWidth = 3840;  # monitor resolution, physical pixels
    pixelHeight = 2160;
    gap = 4;            # space between windows, logical pixels (like CSS `gap`)
    margin = 4;         # space around the grid: screen edges and above the panel, logical pixels (like CSS `padding`)

    # KWin uses logical pixels: physical pixels divided by the scale, rounded to nearest.
    # Nix integer division truncates, so half the divisor is added first.
    # 3840x2160 at 260% -> 1477x831
    logicalWidth = (pixelWidth * 100 + scale / 2) / scale;
    logicalHeight = (pixelHeight * 100 + scale / 2) / scale;

    # The panel is at the bottom, so only the height above it is usable.
    usableHeight = logicalHeight - panelHeight;

    # The grid area is the usable screen minus the margin on all four sides.
    # 1477 - 2 * 4 = 1469 wide, 789 - 2 * 4 = 781 high
    gridWidth = logicalWidth - 2 * margin;
    gridHeight = usableHeight - 2 * margin;

    # Like CSS `grid-template: 1fr 1fr / 1fr 1fr; gap: <gap>; padding: <margin>`.
    # The gap sits between cells, the margin around the outside.
    # Each track is (total - gap) / 2, rounded down. The second track starts after the
    # first track and the gap, and takes the remainder, so it ends exactly at the margin
    # (it can be 1 px larger than the first).
    # 1469 wide: 732 + 4 gap + 733    781 high: 388 + 4 gap + 389
    col1 = (gridWidth - gap) / 2;
    row1 = (gridHeight - gap) / 2;
    col2 = gridWidth - col1 - gap;
    row2 = gridHeight - row1 - gap;

    # Where each track starts, measured from the top-left of the screen.
    x1 = margin;
    x2 = margin + col1 + gap;
    y1 = margin;
    y2 = margin + row1 + gap;

    cell = x: y: width: height: { inherit x y width height; };
in
{
    inherit scale panelHeight gap margin logicalWidth logicalHeight usableHeight;

    # The four grid cells. Each is { x, y, width, height } in logical pixels.
    grid = {
        upperLeft = cell x1 y1 col1 row1;
        upperRight = cell x2 y1 col2 row1;
        lowerLeft = cell x1 y2 col1 row2;
        lowerRight = cell x2 y2 col2 row2;
    };
}
