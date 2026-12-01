{ lib, kde, ... }:

{
    # Icon-only toolbars in every KDE app that follows the global toolbar style.
    # Kate reads this default on every start, unlike the [MainWindow] toolbar keys in katerc,
    # which it only applies from a saved session.
    home.activation.toolbarStyle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "kdeglobals" {
            "Toolbar style" = {
                # System Settings > Appearance > Toolbar: main toolbar
                ToolButtonStyle = "IconOnly";

                # Other toolbars (Kate's hamburgerBar, plugin toolbars)
                ToolButtonStyleOtherToolbars = "IconOnly";
            };
        }}
    '';
}