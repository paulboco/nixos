# Konsole Settings Reference (`~/.config/konsolerc`)

Verified against the current `master` `src/settings/konsole.kcfg` of KDE Konsole (Plasma 6 era). Fonts, colors, cursor and scrollback are stored in profile files (`~/.local/share/konsole/<Name>.profile`), not in `konsolerc`.

## `[KonsoleWindow]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `RemoveWindowTitleBarAndFrame` | boolean | `false` | `true`, `false` | Remove window titlebar and frame. |
| `FocusFollowsMouse` | boolean | `false` | `true`, `false` | Focus terminals when the mouse pointer is moved over them. |
| `ShowWindowTitleOnTitleBar` | boolean | `false` | `true`, `false` | Show window title on the titlebar. |
| `AllowMenuAccelerators` | boolean | `false` | `true`, `false` | Enable menu accelerators. |
| `RememberWindowSize` | boolean | `true` | `true`, `false` | Use current window size on next startup. |
| `UseSingleInstance` | boolean | `false` | `true`, `false` | Run all Konsole windows in a single process. |
| `ForceNewTabs` | boolean | `false` | `true`, `false` | Force new tabs. |
| `ShowProgressInTaskBar` | boolean | `true` | `true`, `false` | Show progress in task bar. |
| `EnableSecuritySensitiveDBusAPI` | boolean | `false` | `true`, `false` | Enable the security-sensitive parts of the DBus API. |
| `ListenForZModemTerminalCodes` | boolean | `false` | `true`, `false` | Listen for ZModem terminal codes. |

## `[ThumbnailsSettings]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `EnableThumbnails` | boolean | `true` | `true`, `false` | Enable tab thumbnails. |
| `ThumbnailSize` | integer | `250` | Pixels (width) | Thumbnail width. |
| `ThumbnailShift` | boolean | `false` | `true`, `false` | Use Shift to display a thumbnail. |
| `ThumbnailAlt` | boolean | `false` | `true`, `false` | Use Alt to display a thumbnail. |
| `ThumbnailCtrl` | boolean | `false` | `true`, `false` | Use Ctrl to display a thumbnail. |

## `[SearchSettings]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `SearchCaseSensitive` | boolean | `false` | `true`, `false` | Search is case sensitive. |
| `SearchRegExpression` | boolean | `false` | `true`, `false` | Match using regular expressions. |
| `SearchHighlightMatches` | boolean | `true` | `true`, `false` | Highlight all search matches. |
| `SearchReverseSearch` | boolean | `true` | `true`, `false` | Search backwards. |
| `SearchNoWrap` | boolean | `false` | `true`, `false` | Search stops instead of wrapping. |

## `[MemorySettings]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `EnableMemoryMonitoring` | boolean | `false` | `true`, `false` | Control whether child cgroups are created for individual tabs. |
| `MemoryLimitValue` | integer | `192` | Positive integer | Memory consumption level above which throttling starts. |

## `[SplitView]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `SplitViewVisibility` ¹ | enum | `ShowTabBarWhenNeeded` | `AlwaysShowSplitHeader`, `ShowSplitHeaderWhenNeeded`, `AlwaysHideSplitHeader` | Visibility of the split view header. |
| `SplitDragHandleSize` | enum | `SplitDragHandleSmall` | `SplitDragHandleSmall`, `SplitDragHandleMedium`, `SplitDragHandleLarge` | Size of the handle between panels. |

¹ The schema's default (`ShowTabBarWhenNeeded`) is not one of this enum's listed choices. It looks like an upstream copy-paste slip, so the effective default is uncertain.

## `[TabBar]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `TabBarVisibility` | enum | `ShowTabBarWhenNeeded` | `AlwaysShowTabBar`, `ShowTabBarWhenNeeded`, `AlwaysHideTabBar` | Visibility of the tab bar. |
| `TabBarPosition` | enum | `Top` | `Top`, `Bottom`, `Left`, `Right` | Position of the tab bar. |
| `TabBarStyleSheet` | string | `QTabBar::tab { min-width: 2em ; max-width: 25em }` | Qt style sheet | Visual style of the tab bar. |
| `TabBarUseUserStyleSheet` | boolean | `false` | `true`, `false` | Use a user-defined `.css` file for the tab bar. |
| `TabBarUserStyleSheetFile` | URL | (empty) | File URL or path | The `.css` file to use for the tab bar. |
| `CloseTabOnMiddleMouseButton` | boolean | `false` | `true`, `false` | Middle-click a tab to close it. |
| `NewTabButton` | boolean | `false` | `true`, `false` | Show the "New Tab" button on the tab bar. |
| `SearchTabsButton` | enum | `ShowSearchTabsButton` | `ShowSearchTabsButton`, `HideSearchTabsButton` | Visibility of the "Search Tabs" button. |
| `CloseTabButton` | enum | `OnEachTab` | `OnEachTab`, `OnTabBar`, `None` | Where the "Close tab" button appears. |
| `NewTabBehavior` | enum | `PutNewTabAtTheEnd` | `PutNewTabAtTheEnd`, `PutNewTabAfterCurrentTab` | Where new tabs are placed. |
| `ExpandTabWidth` | boolean | `false` | `true`, `false` | Expand the tab widths. |
| `ShowContainerTabColor` | boolean | `true` | `true`, `false` | Color-code the tab when running inside a container. |
| `ShowContainerStatusBar` | boolean | `true` | `true`, `false` | Show the container label in the terminal footer. |

## `[PrintOptions]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `PrinterFriendly` | boolean | `true` | `true`, `false` | Printer-friendly mode (black text, no background). |
| `ScaleOutput` | boolean | `true` | `true`, `false` | Scale output. |

## `[FileLocation]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `scrollbackUseSystemLocation` | boolean | `true` | `true`, `false` | Use the system-wide folder for scrollback files. |
| `scrollbackUseCacheLocation` | boolean | `false` | `true`, `false` | Use the user-specific cache folder for scrollback files. |
| `scrollbackUseSpecifiedLocation` | boolean | `false` | `true`, `false` | Use a specified folder for scrollback files. |
| `scrollbackUseSpecifiedLocationDirectory` | URL | (empty) | Folder URL or path | Folder to use when the option above is enabled. |

## `[LightDarkTheme]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `SyncProfileWithSystemTheme` | boolean | `false` | `true`, `false` | Sync the profile with the system theme. |
| `LightThemeProfile` | string | `_builtin_` | A profile name | Profile to use for a light system theme. |
| `DarkThemeProfile` | string | `_builtin_` | A profile name | Profile to use for a dark system theme. |

## Notes

- Omitted because they are not in `konsole.kcfg`: `[Desktop Entry] DefaultProfile`, `[General] ConfigVersion`, `ShowMenuBarByDefault`, `SaveGeometryOnExit`, and the memory-monitoring warning described in some lists.
- Where a type is shown as "URL", the schema type is `Url`; a plain path works in practice.

## Sources

- https://raw.githubusercontent.com/KDE/konsole/master/src/settings/konsole.kcfg
