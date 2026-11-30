# Dolphin Settings Reference (`~/.config/dolphinrc`)

Verified against the current `master` kcfg schema files of KDE Dolphin (Plasma 6 era). Descriptions for `[General]` keys are paraphrased from the key names, since the schemas provide few labels.

## `[General]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `DoubleClickViewAction` | string | `edit_select_all` | An action name | Action when double-clicking empty view space. |
| `DoubleClickViewCustomAction` | string | (none) | An action name | Custom action for that double-click. |
| `EditableUrl` | boolean | `false` | `true`, `false` | Show an editable location bar instead of breadcrumbs. |
| `UrlCompletionMode` | enum | `CompletionPopupAuto` | KCompletion mode values | Auto-completion mode for the location bar. |
| `ShowFullPath` | boolean | `false` | `true`, `false` | Show the full path in the location bar. |
| `ShowFullPathInTitlebar` | boolean | `false` | `true`, `false` | Show the full path in the title bar. |
| `OpenExternallyCalledFolderInNewTab` | boolean | `false` | `true`, `false` | Open folders called from other apps in a new tab. |
| `AlwaysShowTabBar` | boolean | `false` | `true`, `false` | Show the tab bar even with one tab. |
| `ShowCloseButtonOnTabs` | boolean | `true` | `true`, `false` | Show close buttons on tabs. |
| `TabStyle` | enum | `AutoSize` | `AutoSize`, `FullWidth`, `FixedSize` | Tab width behavior. |
| `HomeUrl` | string | Your home directory | Any URL or path | Startup folder. |
| `RememberOpenedTabs` | boolean | `true` | `true`, `false` | Restore tabs and split views from the last session. |
| `SplitView` | boolean | `false` | `true`, `false` | Open new windows in split view. |
| `FilterBar` | boolean | `false` | `true`, `false` | Show the filter bar by default. |
| `GlobalViewProps` | boolean | `true` | `true`, `false` | `true` uses one view style for all folders. `false` remembers it per folder. |
| `BrowseThroughArchives` | boolean | `false` | `true`, `false` | Open archives like folders. |
| `ConfirmClosingMultipleTabs` | boolean | `true` | `true`, `false` | Confirm before closing a window with several tabs. |
| `ConfirmClosingTerminalRunningProgram` | boolean | `true` | `true`, `false` | Confirm closing while the terminal panel runs a command. |
| `RenameInline` | boolean | `true` | `true`, `false` | Rename in place instead of in a dialog. |
| `ShowSelectionToggle` | boolean | `true` | `true`, `false` | Show the + / - selection marker on hover. |
| `ShowPasteBarAfterCopying` | boolean | `true` | `true`, `false` | Show a paste bar after copying. |
| `CloseSplitViewChoice` | enum | `ActiveView` | `ActiveView`, `InactiveView`, `RightView` | Which pane closes when split view is turned off. |
| `OpenNewTabAfterLastTab` | boolean | `false` | `true`, `false` | Put new tabs after the last tab. |
| `ShowToolTips` | boolean | `false` | `true`, `false` | Show file preview tooltips. |
| `AutoExpandFolders` | boolean | `false` | `true`, `false` | Expand folders when dragging files over them. |
| `ShowStatusBar` | enum | `Small` | `Small`, `FullWidth`, `Disabled` | Status bar style. |
| `ShowZoomSlider` | boolean | `false` | `true`, `false` | Show the zoom slider in the status bar. |
| `LockPanels` | boolean | `true` | `true`, `false` | Lock dock panels. |
| `EnlargeSmallPreviews` | boolean | `true` | `true`, `false` | Enlarge small previews. |
| `SortingChoice` | enum | `NaturalSorting` | `NaturalSorting`, `CaseInsensitiveSorting`, `CaseSensitiveSorting` | File sorting style. |
| `HideXTrashFile` | boolean | `false` | `true`, `false` | Hide `.Trash` files. |
| `DynamicView` | boolean | `false` | `true`, `false` | Adjust view properties dynamically. |
| `ConfirmOpenManyFolders` | boolean | `true` | `true`, `false` | Confirm before opening many folders at once. |
| `ConfirmOpenManyTerminals` | boolean | `true` | `true`, `false` | Confirm before opening many terminals at once. |
| `ConfirmRenameFileType` | boolean | `true` | `true`, `false` | Confirm renames that change the file type. |
| `Version`, `ModifiedStartupSettings`, `ViewPropsTimestamp` | int, boolean, date-time | `0`, `false`, (none) | n/a | Internal bookkeeping, not meant to be edited by hand. |

## `[IconsMode]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `UseSystemFont` | boolean | `true` | `true`, `false` | Use the system font. |
| `ViewFont` | font | System font (`QFont()`) | Any font | Custom view font. |
| `IconSize` | integer | `KIconLoader::SizeMedium` | Pixel size | Icon size. |
| `PreviewSize` | integer | `KIconLoader::SizeHuge` | Pixel size | Icon size when previews are shown. |
| `TextWidthIndex` | integer | `1` | Index of a preset width | Text width. |
| `CompactSpacing` | boolean | `false` | `true`, `false` | Place items closer together. |
| `MaximumTextLines` | integer | `3` | `0` = unlimited | Maximum lines of text per name. |

## `[DetailsMode]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `ViewFont` | font | System font (`QFont()`) | Any font | Custom view font. |
| `UseSystemFont` | boolean | `true` | `true`, `false` | Use the system font. |
| `IconSize` | integer | `KIconLoader::SizeSmall` | Pixel size | Icon size. |
| `PreviewSize` | integer | `KIconLoader::SizeLarge` | Pixel size | Icon size when previews are shown. |
| `ColumnPositions` | integer list | `0,1,2,3,4,5,6,7,8` | Column order indexes | Position of columns. |
| `LeftPadding` | unsigned integer | `20` | 0 and up | Left side padding. |
| `RightPadding` | unsigned integer | `20` | 0 and up | Right side padding. |
| `HighlightEntireRow` | boolean | `true` | `true`, `false` | Highlight the entire row. |
| `ExpandableFolders` | boolean | `true` | `true`, `false` | Allow expanding folders in the list. |

## `[CompactMode]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `UseSystemFont` | boolean | `true` | `true`, `false` | Use the system font. |
| `ViewFont` | font | System font (`QFont()`) | Any font | Custom view font. |
| `IconSize` | integer | `KIconLoader::SizeSmall` | Pixel size | Icon size. |
| `PreviewSize` | integer | `KIconLoader::SizeLarge` | Pixel size | Icon size when previews are shown. |
| `MaximumTextWidthIndex` | integer | `0` | `0` = unlimited | Maximum text width index. |

## `[ContentDisplay]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `DirectorySizeMode` | enum | `ContentCount` | `ContentCount`, `ContentSize`, `None` | How folder sizes are shown (item count, total size, or nothing). |
| `RecursiveDirectorySizeLimit` | unsigned integer | `10` | Folder depth | Maximum depth when calculating folder size. |
| `UseShortRelativeDates` | boolean | `true` | `true`, `false` | Use short relative dates. If `false`, use short absolute dates. |
| `UsePermissionsFormat` | enum | `SymbolicFormat` | `SymbolicFormat`, `NumericFormat`, `CombinedFormat` | Permissions display style. |
| `ElidingMode` | enum | `Middle` | `Right`, `Middle` | Where long names are shortened. |

## `[ContextMenu]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `ShowCopyMoveMenu` | boolean | `false` | `true`, `false` | Show "Copy To" and "Move To" submenus. |
| `ShowAddToPlaces`, `ShowSortBy`, `ShowViewMode`, `ShowOpenInNewTab`, `ShowOpenInNewWindow`, `ShowOpenInSplitView`, `ShowCopyLocation`, `ShowDuplicateHere`, `ShowOpenTerminal`, `ShowCopyToOtherSplitView`, `ShowMoveToOtherSplitView` | boolean | `true` | `true`, `false` | Show or hide each matching context-menu entry. |

## Notes

- Icon sizes are given as KDE `KIconLoader` constant names because the schema files do not state pixel values.
- Keys from the original list that could not be verified in the current schemas were omitted (for example `ShowSpaceInfo`, `MouseButtonsBackForward`, `[Search]`, `[PreviewSettings]`, `[KFileDialog Settings]`).

## Sources

- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_generalsettings.kcfg
- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_iconsmodesettings.kcfg
- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_detailsmodesettings.kcfg
- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_compactmodesettings.kcfg
- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_contentdisplaysettings.kcfg
- https://raw.githubusercontent.com/KDE/dolphin/master/src/settings/dolphin_contextmenusettings.kcfg
