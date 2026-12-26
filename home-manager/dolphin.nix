{ lib, kde, ... }:

{
    # Dolphin keeps its toolbar layout in a kxmlgui file, not in dolphinrc.
    # A user toolbar with noMerge="1" replaces the shipped one, so the default
    # actions are repeated here with "go_up" added after "go_forward".
    #
    # The version is set high so Dolphin does not discard this file as older than its shipped one.
    #
    # Default actions copied from Dolphin master (gui version 50), compare with the installed
    # /run/current-system/sw/share/kxmlgui5/dolphin/dolphinui.rc if the toolbar looks off.
    home.file.".local/share/kxmlgui5/dolphin/dolphinui.rc".text = ''
        <!DOCTYPE gui SYSTEM "kpartgui.dtd">
        <gui name="dolphin" version="9999">
            <ToolBar name="mainToolBar" noMerge="1">
                <text context="@title:menu">Main Toolbar</text>
                <Action name="go_back"/>
                <Action name="go_forward"/>
                <Action name="go_up"/>
                <Action name="view_settings"/>
                <Action name="url_navigators"/>
                <Action name="split_view"/>
                <Action name="split_stash"/>
                <Action name="toggle_search"/>
                <Action name="hamburger_menu"/>
            </ToolBar>
        </gui>
    '';

    # Most keys go in the [General] group of `~/.config/dolphinrc`.
    # The others are in [ContextMenu], [DetailsMode] and [MainWindow][Toolbar mainToolBar].
    # The common display style and hidden-file setting go in
    # `~/.local/share/dolphin/view_properties/global/.directory`.
    # The listed keys are reapplied on every activation, so changes made to them
    # in Dolphin's Configure dialog are reset at the next reboot, or at
    # the next rebuild that changes the Home Manager config.
    home.activation.dolphinSettings =
        let
            viewdir = "$HOME/.local/share/dolphin/view_properties/global";
        in
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            ${kde.writeConfig "dolphinrc" {
                General = {
                    # Folders & Tabs: keep a single window, open new folders in tabs
                    OpenExternallyCalledFolderInNewTab = true;

                    # Folders & Tabs: show full path in title bar
                    ShowFullPathInTitlebar = true;

                    # Folders & Tabs: always show tab bar
                    AlwaysShowTabBar = true;

                    # Status & Location bars: status bar full width (enum, the other choice is "Small")
                    ShowStatusBar = "FullWidth";

                    # Status & Location bars: editable location bar
                    EditableUrl = true;

                    # Status & Location bars: full path inside location bar
                    ShowFullPath = true;

                    # General > Behavior: one common display style for all folders
                    # (stops Dolphin remembering a view mode per folder)
                    GlobalViewProps = true;

                    # Folders & Tabs: show the close button on tabs
                    ShowCloseButtonOnTabs = true;

                    # Startup: open the home folder instead of restoring the last session's folders and tabs
                    RememberOpenedTabs = false;
                    HomeUrl = kde.raw ''"file://$HOME"'';

                    # Show filter bar: off (the key is FilterBar, not ShowFilterBar)
                    FilterBar = false;
                };

                ContextMenu = {
                    # Context Menu: show the "Copy To" and "Move To" entries
                    ShowCopyMoveMenu = true;
                };

                DetailsMode = {
                    # View Modes > Details: preview icon size 32 px (the "Preview" slider).
                    # IconSize is left at Dolphin's default.
                    PreviewSize = 32;
                };
            }}

            # Nested group [MainWindow][Toolbar mainToolBar] needs writeConfigAt.
            ${kde.writeConfigAt "dolphinrc" [ "MainWindow" ] {
                "Toolbar mainToolBar" = {
                    # Main toolbar: icons only, no text labels (Back, Forward, Up, ...)
                    ToolButtonStyle = "IconOnly";
                };
            }}

            # The common display style is stored in a .directory file, not in dolphinrc.
            # [Dolphin] ViewMode: DolphinView::Mode, 0 = Icons, 1 = Details, 2 = Compact, 3 = Columns.
            # Version must match Dolphin's CurrentViewPropertiesVersion (4) or the file is discarded.
            # Written with kwriteconfig6 rather than home.file so Dolphin can still update the file.
            run mkdir -p "${viewdir}"
            ${kde.writePathConfig "${viewdir}/.directory" {
                Dolphin = {
                    ViewMode = 1;
                    Version = 4;
                };

                Settings = {
                    # Always show hidden files
                    HiddenFilesShown = true;
                };
            }}
        '';
}
